import SwiftUI

extension String: @retroactive Identifiable {
    public var id: String { self }
}

/// Main tab bar navigation with 5 kid-friendly tabs
struct MainTabView: View {
    @Environment(DependencyContainer.self) private var deps
    let onLogout: () -> Void
    @Binding var savedTab: String

    @State private var selectedTab: Tab = .home
    @State private var playingVideoId: String?
    @State private var homeRefreshId = UUID()
    @State private var showSettings = false

    enum Tab: String, CaseIterable {
        case home, games, downloads, search, favorites

        var title: String {
            switch self {
            case .home: "Home"
            case .games: "Games"
            case .downloads: "Downloads"
            case .search: "Search"
            case .favorites: "Favorites"
            }
        }

        var icon: String {
            switch self {
            case .home: "house.fill"
            case .games: "gamecontroller.fill"
            case .downloads: "arrow.down.circle.fill"
            case .search: "magnifyingglass"
            case .favorites: "heart.fill"
            }
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            // Home Tab
            HomeScreen(
                onVideoClick: { videoId in
                    playingVideoId = videoId
                },
                onSettingsClick: {
                    showSettings = true
                },
                refreshId: homeRefreshId
            )
            .tabItem {
                Label(Tab.home.title, systemImage: Tab.home.icon)
            }
            .tag(Tab.home)

            // Games Tab
            GamesHubScreen()
            .tabItem {
                Label(Tab.games.title, systemImage: Tab.games.icon)
            }
            .tag(Tab.games)

            // Downloads Tab
            DownloadedScreen(
                onVideoClick: { videoId in
                    playingVideoId = videoId
                }
            )
            .tabItem {
                Label(Tab.downloads.title, systemImage: Tab.downloads.icon)
            }
            .tag(Tab.downloads)

            // Search Tab
            SearchScreen(
                onVideoClick: { videoId in
                    playingVideoId = videoId
                }
            )
            .tabItem {
                Label(Tab.search.title, systemImage: Tab.search.icon)
            }
            .tag(Tab.search)

            // Favorites Tab
            FavoritesScreen(
                onVideoClick: { videoId in
                    playingVideoId = videoId
                }
            )
            .tabItem {
                Label(Tab.favorites.title, systemImage: Tab.favorites.icon)
            }
            .tag(Tab.favorites)
        }
        .tint(Color.kidPlayerPrimary)
        .fullScreenCover(item: $playingVideoId) { videoId in
            PlayerScreen(
                mediaItemId: videoId,
                onDismiss: { playingVideoId = nil }
            )
        }
        .onChange(of: playingVideoId) { oldValue, newValue in
            if newValue != nil {
                // Entering player - stop background music
                SoundManager.shared.stopBackgroundMusic()
            } else if oldValue != nil {
                // Leaving player - resume music and refresh home
                homeRefreshId = UUID()
                SoundManager.shared.playBackgroundMusic()
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsScreen(
                onDismiss: { showSettings = false },
                onLogout: {
                    showSettings = false
                    onLogout()
                }
            )
        }
        .onAppear {
            // Restore saved tab
            if let tab = Tab(rawValue: savedTab) { selectedTab = tab }
        }
        .onChange(of: selectedTab) { _, newTab in
            savedTab = newTab.rawValue
        }
    }
}

/// Placeholder screen for tabs not yet implemented
struct PlaceholderTab: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: icon)
                    .font(.system(size: 60))
                    .foregroundStyle(Color.kidPlayerPrimary.opacity(0.5))

                Text(title)
                    .font(.title.weight(.bold))

                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.kidPlayerBackground)
            .navigationTitle(title)
        }
    }
}
