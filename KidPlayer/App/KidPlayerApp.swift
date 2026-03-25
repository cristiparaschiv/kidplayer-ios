import SwiftUI
import SwiftData

@main
struct KidPlayerApp: App {
    let modelContainer: ModelContainer
    let dependencies: DependencyContainer

    @State private var initError: String?

    init() {
        let schema = Schema([
            MediaItemModel.self,
            LibraryModel.self,
            DownloadModel.self,
            WatchHistoryModel.self,
            FavoriteModel.self,
            SearchHistoryModel.self,
            PlayerRewardModel.self
        ])

        let modelConfiguration = ModelConfiguration(
            "KidPlayer",
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            modelContainer = container
            dependencies = DependencyContainer(modelContext: container.mainContext)
        } catch {
            // Fallback: try in-memory container so the app doesn't crash
            let fallbackConfig = ModelConfiguration(
                "KidPlayerFallback",
                schema: schema,
                isStoredInMemoryOnly: true
            )
            let container = try! ModelContainer(for: schema, configurations: [fallbackConfig])
            modelContainer = container
            dependencies = DependencyContainer(modelContext: container.mainContext)
            _initError = State(initialValue: "Failed to load saved data. Your data won't be saved this session.")
        }
    }

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(dependencies)
                .environment(dependencies.networkMonitor)
                .environment(dependencies.screenTimeManager)
                .overlay(alignment: .top) {
                    if let error = initError {
                        Text(error)
                            .font(.callout)
                            .foregroundStyle(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.orange)
                    }
                }
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                dependencies.screenTimeManager.startTracking()
                SoundManager.shared.playBackgroundMusic()
            case .inactive, .background:
                dependencies.screenTimeManager.stopTracking()
                SoundManager.shared.stopBackgroundMusic()
            @unknown default:
                break
            }
        }
    }
}

/// Root content view with splash → setup → home navigation
struct ContentView: View {
    @Environment(DependencyContainer.self) private var deps
    @Environment(ScreenTimeManager.self) private var screenTimeManager
    @State private var router = AppRouter()
    @State private var showTimeLimitBlock = false
    @State private var showSettingsFromBlock = false
    @SceneStorage("selectedTab") private var savedTab: String = "home"

    var body: some View {
        ZStack {
            Group {
                switch router.currentRoute {
                case .splash:
                    SplashScreen(
                        onNavigateToHome: { router.navigateToHome() },
                        onNavigateToSetup: { router.navigateToSetup() }
                    )

                case .setup:
                    SetupScreen(
                        onSetupComplete: { router.navigateToHome() }
                    )

                case .home:
                    MainTabView(
                        onLogout: {
                            Task {
                                await deps.jellyfinRepository.logout()
                                router.navigateToSetup()
                            }
                        },
                        savedTab: $savedTab
                    )
                }
            }
            .animation(.easeInOut(duration: 0.3), value: router.currentRoute)

            // Full-screen time limit block (covers entire app)
            if showTimeLimitBlock && router.currentRoute == .home {
                AppTimeLimitOverlay(
                    dailyLimit: screenTimeManager.config.dailyLimitMinutes,
                    usedMinutes: screenTimeManager.getCurrentActiveMinutes(),
                    onAskParent: { showSettingsFromBlock = true }
                )
                .transition(.opacity)
            }
        }
        // Check screen time and access schedule every 10 seconds
        .onReceive(Timer.publish(every: 10, on: .main, in: .common).autoconnect()) { _ in
            if router.currentRoute == .home {
                let schedule = deps.keychain.getAccessSchedule()
                let blocked = screenTimeManager.isLimitReached || (schedule.isEnabled && !schedule.isCurrentTimeAllowed())
                withAnimation {
                    showTimeLimitBlock = blocked
                }
            }
        }
        .onChange(of: screenTimeManager.config.isEnabled) { _, enabled in
            if !enabled { showTimeLimitBlock = false }
        }
        .sheet(isPresented: $showSettingsFromBlock) {
            SettingsScreen(
                onDismiss: {
                    showSettingsFromBlock = false
                    // Re-check after settings change (parent may have extended time)
                    showTimeLimitBlock = screenTimeManager.isLimitReached
                },
                onLogout: {
                    showSettingsFromBlock = false
                    Task {
                        await deps.jellyfinRepository.logout()
                        router.navigateToSetup()
                    }
                }
            )
        }
    }
}

/// Full-screen overlay blocking the entire app when time limit is reached
struct AppTimeLimitOverlay: View {
    let dailyLimit: Int
    let usedMinutes: Int
    let onAskParent: () -> Void

    @State private var breatheAlpha: Double = 0.6

    var body: some View {
        ZStack {
            Color.kidPlayerBackground
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                // Moon icon with breathing animation
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 100))
                    .foregroundStyle(Color.kidPlayerAccent)
                    .opacity(breatheAlpha)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                            breatheAlpha = 1.0
                        }
                    }

                Spacer().frame(height: 16)

                Text("Time for a break!")
                    .font(.largeTitle.weight(.bold))

                Text("You've used all \(dailyLimit) minutes for today")
                    .font(.title3)
                    .foregroundStyle(.secondary)

                Text("Come back tomorrow!")
                    .font(.body)
                    .foregroundStyle(.tertiary)

                Spacer().frame(height: 32)

                Button {
                    onAskParent()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                        Text("Ask a Parent")
                    }
                    .font(.title3.weight(.semibold))
                    .frame(height: KPDimensions.touchTargetRecommended)
                    .padding(.horizontal, 32)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.kidPlayerPrimary)
                .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))

                Text("A parent can extend your time in Settings")
                    .font(.caption)
                    .foregroundStyle(.tertiary)

                Spacer()
            }
            .padding(40)
        }
    }
}

