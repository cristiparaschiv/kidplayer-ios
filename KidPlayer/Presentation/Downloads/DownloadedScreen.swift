import SwiftUI

/// Screen showing downloaded and actively downloading videos.
struct DownloadedScreen: View {
    @Environment(DependencyContainer.self) private var deps
    let onVideoClick: (String) -> Void

    @State private var viewModel: DownloadedViewModel?

    var body: some View {
        let vm = viewModel ?? DownloadedViewModel(
            downloadManager: deps.downloadManager,
            repository: deps.jellyfinRepository
        )

        NavigationStack {
            ZStack {
                Color.kidPlayerBackground.ignoresSafeArea()

                if vm.isLoading {
                    ProgressView()
                        .controlSize(.large)
                } else if vm.isEmpty {
                    emptyState
                } else {
                    downloadedContent(vm: vm)
                }
            }
            .navigationTitle("Downloads")
            .navigationBarTitleDisplayMode(.large)
            .toolbarTitleMenu {}
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vm.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: KPDimensions.iconLarge))
                    }
                    .accessibilityLabel("Refresh downloads")
                }
            }
            .toolbarBackground(Color.kidPlayerPrimaryContainer, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .onAppear {
            if viewModel == nil {
                let newVM = DownloadedViewModel(
                    downloadManager: deps.downloadManager,
                    repository: deps.jellyfinRepository
                )
                viewModel = newVM
                newVM.load()
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: KPDimensions.spacingL) {
            Image(systemName: "arrow.down.circle")
                .font(.system(size: 80))
                .foregroundStyle(.secondary.opacity(0.5))

            Text("No Downloads Yet")
                .font(.title.weight(.bold))

            Text("Download videos to watch them offline")
                .font(.body)
                .foregroundStyle(.secondary)

            Text("Storage: \(viewModel?.availableStorageFormatted ?? "N/A") available")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Content

    @ViewBuilder
    private func downloadedContent(vm: DownloadedViewModel) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KPDimensions.spacingL) {
                // Active downloads section
                if !vm.activeDownloads.isEmpty {
                    Text("Downloading")
                        .font(.title3.weight(.bold))
                        .padding(.horizontal, KPDimensions.paddingL)

                    ForEach(vm.activeDownloads) { download in
                        ActiveDownloadRow(
                            download: download,
                            onCancel: { vm.cancelDownload(mediaItemId: download.mediaItemId) }
                        )
                        .padding(.horizontal, KPDimensions.paddingL)
                    }

                    Divider()
                        .padding(.vertical, KPDimensions.spacingS)
                }

                // Downloaded videos
                if !vm.downloadedItems.isEmpty {
                    HStack {
                        Text("Downloaded")
                            .font(.title3.weight(.bold))

                        Spacer()

                        Text(vm.usedStorageFormatted)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, KPDimensions.paddingL)

                    let columns = [
                        GridItem(.flexible(), spacing: KPDimensions.gridSpacingTablet),
                        GridItem(.flexible(), spacing: KPDimensions.gridSpacingTablet),
                        GridItem(.flexible(), spacing: KPDimensions.gridSpacingTablet)
                    ]

                    LazyVGrid(columns: columns, spacing: KPDimensions.gridSpacingTablet) {
                        ForEach(vm.downloadedItems) { item in
                            DownloadedVideoCard(
                                mediaItem: item,
                                onPlay: { onVideoClick(item.id) },
                                onDelete: { vm.requestDeleteDownload(mediaItemId: item.id) }
                            )
                        }
                    }
                    .padding(.horizontal, KPDimensions.paddingL)
                }
            }
            .padding(.vertical, KPDimensions.paddingL)
        }
    }
}

// MARK: - Active Download Row

struct ActiveDownloadRow: View {
    let download: DownloadInfo
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: KPDimensions.spacingM) {
            // Thumbnail placeholder
            RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall)
                .fill(Color.kidPlayerPrimary.opacity(0.15))
                .frame(width: 80, height: 45)
                .overlay(
                    Image(systemName: "arrow.down.circle")
                        .foregroundStyle(Color.kidPlayerPrimary)
                )

            // Title + progress
            VStack(alignment: .leading, spacing: 4) {
                Text(download.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)

                ProgressView(value: download.progress)
                    .tint(Color.kidPlayerPrimary)

                Text("\(download.progressPercent)%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Cancel button
            Button(action: onCancel) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(Color.kidPlayerError)
            }
            .frame(width: KPDimensions.touchTargetMin, height: KPDimensions.touchTargetMin)
            .accessibilityLabel("Cancel download")
        }
        .padding(KPDimensions.paddingM)
        .background(Color.kidPlayerSurface)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall))
    }
}

// MARK: - Downloaded Video Card

struct DownloadedVideoCard: View {
    let mediaItem: MediaItem
    let onPlay: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VideoCard(
                mediaItem: mediaItem,
                onTap: onPlay
            )

            // Delete button
            Button(action: onDelete) {
                Image(systemName: "trash.fill")
                    .font(.system(size: KPDimensions.iconMedium))
                    .foregroundStyle(.white)
                    .frame(width: KPDimensions.touchTargetMin, height: KPDimensions.touchTargetMin)
                    .background(Color.kidPlayerError.opacity(0.8))
                    .clipShape(Circle())
            }
            .padding(8)
            .accessibilityLabel("Delete download")

            // Downloaded badge (bottom-right)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.kidPlayerTertiary)
                        .background(Circle().fill(.white).padding(-2))
                        .padding(8)
                }
            }
        }
    }
}
