import SwiftUI
import SwiftData

/// Main home screen with video grid, library tabs, and recently added row.
struct HomeScreen: View {
    @Environment(DependencyContainer.self) private var deps
    @Environment(\.modelContext) private var modelContext
    let onVideoClick: (String) -> Void
    let onSettingsClick: () -> Void
    var refreshId: UUID = UUID()

    @State private var viewModel: HomeViewModel?

    var body: some View {
        let vm = viewModel ?? HomeViewModel(
            repository: deps.jellyfinRepository,
            networkMonitor: deps.networkMonitor,
            downloadManager: deps.downloadManager,
            modelContext: modelContext
        )

        NavigationStack {
            ZStack {
                Color.kidPlayerBackground.ignoresSafeArea()

                Image("cartoon_background")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .opacity(0.12)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Offline banner
                    OfflineBanner(networkState: deps.networkMonitor.state)

                    // Main content
                    mainContent(vm: vm)
                }
                .refreshable {
                    vm.refresh()
                    // Small delay to show the refresh indicator
                    try? await Task.sleep(for: .milliseconds(500))
                }

                // Error snackbar overlay (when there's an error but also cached content)
                if vm.uiState.error != nil && !vm.uiState.mediaItems.isEmpty {
                    VStack {
                        Spacer()
                        errorSnackbar(vm: vm)
                    }
                }
            }
            .navigationTitle("All Videos")
            .navigationBarTitleDisplayMode(.large)
            .toolbarTitleMenu {}
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            vm.refresh()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 18, weight: .medium))
                        }
                        .accessibilityLabel("Refresh videos")

                        Button(action: onSettingsClick) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.kidPlayerError)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .stroke(Color.kidPlayerError, lineWidth: 1.5)
                                )
                        }
                        .accessibilityLabel("Parent settings (locked)")
                    }
                }
            }
            .toolbarBackground(Color.kidPlayerPrimaryContainer, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .onAppear {
            if viewModel == nil {
                let newVM = HomeViewModel(
                    repository: deps.jellyfinRepository,
                    networkMonitor: deps.networkMonitor,
                    downloadManager: deps.downloadManager,
                    modelContext: modelContext
                )
                viewModel = newVM
                newVM.load()
            }
        }
        .onChange(of: refreshId) { _, _ in
            // Refresh content when returning from the player
            viewModel?.refresh()
        }
    }

    // MARK: - Main Content

    @ViewBuilder
    private func mainContent(vm: HomeViewModel) -> some View {
        if !vm.uiState.isServerConfigured {
            ParentSetupBanner(onSetupClick: onSettingsClick)
        } else if vm.uiState.isLoading {
            VideoGridShimmer(columns: 3, itemCount: 9)
                .accessibilityLabel("Loading videos, please wait")
        } else if vm.uiState.hasError && vm.uiState.mediaItems.isEmpty {
            ErrorStateView(
                errorType: vm.uiState.errorType,
                message: vm.uiState.error,
                onRetry: { vm.retry() }
            )
        } else if vm.uiState.isEmpty {
            EmptyStateView(
                title: "No Videos Yet",
                description: "Videos will appear here when they're added to your library"
            )
        } else {
            contentWithGrid(vm: vm)
        }
    }

    // MARK: - Content with Tabs + Grid

    @ViewBuilder
    private func contentWithGrid(vm: HomeViewModel) -> some View {
        VStack(spacing: 0) {
            // Library & Playlist tabs
            if vm.uiState.libraries.count > 1 || !vm.uiState.playlists.isEmpty {
                LibraryTabsView(
                    libraries: vm.uiState.libraries,
                    playlists: vm.uiState.playlists,
                    selectedLibraryId: vm.uiState.selectedLibraryId,
                    selectedPlaylistId: vm.uiState.selectedPlaylistId,
                    onLibrarySelected: { vm.selectLibrary($0) },
                    onPlaylistSelected: { vm.selectPlaylist($0) }
                )
            }

            // Recently Added row
            if vm.uiState.isAllVideosTab && !vm.uiState.recentlyAddedItems.isEmpty {
                RecentlyAddedRow(
                    items: vm.uiState.recentlyAddedItems,
                    onVideoClick: onVideoClick
                )
            }

            // Video grid
            VideoGridView(
                mediaItems: vm.uiState.mediaItems,
                favoriteIds: vm.uiState.favoriteIds,
                isLoadingMore: vm.uiState.isLoadingMore,
                hasMoreItems: vm.uiState.hasMoreItems,
                totalItemCount: vm.uiState.totalItemCount,
                onVideoClick: onVideoClick,
                onFavoriteClick: { vm.toggleFavorite($0) },
                onDownloadClick: { vm.downloadVideo($0) },
                isDownloaded: { vm.isDownloaded($0) },
                isDownloading: { vm.isDownloading($0) },
                onLoadMore: { vm.loadMoreItems() }
            )
        }
    }

    // MARK: - Error Snackbar

    @ViewBuilder
    private func errorSnackbar(vm: HomeViewModel) -> some View {
        HStack {
            Text(vm.uiState.error ?? "")
                .font(.subheadline)
                .foregroundStyle(Color.kidPlayerOnErrorContainer)

            Spacer()

            Button("OK") {
                vm.dismissError()
            }
            .foregroundStyle(Color.kidPlayerError)
        }
        .padding(KPDimensions.paddingL)
        .background(Color.kidPlayerErrorContainer)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.chipCornerRadius))
        .padding(KPDimensions.paddingL)
        .shadow(radius: 6)
    }
}

