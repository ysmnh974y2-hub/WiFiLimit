import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: UsageStore
    @State private var limitGB = 2.0
    @State private var resetTime = Calendar.current.date(from: DateComponents(hour: 0, minute: 0)) ?? .now

    var body: some View {
        NavigationStack {
            Form {
                Section("Денний ліміт") {
                    HStack {
                        Text("Ліміт")
                        Spacer()
                        Text(String(format: "%.1f GB", limitGB))
                            .monospacedDigit()
                    }
                    Slider(value: $limitGB, in: 0.5...20, step: 0.5)
                        .onChange(of: limitGB) { _, value in
                            var settings = store.settings
                            settings.dailyLimitBytes = Int64(value * 1_000_000_000)
                            store.updateSettings(settings)
                        }
                }

                Section("Скидання лічильника") {
                    DatePicker("Час скидання", selection: $resetTime, displayedComponents: .hourAndMinute)
                        .onChange(of: resetTime) { _, value in
                            let components = Calendar.current.dateComponents([.hour, .minute], from: value)
                            var settings = store.settings
                            settings.resetHour = components.hour ?? 0
                            settings.resetMinute = components.minute ?? 0
                            store.updateSettings(settings)
                        }
                    Text("Поки що денна історія розділяється за календарною датою. Налаштований час скидання буде повністю активований у наступній версії.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Сповіщення") {
                    Toggle("Увімкнути сповіщення", isOn: Binding(
                        get: { store.settings.notificationsEnabled },
                        set: { value in
                            var settings = store.settings
                            settings.notificationsEnabled = value
                            store.updateSettings(settings)
                            if value { Task { await store.requestNotifications() } }
                        }
                    ))

                    ForEach([70, 90, 100], id: \.self) { threshold in
                        Toggle("\(threshold)%", isOn: Binding(
                            get: { store.settings.alertThresholds.contains(threshold) },
                            set: { enabled in
                                var settings = store.settings
                                if enabled {
                                    settings.alertThresholds.append(threshold)
                                } else {
                                    settings.alertThresholds.removeAll { $0 == threshold }
                                }
                                store.updateSettings(settings)
                            }
                        ))
                    }
                    .disabled(!store.settings.notificationsEnabled)
                }

                Section("Про точність") {
                    Text("Застосунок використовує експериментальні системні лічильники інтерфейсів. iOS не гарантує доступ до всього Wi-Fi трафіку, і фоновий збір не гарантований. Не використовуйте показник як точний засіб контролю тарифного ліміту.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Налаштування")
            .onAppear {
                limitGB = Double(store.settings.dailyLimitBytes) / 1_000_000_000
                resetTime = Calendar.current.date(from: DateComponents(
                    hour: store.settings.resetHour,
                    minute: store.settings.resetMinute
                )) ?? .now
            }
        }
    }
}
