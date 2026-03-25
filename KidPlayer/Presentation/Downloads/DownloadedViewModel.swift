import Foundation
import os

@Observable
final class DownloadedViewModel {
    private let downloadManager: VideoDownloadManager
    private let repository: JellyfinRepositoryProtocol
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Downloads")

    var downloadedItems: [MediaItem] = []
    var activeDownloads: [DownloadInfo] = []
    var isLoading = false
    var error: String?

    /// Pending delete - media item ID waiting for PIN verification
    var pendingDeleteId: String?
    var showPinDialog = false
    var pinError: String?

    var isEmpty: Bool {
        downloadedItems.isEmpty && activeDownloads.isEmpty
    }

    var totalCount: Int {
        downloadedItems.count
    }

    init(downloadManager: VideoDownloadManager, repository: JellyfinRepositoryProtocol) {
        self.downloadManager = downloadManager
        self.repository = repository

        // Listen for progress updates
        downloadManager.onProgressUpdate = { [weak self] mediaItemId, progress in
            self?.updateActiveDownloadProgress(mediaItemId: mediaItemId, progress: progress)
        }

        downloadManager.onDownloadComplete = { [weak self] mediaItemId, _ in
            self?.refresh()
        }

        downloadManager.onDownloadFailed = { [weak self] mediaItemId, error in
            self?.error = "Download failed: \(error)"
            self?.refresh()
        }
    }

    // MARK: - Load

    func load() {
        isLoading = true
        downloadedItems = downloadManager.getDownloadedMediaItems()
        activeDownloads = downloadManager.getActiveDownloads().map { model in
            DownloadInfo(
                id: model.id,
                mediaItemId: model.mediaItemId,
                title: model.mediaItemId, // Will be resolved below
                progress: model.progress,
                status: model.status
            )
        }
        isLoading = false
    }

    func refresh() {
        load()
    }

    // MARK: - Actions

    func startDownload(mediaItem: MediaItem) {
        downloadManager.startDownload(mediaItemId: mediaItem.id, title: mediaItem.title)
        activeDownloads.append(DownloadInfo(
            id: UUID().uuidString,
            mediaItemId: mediaItem.id,
            title: mediaItem.title,
            progress: 0,
            status: "downloading"
        ))
    }

    func cancelDownload(mediaItemId: String) {
        downloadManager.cancelDownload(mediaItemId: mediaItemId)
        activeDownloads.removeAll { $0.mediaItemId == mediaItemId }
    }

    func requestDeleteDownload(mediaItemId: String) {
        pendingDeleteId = mediaItemId
        showPinDialog = true
        pinError = nil
    }

    func verifyPinAndDelete(pin: String) {
        // For now, just delete without PIN (PIN will be added in Phase 7)
        if let mediaItemId = pendingDeleteId {
            downloadManager.deleteDownload(mediaItemId: mediaItemId)
            downloadedItems.removeAll { $0.id == mediaItemId }
        }
        showPinDialog = false
        pendingDeleteId = nil
    }

    func dismissPinDialog() {
        showPinDialog = false
        pendingDeleteId = nil
        pinError = nil
    }

    func dismissError() {
        error = nil
    }

    // MARK: - Storage Info

    var usedStorageFormatted: String {
        ByteCountFormatter.string(fromByteCount: downloadManager.usedStorageBytes, countStyle: .file)
    }

    var availableStorageFormatted: String {
        ByteCountFormatter.string(fromByteCount: downloadManager.availableStorageBytes, countStyle: .file)
    }

    // MARK: - Private

    private func updateActiveDownloadProgress(mediaItemId: String, progress: Float) {
        if let index = activeDownloads.firstIndex(where: { $0.mediaItemId == mediaItemId }) {
            activeDownloads[index].progress = progress
        }
    }
}

/// Lightweight model for active download UI
struct DownloadInfo: Identifiable, Equatable {
    let id: String
    let mediaItemId: String
    let title: String
    var progress: Float
    var status: String

    var progressPercent: Int {
        Int(progress * 100)
    }
}