// MARK: - Library Tabs

struct LibraryTabsView: View {
    let libraries: [Library]
    let playlists: [Playlist]
    let selectedLibraryId: String?
    let selectedPlaylistId: String?
    let onLibrarySelected: (String?) -> Void
    let onPlaylistSelected: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KPDimensions.spacingS) {
                // "All Videos" tab
                tabButton(
                    title: "All Videos",
                    isSelected: selectedLibraryId == nil && selectedPlaylistId == nil
                ) {
                    onLibrarySelected(nil)
                }

                // Library tabs (only if multiple)
                if libraries.count > 1 {
                    ForEach(libraries) { library in
                        tabButton(
                            title: library.name,
                            isSelected: library.id == selectedLibraryId && selectedPlaylistId == nil
                        ) {
                            onLibrarySelected(library.id)
                        }
                    }
                }

                // Playlist tabs
                ForEach(playlists) { playlist in
                    tabButton(
                        title: playlist.name,
                        icon: "play.circle",
                        isSelected: playlist.id == selectedPlaylistId
                    ) {
                        onPlaylistSelected(playlist.id)
                    }
                }
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.vertical, KPDimensions.paddingS)
        }
        .background(Color.kidPlayerSurface)
    }

    @ViewBuilder
    private func tabButton(title: String, icon: String? = nil, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption)
                        .foregroundStyle(isSelected ? Color.kidPlayerPrimary : .secondary)
                }
                Text(title)
                    .font(.subheadline.weight(isSelected ? .bold : .regular))
            }
            .padding(.horizontal, 16)
            .frame(height: KPDimensions.touchTargetMin)
            .background(isSelected ? Color.kidPlayerPrimary.opacity(0.12) : .clear)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.chipCornerRadius))
        }
        .foregroundStyle(isSelected ? Color.kidPlayerPrimary : .primary)
        .accessibilityLabel(isSelected ? "\(title), selected" : title)
    }
}

// MARK: - Recently Added Row

