import Foundation
import SwiftUI
import UIKit
import Accelerate
import AVFoundation

enum AppTheme: String, CaseIterable {
    case system, dark, light
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

enum AppLang: String, CaseIterable {
    case ru, en
}

enum GovernorPhase: String {
    case idle, softProbe, boost, holdPause, holdPulse, cooldown, blocked
}

final class SmartThermalGovernor: ObservableObject {
    @AppStorage("appTheme") var appTheme: AppTheme = .system
    @AppStorage("appLang") var appLang: AppLang = .ru

    @Published var isRunning = false
    @Published var phase: GovernorPhase = .idle
    @Published var batteryLevel: Int = 100
    @Published var isCharging: Bool = false
    @Published var isLowPower: Bool = false
    @Published var thermalState: ProcessInfo.ThermalState = .nominal
    @Published var statusKey: String = "ready"
    @Published var outdoorTemp: Int? = nil

    private var timer: Timer?
    private var workerActive = false
    private var activeThreads = 0
    private var audioPlayer: AVAudioPlayer?
    private var elapsedSeconds = 0
    private var phaseStartSeconds = 0
    private var nominalStreakSeconds = 0

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        refreshSensors()
        NotificationCenter.default.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.refreshSensors() }
        NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.refreshSensors() }
        NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in self?.refreshSensors() }
    }

    func t(_ ru: String, _ en: String) -> String {
        appLang == .ru ? ru : en
    }

    func refreshSensors() {
        let raw = UIDevice.current.batteryLevel
        batteryLevel = raw >= 0 ? Int(raw * 100) : 100
        let st = UIDevice.current.batteryState
        isCharging = (st == .charging || st == .full)
        isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        thermalState = ProcessInfo.processInfo.thermalState
        if isRunning && isCharging {
            stop(key: "charging_stop", blocked: true)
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
            phase = .blocked; statusKey = "unplug_first"; return
        }
        if thermalState == .fair {
            phase = .blocked; statusKey = "already_warm"; return
        }
        if thermalState == .serious || thermalState == .critical {
            phase = .blocked; statusKey = "too_hot"; return
        }

        isRunning = true
        elapsedSeconds = 0
        phaseStartSeconds = 0
        nominalStreakSeconds = 0

        if (outdoorTemp ?? -12) < -10 {
            phase = .softProbe; statusKey = "probe_start"
            setComputeLoad(threads: 1, sleepUs: 25000)
        } else {
            phase = .boost; statusKey = "boost_start"
            setComputeLoad(threads: 1, sleepUs: 14000)
        }
        startSilentAudio()
        startLoop()
    }

    func stop(key: String = "stopped_user", blocked: Bool = false) {
        isRunning = false
        stopWorkers()
        timer?.invalidate()
        timer = nil
        audioPlayer?.stop()
        phase = blocked ? .blocked : .idle
        statusKey = key
    }

    private func startLoop() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            guard let self = self, self.isRunning else { return }
            self.refreshSensors()
            self.elapsedSeconds += 5

            if self.thermalState == .serious || self.thermalState == .critical {
                self.enterCooldown("overheat_pause"); return
            }

            switch self.phase {
            case .softProbe:
                if self.thermalState == .fair { self.enterCooldown("spike_pause"); return }
                if self.elapsedSeconds >= 30 {
                    self.phase = .boost; self.phaseStartSeconds = self.elapsedSeconds; self.statusKey = "boost_start"
                }
            case .boost:
                let dur = self.elapsedSeconds - self.phaseStartSeconds
                if self.thermalState == .fair {
                    if dur < 40 && self.elapsedSeconds < 40 { self.enterCooldown("spike_pause"); return }
                    self.nominalStreakSeconds = 0; self.phase = .holdPause; self.stopWorkers(); self.statusKey = "hold_sleep"; return
                }
                if dur >= 240 { self.stop(key: "wind_timeout", blocked: true); return }
                let th = dur < 10 ? 1 : (dur < 20 ? 2 : 3)
                if self.activeThreads != th { self.setComputeLoad(threads: th, sleepUs: 12000) }
            case .holdPause, .holdPulse:
                if self.thermalState == .fair {
                    self.nominalStreakSeconds = 0
                    if self.phase != .holdPause { self.phase = .holdPause; self.stopWorkers(); self.statusKey = "hold_sleep" }
                } else {
                    self.nominalStreakSeconds += 5
                    if self.nominalStreakSeconds >= 240 { self.stop(key: "wind_timeout", blocked: true); return }
                    if (self.elapsedSeconds % 60) < 10 {
                        if self.phase != .holdPulse { self.phase = .holdPulse; self.setComputeLoad(threads: 1, sleepUs: 14000); self.statusKey = "hold_pulse" }
                    } else if self.phase != .holdPause {
                        self.phase = .holdPause; self.stopWorkers(); self.statusKey = "hold_rest"
                    }
                }
            case .cooldown:
                if self.elapsedSeconds - self.phaseStartSeconds >= 180 && self.thermalState == .nominal {
                    self.phase = .holdPause; self.statusKey = "hold_sleep"
                }
            case .idle, .blocked: break
            }
        }
    }

    private func enterCooldown(_ key: String) {
        stopWorkers(); phase = .cooldown; phaseStartSeconds = elapsedSeconds; statusKey = key
    }

    private func setComputeLoad(threads: Int, sleepUs: useconds_t) {
        stopWorkers(); workerActive = true; activeThreads = threads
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

    private func stopWorkers() { workerActive = false; activeThreads = 0 }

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
            audioPlayer?.numberOfLoops = -1; audioPlayer?.volume = 0.0; audioPlayer?.play()
        } catch {}
    }

    var localizedStatus: String {
        switch statusKey {
        case "charging_stop": return t("Подключена зарядка — подогрев отключен", "Charger connected — heating disabled")
        case "unplug_first": return t("Отключите кабель перед запуском", "Unplug cable before starting")
        case "already_warm": return t("Корпус уже в рабочей зоне (~31°C)", "Body already in target zone (~31°C)")
        case "too_hot": return t("Корпус горячий, требуется охлаждение", "Device is hot, cooling required")
        case "probe_start": return t("Тест холодного старта АКБ (30 сек)...", "Cold-start battery probe (30s)...")
        case "boost_start": return t("Плавный прогрев до +28…+32°C", "Smooth warmup to +28…+32°C")
        case "overheat_pause": return t("Достигнут предел нагрева — пауза 3 мин", "Heat limit reached — 3 min cooldown")
        case "spike_pause": return t("Быстрый скачок температуры — пауза 3 мин", "Fast thermal spike — 3 min cooldown")
        case "wind_timeout": return t("Сильный мороз: корпус продувается — стоп", "Extreme cold: heat loss too fast — stopped")
        case "hold_sleep": return t("Целевая зона (~31°C) — экономичный сон", "Target zone (~31°C) — eco sleep")
        case "hold_pulse": return t("Микро-импульс догрева (10 сек)...", "Micro heating pulse (10s)...")
        case "hold_rest": return t("Пауза восстановления вольтажа (50 сек)", "Voltage recovery pause (50s)")
        case "stopped_user": return t("Остановлено (расход в простое: 0%)", "Stopped (idle drain: 0%)")
        default: return t("Готов к защите АКБ на морозе", "Ready to protect battery in cold")
        }
    }
}
