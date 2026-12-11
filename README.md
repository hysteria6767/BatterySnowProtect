# BatterySnowProtect (BSP)

**RU** | [EN](#english-version)

**BatterySnowProtect (BSP)** — автономная iOS-утилита с открытым исходным кодом и интерфейсом в стиле **Liquid Glass**, разработанная для защиты литий-ионных аккумуляторов iPhone от глубокого переохлаждения, резкой просадки напряжения и морозного троттлинга без использования джейлбрейка.

- **Разработчик:** [@anigilated](https://t.me/anigilated)
- **Исходный код:** [[https://github.com](https://github.com/hysteria6767/BatterySnowProtect/tree/main)](https://github.com/hysteria6767/BatterySnowProtect/tree/main)

---

## О проекте и решаемая проблема

При отрицательных температурах внутреннее сопротивление литий-ионного аккумулятора резко возрастает. Это приводит к двум проблемам:
1. Контроллер питания iOS искусственно ограничивает пиковые частоты процессора (холодный троттлинг) или аварийно выключает устройство при наличии 30–50% заряда.
2. Подача высокой нагрузки на уже промерзшую ячейку может вызвать деградацию анода (lithium plating) и вздутие аккумулятора.

**BSP** решает эту задачу с помощью двухфазного закрытого термостата (`Closed-Loop Thermal Governor`), который мягко выводит плату и аккумулятор в оптимальный температурный коридор **+28…+32 °C** и удерживает его в заблокированном состоянии без перегрузки производительных ядер процессора.

---

## Ключевые особенности и архитектура

### 1. Векторный движок на E-ядрах CPU (`Accelerate` / `vDSP`)
Вместо графического процессора (Metal/GPU), задачи которого iOS принудительно завершает при блокировке экрана, BSP использует векторные вычисления из стандартного фреймворка `Accelerate` (`vDSP_vmul`, `vDSP_vadd`) в фоновых очередях с приоритетом `DispatchQueue.global(qos: .utility)`.
- Нагрузка распределяется исключительно на энергоэффективные ядра (Efficiency Cores).
- Производительные ядра (Performance Cores) остаются полностью свободными — интерфейс iOS работает плавно, без задержек и троттлинга.

### 2. Фоновая работа в кармане (`AVAudioSession` 8 кГц)
Для предотвращения заморозки приложения системой после блокировки экрана используется низкоэнергетический аудио-якорь (программно сгенерированный беззвучный WAV-буфер 8000 Гц, моно, громкость `0.0`) с категорией `.playback` и опцией `.mixWithOthers`.
- Не прерывает воспроизведение музыки и не снижает громкость в наушниках.
- В режиме ожидания (когда термостат остановлен) фоновый расход заряда равен **0%**.

### 3. Двухфазный алгоритм терморегуляции (`Boost -> Hold`)

| Фаза работы | Условие активации | Поведение контроллера |
| :--- | :--- | :--- |
| **Soft Probe (Мягкий старт)** | Температура воздуха `< -10 °C` | 30-секундный тест минимальной нагрузкой (1 E-ядро) для проверки реакции ячейки АКБ. |
| **Boost (Плавный разгон)** | `thermalState == .nominal` | Ступенчатое повышение нагрузки (от 1 до 3 потоков E-ядер за 25 сек) до достижения рабочей зоны `~31 °C`. |
| **Hold (Удержание тепла)** | `thermalState == .fair` | Вычисления ставятся на паузу. При остывании корпуса обратно до `.nominal` включаются микро-импульсы (10 сек работа / 50 сек пауза). |
| **Cooldown (Охлаждение)** | Слишком быстрый скачок или `.serious` | Принудительная остановка вычислений на 3 минуты для защиты от перегрева. |

### 4. Многоуровневая система защиты аккумулятора
- **Блокировка при зарядке:** При подключении кабеля питания или внешнего аккумулятора (`UIDevice.batteryState`) нагрев мгновенно отключается для предотвращения перегрева и деградации ячейки.
- **Детектор переохлаждения:** Если за первые 30–45 секунд работы фиксируется резкая просадка заряда (`>= 2%`), термостат блокирует работу, предотвращая повреждение промерзшей батареи.
- **Отсечка по уровню заряда:** Автоматическое завершение работы при снижении заряда ниже **35%**.
- **Таймаут продуваемости:** Если за 4 минуты непрерывных импульсов корпус не переходит из `.nominal` в `.fair` (тепло уходит быстрее, чем генерируется), система отключается для сохранения остатка заряда.

### 5. Интерфейс Liquid Glass
- Адаптивный полупрозрачный дизайн с плавающей панелью навигации.
- Поддержка системной, темной и светлой тем оформления.
- Полная локализация на русский и английский языки.
- Автоматическая облачная сборка неподписанного `.ipa` через GitHub Actions (`macos-15` + `xcodegen`).

---

## Установка и сборка

### Способ 1: Скачивание готового `.ipa` из GitHub Actions
1. Откройте вкладку **Actions** в верхней панели репозитория.
2. Выберите последнюю успешную сборку (отмечена зеленым индикатором).
3. Пролистайте страницу вниз до раздела **Artifacts** и скачайте архив **`bsp-project-1.0`**.
4. Распакуйте `.zip` и установите полученный файл **`bsp-project-1.0.ipa`** на iPhone с помощью **SideStore**, **AltStore**, **LiveContainer** или **TrollStore**.

### Способ 2: Локальная сборка на macOS
```bash
git clone https://github.com/hysteria6767/BatterySnowProtect/tree/main
cd BatterySnowProtect
brew install xcodegen
xcodegen generate
xcodebuild -project BatterySnowProtect.xcodeproj -scheme BatterySnowProtect -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
```

---

## Отказ от ответственности
Проект распространяется по принципу «как есть» (AS IS) в образовательных и исследовательских целях. Разработчик не несет ответственности за состояние изношенных или неоригинальных аккумуляторов при эксплуатации в экстремальных погодных условиях.

---
---

<a name="english-version"></a>
# BatterySnowProtect (BSP) — English Version

[RU](#batterysnowprotect-bsp) | **EN**

**BatterySnowProtect (BSP)** is an open-source, standalone iOS utility featuring a **Liquid Glass** interface, designed to protect iPhone lithium-ion batteries from deep overcooling, sudden voltage drops, and cold-induced CPU throttling without requiring a jailbreak.

- **Developer:** [@anigilated](https://t.me/anigilated)
- **Source Code:** [[https://github.com](https://github.com/hysteria6767/BatterySnowProtect/tree/main)]([https://github.com](https://github.com/hysteria6767/BatterySnowProtect/tree/main))

---

## Overview & Problem Statement

In sub-zero environments, the internal resistance of a lithium-ion cell increases significantly, causing two major issues:
1. The iOS power controller artificially throttles peak CPU frequencies (cold throttling) or triggers unexpected shutdowns even at 30–50% battery charge.
2. Applying a heavy load to a frozen cell can cause lithium plating on the anode and battery swelling.

**BSP** addresses this via a closed-loop two-phase thermal governor that gently brings the logic board and battery into an optimal **+28…+32 °C** operating window and maintains it in the background while keeping performance CPU cores completely free.

---

## Key Features & Architecture

### 1. Efficiency-Core Vector Engine (`Accelerate` / `vDSP`)
Instead of using Metal/GPU (which iOS terminates immediately when the screen is locked), BSP utilizes vectorized floating-point operations from Apple's native `Accelerate` framework (`vDSP_vmul`, `vDSP_vadd`) inside `DispatchQueue.global(qos: .utility)` background queues.
- Workloads are scheduled strictly onto Efficiency Cores (E-cores).
- Performance Cores (P-cores) remain untouched, ensuring zero UI lag and zero thermal throttling.

### 2. Pocket Background Execution (`AVAudioSession` 8 kHz)
To prevent iOS from suspending the thermal monitor when the device is locked in a pocket, BSP uses an ultra-low-power silent audio anchor (programmatically generated 8000 Hz mono WAV buffer at `0.0` volume) configured with `.playback` and `.mixWithOthers`.
- Never interrupts music playback or ducks audio volume.
- Consumes **0% background battery** when the thermostat is idle.

### 3. Two-Phase Thermal Regulation (`Boost -> Hold`)

| Phase | Trigger Condition | Governor Behavior |
| :--- | :--- | :--- |
| **Soft Probe** | Outdoor temp `< -10 °C` | 30-second minimal load test (1 E-core) to verify cell voltage stability before ramp-up. |
| **Boost** | `thermalState == .nominal` | Gradual step-up load (1 to 3 E-core threads over 25s) until reaching the `~31 °C` target zone. |
| **Hold** | `thermalState == .fair` | Compute threads pause. If the chassis cools back to `.nominal`, micro-pulses (10s work / 50s rest) engage. |
| **Cooldown** | Rapid thermal spike or `.serious` | Immediate 3-minute compute halt to prevent overheating. |

### 4. Multi-Layer Battery Safety System
- **Charging Lock:** Instantly disables heating whenever a charger or power bank is connected (`UIDevice.batteryState`).
- **Overcooling Detector:** Immediately aborts heating if battery percentage drops rapidly (`>= 2%`) within the first 30–45 seconds.
- **Low-Battery Cutoff:** Automatically shuts down when battery level falls below **35%**.
- **Heat-Loss Timeout:** Terminates operation if the device fails to transition from `.nominal` to `.fair` within 4 minutes of continuous pulses.

### 5. Liquid Glass Interface
- Translucent glassmorphism UI with a floating animated capsule tab bar.
- Supports System, Dark, and Light appearance modes.
- Bilingual interface (Russian and English).
- Automated cloud `.ipa` compilation via GitHub Actions (`macos-15` + `xcodegen`).

---

## Installation & Build

### Option 1: Download Pre-built `.ipa` from GitHub Actions
1. Navigate to the **Actions** tab at the top of this repository.
2. Select the latest successful workflow run (green checkmark).
3. Scroll down to the **Artifacts** section and download **`bsp-project-1.0`**.
4. Extract the `.zip` archive and sideload **`bsp-project-1.0.ipa`** using **SideStore**, **AltStore**, **LiveContainer**, or **TrollStore**.

### Option 2: Build Locally on macOS
```bash
git clone [https://github.com](https://github.com/hysteria6767/BatterySnowProtect/tree/main)
cd BatterySnowProtect
brew install xcodegen
xcodegen generate
xcodebuild -project BatterySnowProtect.xcodeproj -scheme BatterySnowProtect -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO build
```

---

## Disclaimer

This software is provided "AS IS" for educational and research purposes. The developer is not responsible for the behavior of degraded or third-party batteries under extreme environmental conditions.