struct RecentlyAddedRow: View {
    let items: [MediaItem]
    let onVideoClick: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: KPDimensions.spacingS) {
            Text("Recently Added")
                .font(.title3.weight(.bold))
                .padding(.horizontal, KPDimensions.paddingL)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KPDimensions.spacingM) {
                    ForEach(items) { item in
                        VideoCard(
                            mediaItem: item,
                            onTap: { onVideoClick(item.id) }
                        )
                        .frame(width: 160)
                    }
                }
                .padding(.horizontal, KPDimensions.paddingL)
            }
        }
        .padding(.vertical, KPDimensions.paddingS)
    }
}

// MARK: - Video Grid

struct VideoGridView: View {
    let mediaItems: [MediaItem]
    let favoriteIds: Set<String>
    let isLoadingMore: Bool
    let hasMoreItems: Bool
    let totalItemCount: Int
    let onVideoClick: (String) -> Void
    let onFavoriteClick: (String) -> Void
    var onDownloadClick: ((String) -> Void)? = nil
    var isDownloaded: ((String) -> Bool)? = nil
    var isDownloading: ((String) -> Bool)? = nil
    let onLoadMore: () -> Void

    var body: some View {
        GeometryReader { geo in
            let columns = KPDimensions.gridColumns(for: geo.size.width)
            let spacing = KPDimensions.gridSpacing(for: geo.size.width)
            let gridColumns = Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns)

            ScrollView {
                LazyVGrid(columns: gridColumns, spacing: spacing) {
                    ForEach(mediaItems) { item in
                        VideoCard(
                            mediaItem: item,
                            onTap: { onVideoClick(item.id) },
                            showFavorite: true,
                            isFavorite: favoriteIds.contains(item.id),
                            onFavoriteToggle: { onFavoriteClick(item.id) },
                            onDownload: onDownloadClick.map { callback in { callback(item.id) } },
                            isDownloaded: isDownloaded?(item.id) ?? false,
                            isDownloading: isDownloading?(item.id) ?? false
                        )
                        .onAppear {
                            // Infinite scroll: load more when near the end
                            if let index = mediaItems.firstIndex(where: { $0.id == item.id }),
                               index >= mediaItems.count - 10,
                               hasMoreItems, !isLoadingMore {
                                onLoadMore()
                            }
                        }
                    }

                    // Loading more indicator
                    if isLoadingMore {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(KPDimensions.paddingL)
                            .accessibilityLabel("Loading more videos")
                    }

                    // Footer
                    if !mediaItems.isEmpty && !isLoadingMore {
                        Text(hasMoreItems
                             ? "Showing \(mediaItems.count) of \(totalItemCount) videos"
                             : "All \(mediaItems.count) videos loaded"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, KPDimensions.paddingL)
                    }
                }
                .padding(spacing)
            }
        }
        .accessibilityLabel("\(mediaItems.count) videos available")
    }
}

// MARK: - Parent Setup Banner

struct ParentSetupBanner: View {
    let onSetupClick: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "play.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(Color.kidPlayerPrimary)

            Text("Want to Watch Videos?")
                .font(.title.weight(.bold))
                .foregroundStyle(Color.kidPlayerOnPrimaryContainer)

            Text("Ask a grown-up to connect to your video server")
                .font(.body)
                .foregroundStyle(Color.kidPlayerOnPrimaryContainer.opacity(0.8))
                .multilineTextAlignment(.center)

            Button(action: onSetupClick) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                    Text("Parent Setup")
                }
                .font(.title3.weight(.bold))
                .frame(height: KPDimensions.touchTargetMin)
                .padding(.horizontal, 24)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.kidPlayerPrimary)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
            .accessibilityLabel("Parent setup button, requires PIN")

            Text("Meanwhile, try the games!")
                .font(.caption)
                .foregroundStyle(Color.kidPlayerOnPrimaryContainer.opacity(0.6))
        }
        .padding(32)
        .background(Color.kidPlayerPrimaryContainer)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.dialogCornerRadius))
        .shadow(radius: 8)
        .padding(KPDimensions.paddingXL)
        .frame(maxWidth: 500)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
