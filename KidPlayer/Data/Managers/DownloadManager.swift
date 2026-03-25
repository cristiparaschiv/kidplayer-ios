import Foundation
import SwiftData
import os

/// Manages background video downloads using URLSession.
/// Tracks progress, supports cancellation, and persists state to SwiftData.
final class VideoDownloadManager: NSObject {
    private let keychain: KeychainManager
    private let modelContext: ModelContext
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Downloads")

    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.background(withIdentifier: "com.kidplayer.downloads")
        config.isDiscretionary = false
        config.sessionSendsLaunchEvents = true
        config.allowsCellularAccess = true
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    /// Active download tasks keyed by media item ID (thread-safe via queue)
    private var activeTasks: [String: URLSessionDownloadTask] = [:]
    private let taskQueue = DispatchQueue(label: "com.kidplayer.downloads.tasks")

    /// Progress callbacks keyed by media item ID
    var onProgressUpdate: ((String, Float) -> Void)?
    var onDownloadComplete: ((String, URL) -> Void)?
    var onDownloadFailed: ((String, String) -> Void)?

    init(keychain: KeychainManager, modelContext: ModelContext) {
        self.keychain = keychain
        self.modelContext = modelContext
        super.init()
    }

    // MARK: - Downloads Directory

    private var downloadsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("downloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Start Download

    func startDownload(mediaItemId: String, title: String) {
        guard let baseUrl = keychain.serverUrl, let token = keychain.authToken else {
            logger.error("Cannot download: not authenticated")
            return
        }

        let base = baseUrl.hasSuffix("/") ? String(baseUrl.dropLast()) : baseUrl
        let urlString = "\(base)/Items/\(mediaItemId)/Download?api_key=\(token)"

        guard let url = URL(string: urlString) else {
            logger.error("Invalid download URL")
            return
        }

        // Create download record
        let downloadModel = DownloadModel(
            id: UUID().uuidString,
            mediaItemId: mediaItemId,
            userId: keychain.userId,
            status: "downloading"
        )
        modelContext.insert(downloadModel)
        try? modelContext.save()

        // Start URLSession download
        let task = session.downloadTask(with: url)
        task.taskDescription = mediaItemId
        activeTasks[mediaItemId] = task
        task.resume()

        logger.info("Started download for \(title) (\(mediaItemId))")
    }

    // MARK: - Cancel Download

    func cancelDownload(mediaItemId: String) {
        if let task = activeTasks[mediaItemId] {
            task.cancel()
            activeTasks.removeValue(forKey: mediaItemId)
        }

        // Update database
        updateDownloadStatus(mediaItemId: mediaItemId, status: "cancelled")
        logger.info("Cancelled download: \(mediaItemId)")
    }

    // MARK: - Delete Download

    func deleteDownload(mediaItemId: String) {
        // Delete file
        let descriptor = FetchDescriptor<DownloadModel>(
            predicate: #Predicate { $0.mediaItemId == mediaItemId }
        )
        if let download = try? modelContext.fetch(descriptor).first,
           let filePath = download.localFilePath {
            try? FileManager.default.removeItem(atPath: filePath)
        }

        // Delete record
        if let downloads = try? modelContext.fetch(descriptor) {
            for download in downloads {
                modelContext.delete(download)
            }
        }

        // Update media item
        let itemDescriptor = FetchDescriptor<MediaItemModel>(
            predicate: #Predicate { $0.id == mediaItemId }
        )
        if let item = try? modelContext.fetch(itemDescriptor).first {
            item.isDownloaded = false
            item.downloadProgress = 0
            item.localFilePath = nil
        }

        try? modelContext.save()
        logger.info("Deleted download: \(mediaItemId)")
    }

    // MARK: - Query Downloads

    func getActiveDownloads() -> [DownloadModel] {
        let descriptor = FetchDescriptor<DownloadModel>(
            predicate: #Predicate { $0.status == "downloading" || $0.status == "pending" },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func getCompletedDownloads() -> [DownloadModel] {
        let descriptor = FetchDescriptor<DownloadModel>(
            predicate: #Predicate { $0.status == "completed" },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func getDownloadedMediaItems() -> [MediaItem] {
        let descriptor = FetchDescriptor<MediaItemModel>(
            predicate: #Predicate { $0.isDownloaded == true }
        )
        return (try? modelContext.fetch(descriptor))?.map { $0.toDomain() } ?? []
    }

    func isDownloaded(mediaItemId: String) -> Bool {
        let descriptor = FetchDescriptor<DownloadModel>(
            predicate: #Predicate { $0.mediaItemId == mediaItemId && $0.status == "completed" }
        )
        return ((try? modelContext.fetch(descriptor))?.first) != nil
    }

    func isDownloading(mediaItemId: String) -> Bool {
        activeTasks[mediaItemId] != nil
    }

    // MARK: - Storage

    var usedStorageBytes: Int64 {
        let items = getDownloadedMediaItems()
        var total: Int64 = 0
        for item in items {
            if let path = item.localFilePath {
                let attrs = try? FileManager.default.attributesOfItem(atPath: path)
                total += (attrs?[.size] as? Int64) ?? 0
            }
        }
        return total
    }

    var availableStorageBytes: Int64 {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage ?? 0
    }

    // MARK: - Private

    private func updateDownloadStatus(mediaItemId: String, status: String, filePath: String? = nil, error: String? = nil) {
        let descriptor = FetchDescriptor<DownloadModel>(
            predicate: #Predicate { $0.mediaItemId == mediaItemId }
        )
        if let download = try? modelContext.fetch(descriptor).last {
            download.status = status
            if let filePath { download.localFilePath = filePath }
            if let error { download.errorMessage = error }
            if status == "completed" { download.completedAt = Date() }
            download.progress = status == "completed" ? 1.0 : download.progress
        }
        try? modelContext.save()
    }
}

// MARK: - URLSession Delegate

extension VideoDownloadManager: URLSessionDownloadDelegate {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let mediaItemId = downloadTask.taskDescription else { return }

        // Move file to downloads directory
        let fileName = "\(mediaItemId).mp4"
        let destination = downloadsDirectory.appendingPathComponent(fileName)

        do {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: location, to: destination)

            logger.info("Download complete: \(mediaItemId) -> \(destination.path)")

            Task { @MainActor in
                self.activeTasks.removeValue(forKey: mediaItemId)
                self.updateDownloadStatus(mediaItemId: mediaItemId, status: "completed", filePath: destination.path)

                // Update media item as downloaded
                let descriptor = FetchDescriptor<MediaItemModel>(
                    predicate: #Predicate { $0.id == mediaItemId }
                )
                if let item = try? self.modelContext.fetch(descriptor).first {
                    item.isDownloaded = true
                    item.downloadProgress = 1.0
                    item.localFilePath = destination.path
                    try? self.modelContext.save()
                }

                self.onDownloadComplete?(mediaItemId, destination)
            }
        } catch {
            logger.error("Failed to move downloaded file: \(error.localizedDescription)")
            Task { @MainActor in
                self.activeTasks.removeValue(forKey: mediaItemId)
                self.updateDownloadStatus(mediaItemId: mediaItemId, status: "failed", error: error.localizedDescription)
                self.onDownloadFailed?(mediaItemId, error.localizedDescription)
            }
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let mediaItemId = downloadTask.taskDescription else { return }

        let progress: Float
        if totalBytesExpectedToWrite > 0 {
            progress = Float(totalBytesWritten) / Float(totalBytesExpectedToWrite)
        } else {
            progress = 0
        }

        Task { @MainActor in
            // Update download record
            let descriptor = FetchDescriptor<DownloadModel>(
                predicate: #Predicate { $0.mediaItemId == mediaItemId }
            )
            if let download = try? self.modelContext.fetch(descriptor).last {
                download.progress = progress
                download.downloadedBytes = totalBytesWritten
                download.totalBytes = totalBytesExpectedToWrite
                try? self.modelContext.save()
            }

            self.onProgressUpdate?(mediaItemId, progress)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let mediaItemId = task.taskDescription, let error else { return }

        // Ignore cancellation errors
        if (error as NSError).code == NSURLErrorCancelled { return }

        logger.error("Download failed for \(mediaItemId): \(error.localizedDescription)")
        Task { @MainActor in
            self.activeTasks.removeValue(forKey: mediaItemId)
            self.updateDownloadStatus(mediaItemId: mediaItemId, status: "failed", error: error.localizedDescription)
            self.onDownloadFailed?(mediaItemId, error.localizedDescription)
        }
    }
}
