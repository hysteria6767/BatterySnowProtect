import SwiftUI

@main
struct BSPApp: App {
    @StateObject private var gov = SmartThermalGovernor()

    var body: some Scene {
        WindowGroup {
            MainRootView()
                .environmentObject(gov)
                .preferredColorScheme(gov.appTheme.colorScheme)
                .onOpenURL { url in gov.handleIncomingURL(url) }
        }
    }
}

struct MainRootView: View {
    @EnvironmentObject var gov: SmartThermalGovernor
    @State private var selectedTab: Int = 0
    @Namespace private var tabAnim

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.blue.opacity(0.22), Color.cyan.opacity(0.10), Color(.systemBackground)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("BSP Project")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                    Text(selectedTab == 0 ? gov.t("Главная", "Home") : gov.t("Настройки", "Settings"))
                        .font(.title3.weight(.semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 12)

                if selectedTab == 0 {
                    HomeTabView()
                } else {
                    SettingsTabView()
                }

                Spacer(minLength: 0)

                LiquidGlassTabBar(selectedTab: $selectedTab, namespace: tabAnim)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
    }
}

struct HomeTabView: View {
    @EnvironmentObject var gov: SmartThermalGovernor

    var thermalLabel: String {
        switch gov.thermalState {
        case .nominal: return gov.t("Холодно / Норма (<31°C)", "Cold / Nominal (<31°C)")
        case .fair: return gov.t("Рабочая зона (~31–32°C)", "Target Zone (~31–32°C)")
        case .serious: return gov.t("Горячо (~39°C — Стоп)", "Hot (~39°C — Stop)")
        case .critical: return gov.t("Перегрев (>42°C — Стоп)", "Overheat (>42°C — Stop)")
        @unknown default: return "Nominal"
        }
    }

    var thermalColor: Color {
        switch gov.thermalState {
        case .nominal: return .cyan
        case .fair: return .green
        case .serious, .critical: return .red
        @unknown default: return .blue
        }
    }

    var body: some View {
        VStack(spacing: 18) {
            Button(action: {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    if gov.isRunning { gov.stop() } else { gov.start() }
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: gov.isRunning ? "flame.fill" : "snowflake")
                        .font(.title2.bold())
                        .foregroundColor(gov.isRunning ? .orange : .cyan)
                    Text(gov.isRunning ? gov.t("Остановить подогрев", "Stop Heating") : gov.t("Запустить подогрев", "Start Heating"))
                        .font(.headline.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .background(.ultraThinMaterial)
                .background(gov.isRunning ? Color.orange.opacity(0.22) : Color.blue.opacity(0.20))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.4), lineWidth: 1.2))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 14) {
                Text(gov.t("Информация об аккумуляторе", "Battery & Thermal Info")).font(.headline)
                Text(gov.localizedStatus).font(.subheadline).foregroundColor(gov.isRunning ? .orange : .secondary)
                Divider().opacity(0.4)

                InfoRow(title: gov.t("Заряд АКБ", "Battery Level"), value: String(gov.batteryLevel) + "%", valueColor: gov.batteryLevel < 35 ? .red : .primary)
                InfoRow(title: gov.t("Состояние питания", "Power State"), value: gov.isCharging ? gov.t("Заряжается (блок)", "Charging (locked)") : gov.t("От аккумулятора", "On Battery"), valueColor: gov.isCharging ? .orange : .secondary)
                InfoRow(title: gov.t("Нагрев корпуса", "Thermal State"), value: thermalLabel, valueColor: thermalColor)
                InfoRow(title: gov.t("Энергосбережение", "Low Power Mode"), value: gov.isLowPower ? gov.t("Включено", "Enabled") : gov.t("Выключено", "Off"), valueColor: .secondary)

                if let temp = gov.outdoorTemp {
                    InfoRow(title: gov.t("Погода на улице", "Outdoor Weather"), value: String(temp) + "°C", valueColor: .cyan)
                }

                Divider().opacity(0.4)
                Text(gov.t("* Циклы и реальная емкость (мАч) скрыты песочницей iOS без джейлбрейка", "* Cycle count & mAh capacity are restricted by iOS sandbox"))
                    .font(.caption2).foregroundColor(.secondary)
            }
            .padding(20)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.35), lineWidth: 1))
        }
    }
}

struct InfoRow: View {
    let title: String
    let value: String
    let valueColor: Color

    var body: some View {
        HStack {
            Text(title).font(.subheadline).foregroundColor(.secondary)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold)).foregroundColor(valueColor)
        }
    }
}

struct SettingsTabView: View {
    @EnvironmentObject var gov: SmartThermalGovernor

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text(gov.t("Тема оформления", "Appearance")).font(.subheadline.weight(.semibold))
                Picker("Theme", selection: $gov.appTheme) {
                    Text(gov.t("Системная", "System")).tag(AppTheme.system)
                    Text(gov.t("Темная", "Dark")).tag(AppTheme.dark)
                    Text(gov.t("Светлая", "Light")).tag(AppTheme.light)
                }.pickerStyle(.segmented)
            }
            .padding(18).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 10) {
                Text(gov.t("Язык интерфейса", "Language")).font(.subheadline.weight(.semibold))
                Picker("Lang", selection: $gov.appLang) {
                    Text("Русский").tag(AppLang.ru)
                    Text("English").tag(AppLang.en)
                }.pickerStyle(.segmented)
            }
            .padding(18).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 22))

            VStack(spacing: 14) {
                Link(destination: URL(string: "https://t.me")!) {
                    HStack(spacing: 12) {
                        TelegramIconView()
                        Text(gov.t("Разработчик: t.me/anigilated", "Developer: t.me/anigilated")).font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.caption).foregroundColor(.secondary)
                    }
                }
                Divider().opacity(0.4)
                Link(destination: URL(string: "https://t.me")!) {
                    HStack(spacing: 12) {
                        TelegramIconView()
                        Text(gov.t("Канал: t.me/ios_sea", "Channel: t.me/ios_sea")).font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.caption).foregroundColor(.secondary)
                    }
                }
                Divider().opacity(0.4)
                Link(destination: URL(string: "https://github.com")!) {
                    HStack(spacing: 12) {
                        GitHubIconView()
                        Text("GitHub: BatterySnowProtect").font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(18).background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 22))
        }
    }
}

struct LiquidGlassTabBar: View {
    @Binding var selectedTab: Int
    var namespace: Namespace.ID

    var body: some View {
        HStack(spacing: 8) {
            tabButton(index: 0, icon: "slider.horizontal.3")
            tabButton(index: 1, icon: "gearshape.fill")
        }
        .padding(6).background(.ultraThinMaterial).clipShape(Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.4), lineWidth: 1.2))
    }

    @ViewBuilder
    private func tabButton(index: Int, icon: String) -> some View {
        let isSelected = selectedTab == index
        Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selectedTab = index }
        }) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundColor(isSelected ? .primary : .secondary)
                .frame(maxWidth: isSelected ? .infinity : 74)
                .frame(height: 50)
                .background {
                    if isSelected {
                        Capsule().fill(.thinMaterial).overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1)).matchedGeometryEffect(id: "ACTIVE_TAB", in: namespace)
                    }
                }
        }.buttonStyle(.plain)
    }
}
