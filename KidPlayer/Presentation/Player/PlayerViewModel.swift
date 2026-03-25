import Foundation
import os

@Observable
final class PlayerViewModel {
    private let repository: JellyfinRepositoryProtocol
    private let screenTimeManager: ScreenTimeManager
    private let networkMonitor: NetworkMonitor
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "PlayerVM")

    let playerManager = PlayerManager()
    private(set) var uiState = PlayerUiState()

    private var progressReportTask: Task<Void, Never>?
    private var screenTimeCheckTask: Task<Void, Never>?
    private var autoplayTask: Task<Void, Never>?

    /// Callback to load a new video (set by PlayerScreen to dismiss and reopen)
    var onPlayNextVideo: ((String) -> Void)?

    init(
        repository: JellyfinRepositoryProtocol,
        screenTimeManager: ScreenTimeManager,
        networkMonitor: NetworkMonitor
    ) {
        self.repository = repository
        self.screenTimeManager = screenTimeManager
        self.networkMonitor = networkMonitor
    }

    // MARK: - Load Video

    func loadVideo(mediaItemId: String) {
        Task { @MainActor in
            uiState.isLoading = true
            uiState.error = nil
            hasStopped = false

            switch await repository.getMediaItem(id: mediaItemId) {
            case .success(let item):
                uiState.mediaItem = item
                uiState.resumePositionMs = Int64(item.resumePositionSeconds * 1000)

                // Check for local file first (offline playback)
                let playUrl: String?
                if let localPath = item.localFilePath,
                   FileManager.default.fileExists(atPath: localPath) {
                    playUrl = URL(fileURLWithPath: localPath).absoluteString
                    uiState.isOfflinePlayback = true
                } else {
                    playUrl = await repository.getStreamingUrl(itemId: mediaItemId)
                }

                if let url = playUrl {
                    uiState.streamingUrl = url
                    playerManager.loadVideo(url: url, authToken: nil, resumePositionMs: uiState.resumePositionMs)

                    await repository.reportPlaybackStarted(itemId: mediaItemId, positionTicks: item.playbackPositionTicks)
                    startProgressReporting()
                    startScreenTimeChecking()

                    // Load recommendations and find next video
                    await loadRecommendations(for: item)
                } else {
                    uiState.error = "Could not get video URL"
                }

            case .error(let message):
                uiState.error = message ?? "Failed to load video"
            case .loading:
                break
            }

            uiState.isLoading = false
        }
    }

    // MARK: - Recommendations & Next Video

    private func loadRecommendations(for currentItem: MediaItem) async {
        // Get items from the same library
        let libraryId = currentItem.libraryId
        switch await repository.getMediaItems(libraryId: libraryId, limit: 20, startIndex: 0) {
        case .success(let result):
            // Filter out current video, shuffle, take up to 10
            let filtered = result.items.filter { $0.id != currentItem.id }
            uiState.recommendedVideos = Array(filtered.shuffled().prefix(10))

            // Determine next video for autoplay
            if currentItem.type == .episode, let series = currentItem.seriesName {
                // For episodes: find next episode in same series
                let currentSeason = currentItem.seasonNumber ?? 0
                let currentEp = currentItem.episodeNumber ?? 0
                let nextEp = result.items.first(where: { item in
                    guard item.seriesName == series else { return false }
                    let s = item.seasonNumber ?? 0
                    let e = item.episodeNumber ?? 0
                    // Next episode in same season, or first episode of next season
                    return (s == currentSeason && e == currentEp + 1) || (s == currentSeason + 1 && e == 1)
                })
                uiState.nextMediaItem = nextEp ?? filtered.first
            } else {
                // For movies: pick a random one from recommendations
                uiState.nextMediaItem = filtered.first
            }
        case .error:
            break
        case .loading:
            break
        }
    }

    // MARK: - Playback Controls

    func togglePlayPause() {
        playerManager.togglePlayPause()
        syncState()
    }

    func seekBackward() {
        playerManager.seekBackward()
        syncState()
    }

    func seekForward() {
        playerManager.seekForward()
        syncState()
    }

    func seek(to fraction: Float) {
        playerManager.seek(to: fraction)
        syncState()
    }

    /// Play a specific video from recommendations
    func playVideo(_ mediaItemId: String) {
        stopPlayback()
        hasStopped = false
        onPlayNextVideo?(mediaItemId)
    }

    // MARK: - Sync State from PlayerManager

    func syncState() {
        uiState.isPlaying = playerManager.isPlaying
        uiState.isBuffering = playerManager.isBuffering
        uiState.currentPositionMs = playerManager.currentPositionMs
        uiState.durationMs = playerManager.durationMs
        uiState.playerReady = playerManager.isReady

        if let error = playerManager.error {
            uiState.error = error
        }

        // Check if video finished
        if playerManager.didFinishPlaying && !uiState.isAutoplayActive {
            onPlaybackEnded()
        }

        // Screen time
        if screenTimeManager.config.isEnabled {
            uiState.screenTimeRemaining = screenTimeManager.remainingMinutes
            if screenTimeManager.isLimitReached {
                uiState.isTimeLimitReached = true
                playerManager.pause()
            }
        } else {
            uiState.screenTimeRemaining = nil
        }
    }

    // MARK: - Autoplay

    private func onPlaybackEnded() {
        guard let nextVideo = uiState.nextMediaItem else { return }
        autoplayTask?.cancel()
        uiState.autoplayCountdown = 5

        autoplayTask = Task { @MainActor in
            for i in stride(from: 5, through: 1, by: -1) {
                if Task.isCancelled { return }
                uiState.autoplayCountdown = i
                try? await Task.sleep(for: .seconds(1))
            }
            if !Task.isCancelled {
                uiState.autoplayCountdown = 0
                playVideo(nextVideo.id)
            }
        }
    }

    func cancelAutoplay() {
        autoplayTask?.cancel()
        uiState.autoplayCountdown = 0
    }

    func playNow() {
        autoplayTask?.cancel()
        uiState.autoplayCountdown = 0
        if let nextVideo = uiState.nextMediaItem {
            playVideo(nextVideo.id)
        }
    }

    // MARK: - Progress Reporting

    private func startProgressReporting() {
        progressReportTask?.cancel()
        progressReportTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                guard !Task.isCancelled, let itemId = uiState.mediaItem?.id else { continue }
                await repository.reportPlaybackProgress(
                    itemId: itemId,
                    positionTicks: playerManager.currentPositionTicks,
                    isPaused: !playerManager.isPlaying
                )
            }
        }
    }

    private func startScreenTimeChecking() {
        screenTimeCheckTask?.cancel()
        screenTimeCheckTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                guard !Task.isCancelled else { return }
                syncState()
            }
        }
    }

    // MARK: - Cleanup

    private var hasStopped = false

    func stopPlayback() {
        guard !hasStopped else { return }
        hasStopped = true

        progressReportTask?.cancel()
        screenTimeCheckTask?.cancel()
        autoplayTask?.cancel()

        let itemId = uiState.mediaItem?.id
        let finalTicks = playerManager.currentPositionTicks
        logger.info("Stopping playback. Position: \(finalTicks) ticks")

        if let itemId, finalTicks > 0 {
            Task {
                await repository.reportPlaybackProgress(itemId: itemId, positionTicks: finalTicks, isPaused: true)
                await repository.reportPlaybackStopped(itemId: itemId, positionTicks: finalTicks)
            }
        }

        playerManager.cleanup()
    }

    deinit {
        progressReportTask?.cancel()
        screenTimeCheckTask?.cancel()
        autoplayTask?.cancel()
    }
}
