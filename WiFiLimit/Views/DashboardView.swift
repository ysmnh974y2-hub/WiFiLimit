import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: UsageStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var isRefreshing = false

    private var calculator: TrafficCalculator {
        TrafficCalculator(limitBytes: store.settings.dailyLimitBytes)
    }

    private var progress: Double {
        min(1, calculator.percentage(used: store.today.totalBytes) / 100)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Text("WiFi Limit")
                            .font(.largeTitle.bold())
                        Text("Денний ліміт Wi-Fi")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 18)

                    ZStack {
                        Circle()
                            .stroke(.quaternary, lineWidth: 16)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(progress >= 1 ? .red : .green,
                                    style: StrokeStyle(lineWidth: 16, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 5) {
                            Text("\(Int(calculator.percentage(used: store.today.totalBytes).rounded()))%")
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .contentTransition(.numericText())
                            Text("використано")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 220, height: 220)
                    .padding(.vertical, 4)

                    VStack(spacing: 8) {
                        Text("Використано: \(calculator.gigabytes(store.today.totalBytes)) з \(calculator.gigabytes(store.settings.dailyLimitBytes))")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Text("Залишилось: \(calculator.gigabytes(calculator.remainingBytes(used: store.today.totalBytes)))")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.green)
                    }

                    VStack(spacing: 8) {
                        Label(store.statusMessage, systemImage: store.isWiFiActive ? "wifi" : "wifi.slash")
                            .font(.footnote)
                            .foregroundStyle(store.isWiFiActive ? .green : .secondary)
                            .multilineTextAlignment(.center)

                        Text("Останнє оновлення: \(store.today.lastUpdated?.formatted(date: .abbreviated, time: .shortened) ?? "немає даних")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            isRefreshing = true
                            await store.refresh()
                            isRefreshing = false
                        }
                    } label: {
                        Label("Оновити зараз", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isRefreshing)

                    Text("Увага: iOS не надає застосункам гарантованого системного лічильника всього Wi-Fi трафіку. Цей експериментальний показник може бути неповним, не охоплювати весь трафік і не оновлюватися у фоні.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
                .padding()
            }
            .navigationBarHidden(true)
            .task {
                while !Task.isCancelled {
                    if scenePhase == .active {
                        await store.refresh()
                    }
                    try? await Task.sleep(for: .seconds(30))
                }
            }
        }
    }
}
