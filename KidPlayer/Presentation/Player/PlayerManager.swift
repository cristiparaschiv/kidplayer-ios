import AVFoundation
import Combine
import os

/// Wraps AVPlayer with authentication, progress tracking, and lifecycle management.
@Observable
final class PlayerManager {
    private var player: AVPlayer?
    private var timeObserver: Any?
    private var statusObservation: NSKeyValueObservation?
    private var rateObservation: NSKeyValueObservation?
    private var cancellables = Set<AnyCancellable>()
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Player")

    // Observable state
    private(set) var isPlaying = false
    private(set) var isBuffering = false
    private(set) var currentPositionMs: Int64 = 0
    private(set) var durationMs: Int64 = 0
    private(set) var isReady = false
    private(set) var error: String?
    private(set) var didFinishPlaying = false

    var progress: Float {
        guard durationMs > 0 else { return 0 }
        return Float(currentPositionMs) / Float(durationMs)
    }

    var currentPlayer: AVPlayer? { player }

    // MARK: - Setup

    func loadVideo(url: String, authToken: String?, resumePositionMs: Int64 = 0) {
        cleanup()
        didFinishPlaying = false
        error = nil
        isReady = false

        guard let videoUrl = URL(string: url) else {
            error = "Invalid video URL"
            return
        }

        // Configure audio session
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            logger.error("Audio session error: \(error.localizedDescription)")
        }

        // Create asset with auth headers if needed
        let asset: AVURLAsset
        if let token = authToken {
            let headers = ["X-Emby-Token": token]
            asset = AVURLAsset(url: videoUrl, options: ["AVURLAssetHTTPHeaderFieldsKey": headers])
        } else {
            asset = AVURLAsset(url: videoUrl)
        }

        let item = AVPlayerItem(asset: asset)
        let avPlayer = AVPlayer(playerItem: item)
        self.player = avPlayer

        // Observe status
        statusObservation = item.observe(\.status) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.isReady = true
                    self.durationMs = Int64(CMTimeGetSeconds(item.duration) * 1000)
                    self.logger.info("Player ready. Duration: \(self.durationMs)ms")

                    // Seek to resume position with precise tolerances
                    if resumePositionMs > 0 {
                        let time = CMTime(seconds: Double(resumePositionMs) / 1000.0, preferredTimescale: 600)
                        await avPlayer.seek(to: time, toleranceBefore: .zero, toleranceAfter: CMTime(seconds: 1, preferredTimescale: 600))
                        self.currentPositionMs = resumePositionMs
                        self.logger.info("Seeked to resume position: \(resumePositionMs)ms")
                    }

                    avPlayer.play()
                    self.isPlaying = true
                case .failed:
                    self.error = item.error?.localizedDescription ?? "Playback failed"
                    self.logger.error("Player failed: \(self.error ?? "")")
                default:
                    break
                }
            }
        }

        // Observe rate for play/pause state
        rateObservation = avPlayer.observe(\.rate) { [weak self] player, _ in
            Task { @MainActor [weak self] in
                self?.isPlaying = player.rate > 0
            }
        }

        // Periodic time observer (every 0.5 seconds)
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = avPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            self.currentPositionMs = Int64(CMTimeGetSeconds(time) * 1000)

            // Check buffering
            if let item = avPlayer.currentItem {
                self.isBuffering = !item.isPlaybackLikelyToKeepUp && self.isPlaying
            }
        }

        // Observe end of playback
        NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: item)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.isPlaying = false
                    self?.didFinishPlaying = true
                    self?.logger.info("Video finished playing")
                }
            }
            .store(in: &cancellables)

        // Observe audio route changes (headphone disconnect → pause)
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .sink { [weak self] notification in
                guard let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                      reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
                Task { @MainActor [weak self] in
                    self?.pause()
                }
            }
            .store(in: &cancellables)

        // Observe audio interruptions
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .sink { [weak self] notification in
                guard let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt else { return }
                Task { @MainActor [weak self] in
                    if type == AVAudioSession.InterruptionType.began.rawValue {
                        self?.pause()
                    }
                }
            }
            .store(in: &cancellables)

        logger.info("Loading video: \(url)")
    }

    // MARK: - Controls

    func play() {
        player?.play()
        isPlaying = true
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func togglePlayPause() {
        if isPlaying { pause() } else { play() }
    }

    func seekBackward(seconds: Double = 10) {
        guard let player else { return }
        let current = CMTimeGetSeconds(player.currentTime())
        let target = max(0, current - seconds)
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600))
    }

    func seekForward(seconds: Double = 10) {
        guard let player, let duration = player.currentItem?.duration else { return }
        let current = CMTimeGetSeconds(player.currentTime())
        let maxTime = CMTimeGetSeconds(duration)
        let target = min(maxTime, current + seconds)
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600))
    }

    func seek(to fraction: Float) {
        guard let player, let duration = player.currentItem?.duration else { return }
        let totalSeconds = CMTimeGetSeconds(duration)
        let targetSeconds = totalSeconds * Double(fraction)
        player.seek(to: CMTime(seconds: targetSeconds, preferredTimescale: 600))
    }

    /// Current position in Jellyfin ticks (10,000 ticks = 1ms)
    var currentPositionTicks: Int64 {
        currentPositionMs * 10_000
    }

    // MARK: - Cleanup

    func cleanup() {
        if let timeObserver, let player {
            player.removeTimeObserver(timeObserver)
        }
        timeObserver = nil
        statusObservation?.invalidate()
        statusObservation = nil
        rateObservation?.invalidate()
        rateObservation = nil
        cancellables.removeAll()

        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil

        isPlaying = false
        isBuffering = false
        isReady = false
        currentPositionMs = 0
        durationMs = 0
    }

    deinit {
        cleanup()
    }
}
