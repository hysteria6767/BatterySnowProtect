import Foundation
import UIKit
import Accelerate
import AVFoundation

enum GovernorPhase: String {
    case idle = "Ожидание (расход 0%)"
    case softProbe = "Тест холодного старта (30 сек)"
    case boost = "Плавный разгон до рабочей зоны"
    case holdPause = "Удержание тепла (пауза)"
    case holdPulse = "Удержание тепла (микро-импульс)"
    case cooldown = "Охлаждение / Анти-спайк (3 мин)"
    case blocked = "Заблокировано системой защиты"
}

final class SmartThermalGovernor: ObservableObject {
    @Published var isRunning = false
    @Published var phase: GovernorPhase = .idle
    @Published var batteryLevel: Int = 100
    @Published var isCharging: Bool = false
    @Published var thermalState: ProcessInfo.ThermalState = .nominal
    @Published var statusDetail: String = "Готов к защите АКБ на морозе"
    @Published var outdoorTemp: Int? = nil

    private var timer: Timer?
    private var workerActive = false
    private var activeThreads = 0
    private var audioPlayer: AVAudioPlayer?
    private var elapsedSeconds = 0
    private var phaseStartSeconds = 0
    private var startBatteryLevel = 100
    private var nominalStreakSeconds = 0

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        refreshSensors()
        NotificationCenter.default.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshSensors()
        }
        NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshSensors()
        }
    }

    func refreshSensors() {
        let raw = UIDevice.current.batteryLevel
        batteryLevel = raw >= 0 ? Int(raw * 100) : 100
        let st = UIDevice.current.batteryState
        isCharging = (st == .charging || st == .full)
        thermalState = ProcessInfo.processInfo.thermalState
        if isRunning && isCharging {
            stop(reason: "🔌 Подключена зарядка — подогрев отключен", blocked: true)
        }
    }

    func handleIncomingURL(_ url: URL) {
        guard url.scheme == "bsp", url.host == "activate" else { return }
        if let comp = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let val = comp.queryItems?.first(where: { $0.name == "temp" })?.value,
           let t = Int(val) {
            outdoorTemp = t
        }
        if !isRunning { start() }
    }

    func start() {
        refreshSensors()
        guard !isCharging else {
            phase = .blocked
            statusDetail = "🔌 Отключите кабель перед запуском"
            return
        }
        guard batteryLevel >= 35 else {
            phase = .blocked
            statusDetail = "🪫 Заряд ниже 35% (риск выключения)"
            return
        }
        guard thermalState == .nominal else {
            phase = .blocked
            statusDetail = "✅ Корпус уже теплый, подогрев не нужен"
            return
        }

        isRunning = true
        elapsedSeconds = 0
        phaseStartSeconds = 0
        startBatteryLevel = batteryLevel
        nominalStreakSeconds = 0

        if (outdoorTemp ?? -12) < -10 {
            phase = .softProbe
            statusDetail = "❄️ Тест ячейки АКБ мягким стартом (30 сек)..."
            setComputeLoad(threads: 1, sleepUs: 25000)
        } else {
            phase = .boost
            statusDetail = "🔥 Плавный вывод АКБ в зону +28…+32°C"
            setComputeLoad(threads: 1, sleepUs: 14000)
        }
        startSilentAudio()
        startLoop()
    }

    func stop(reason: String = "Остановлено (расход в простое: 0%)", blocked: Bool = false) {
        isRunning = false
        stopWorkers()
        timer?.invalidate()
        timer = nil
        audioPlayer?.stop()
        phase = blocked ? .blocked : .idle
        statusDetail = reason
    }

    private func startLoop() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self, self.isRunning else { return }
            self.refreshSensors()
            self.elapsedSeconds += 5

            if self.thermalState == .serious || self.thermalState == .critical {
                self.enterCooldown("🛑 Верхний предел нагрева — пауза 3 мин")
                return
            }
            if self.batteryLevel < 35 {
                self.stop(reason: "🪫 Заряд достиг \(self.batteryLevel)% — защита АКБ", blocked: true)
                return
            }
            if self.elapsedSeconds <= 45 && (self.startBatteryLevel - self.batteryLevel) >= 2 {
                self.stop(reason: "⛔️ АКБ переохлажден (резкая просадка)! Согрейте в кармане", blocked: true)
                return
            }

            switch self.phase {
            case .softProbe:
                if self.thermalState == .fair {
                    self.enterCooldown("⚡️ Слишком быстрый скачок — пауза")
                    return
                }
                if self.elapsedSeconds >= 30 {
                    self.phase = .boost
                    self.phaseStartSeconds = self.elapsedSeconds
                    self.statusDetail = "🔥 Тест пройден. Плавный разгон..."
                }
            case .boost:
                let dur = self.elapsedSeconds - self.phaseStartSeconds
                if self.thermalState == .fair {
                    if dur < 40 && self.elapsedSeconds < 40 {
                        self.enterCooldown("⚡️ Анти-спайк: быстрый нагрев, пауза 3 мин")
                        return
                    }
                    self.nominalStreakSeconds = 0
                    self.phase = .holdPause
                    self.stopWorkers()
                    self.statusDetail = "🌡 Целевая температура (~31°C). Удержание."
                    return
                }
                if dur >= 240 {
                    self.stop(reason: "🌬 Сильный мороз: корпус продувается — стоп", blocked: true)
                    return
                }
                let th = dur < 10 ? 1 : (dur < 20 ? 2 : 3)
                if self.activeThreads != th {
                    self.setComputeLoad(threads: th, sleepUs: 12000)
                }
            case .holdPause, .holdPulse:
                if self.thermalState == .fair {
                    self.nominalStreakSeconds = 0
                    if self.phase != .holdPause {
                        self.phase = .holdPause
                        self.stopWorkers()
                        self.statusDetail = "🌡 Температура в норме (~31°C) — сон"
                    }
                } else {
                    self.nominalStreakSeconds += 5
                    if self.nominalStreakSeconds >= 240 {
                        self.stop(reason: "🌬 Тепло уходит быстрее нагрева — автостоп", blocked: true)
                        return
                    }
                    if (self.elapsedSeconds % 60) < 10 {
                        if self.phase != .holdPulse {
                            self.phase = .holdPulse
                            self.setComputeLoad(threads: 1, sleepUs: 14000)
                            self.statusDetail = "🔥 Микро-импульс догрева (10 сек)..."
                        }
                    } else if self.phase != .holdPause {
                        self.phase = .holdPause
                        self.stopWorkers()
                        self.statusDetail = "⚡️ Пауза восстановления АКБ (50 сек)"
                    }
                }
            case .cooldown:
                if self.elapsedSeconds - self.phaseStartSeconds >= 180 && self.thermalState == .nominal {
                    self.phase = .holdPause
                    self.statusDetail = "🌡 Охлаждение завершено. Удержание."
                }
            case .idle, .blocked:
                break
            }
        }
    }

    private func enterCooldown(_ msg: String) {
        stopWorkers()
        phase = .cooldown
        phaseStartSeconds = elapsedSeconds
        statusDetail = msg
    }

    private func setComputeLoad(threads: Int, sleepUs: useconds_t) {
        stopWorkers()
        workerActive = true
        activeThreads = threads
        for _ in 0..<threads {
            DispatchQueue.global(qos: .utility).async { [weak self] in
                var a = [Float](repeating: 1.001, count: 4096)
                var b = [Float](repeating: 0.999, count: 4096)
                var res = [Float](repeating: 0.0, count: 4096)
                while let self = self, self.isRunning, self.workerActive {
                    vDSP_vmul(a, 1, b, 1, &res, 1, vDSP_Length(4096))
                    vDSP_vadd(res, 1, a, 1, &a, 1, vDSP_Length(4096))
                    usleep(sleepUs)
                }
            }
        }
    }

    private func stopWorkers() {
        workerActive = false
        activeThreads = 0
    }

    private func startSilentAudio() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            var wav = Data([0x52,0x49,0x46,0x46,0xA4,0x3E,0x00,0x00,0x57,0x41,0x56,0x45,
                            0x66,0x6D,0x74,0x20,0x10,0x00,0x00,0x00,0x01,0x00,0x01,0x00,
                            0x40,0x1F,0x00,0x00,0x80,0x3E,0x00,0x00,0x02,0x00,0x10,0x00,
                            0x64,0x61,0x74,0x61,0x80,0x3E,0x00,0x00])
            wav.append(Data(count: 16000))
            audioPlayer = try AVAudioPlayer(data: wav)
            audioPlayer?.numberOfLoops = -1
            audioPlayer?.volume = 0.0
            audioPlayer?.play()
        } catch {}
    }
}
