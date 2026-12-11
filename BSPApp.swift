import SwiftUI

@main
struct BSPApp: App {
    @StateObject private var governor = SmartThermalGovernor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(governor)
                .onOpenURL { url in
                    governor.handleIncomingURL(url)
                }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var governor: SmartThermalGovernor

    var thermalDescription: String {
        switch governor.thermalState {
        case .nominal: return "Холодно / Норма (<31°C)"
        case .fair: return "Рабочая зона (~31–32°C)"
        case .serious: return "Горячо (Стоп)"
        case .critical: return "Перегрев (Стоп)"
        @unknown default: return "Норма"
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("❄️ BatterySnowProtect")
                    .font(.title2.bold())
                Text(governor.phase.rawValue)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(governor.isRunning ? .orange : .secondary)
                Text(governor.statusDetail)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(.top, 24)

            VStack(spacing: 14) {
                HStack {
                    Text("Состояние корпуса:")
                    Spacer()
                    Text(thermalDescription)
                        .bold()
                        .foregroundColor(governor.thermalState == .fair ? .green : .blue)
                }
                Divider()
                HStack {
                    Text("Заряд аккумулятора:")
                    Spacer()
                    Text("\(governor.batteryLevel)% \(governor.isCharging ? "⚡️" : "")")
                        .bold()
                        .foregroundColor(governor.batteryLevel < 35 ? .red : .primary)
                }
                if let temp = governor.outdoorTemp {
                    Divider()
                    HStack {
                        Text("Погода с сайта:")
                        Spacer()
                        Text("\(temp)°C").bold()
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .cornerRadius(16)

            Spacer()

            Button(action: {
                if governor.isRunning {
                    governor.stop()
                } else {
                    governor.start()
                }
            }) {
                Text(governor.isRunning ? "Остановить термостат" : "Запустить термостат")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(governor.isRunning ? Color.red : Color.blue)
                    .cornerRadius(16)
            }

            VStack(spacing: 4) {
                HStack(spacing: 12) {
                    Link("Dev: @anigilated", destination: URL(string: "https://t.me/anigilated")!)
                    Text("•").foregroundColor(.secondary)
                    Link("Канал: iOS Sea", destination: URL(string: "https://t.me/ios_sea")!)
                }
                .font(.caption)
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal)
    }
}
