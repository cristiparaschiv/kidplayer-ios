import SwiftUI
import AVKit

/// Full-screen immersive video player with custom kid-friendly controls.
struct PlayerScreen: View {
    @Environment(DependencyContainer.self) private var deps
    let mediaItemId: String
    let onDismiss: () -> Void

    @State private var viewModel: PlayerViewModel?
    @State private var showControls = true
    @State private var hideControlsTask: Task<Void, Never>?
    @State private var currentMediaItemId: String = ""

    var body: some View {
        let vm = viewModel ?? PlayerViewModel(
            repository: deps.jellyfinRepository,
            screenTimeManager: deps.screenTimeManager,
            networkMonitor: deps.networkMonitor
        )

        ZStack {
            Color.black.ignoresSafeArea()

            if vm.uiState.isLoading {
                // Loading state
                VStack(spacing: 16) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                    Text("Loading...")
                        .foregroundStyle(.white)
                }
            } else if let error = vm.uiState.error {
                // Error state
                PlayerErrorView(
                    message: error,
                    onRetry: { vm.loadVideo(mediaItemId: mediaItemId) },
                    onBack: onDismiss
                )
            } else {
                // Video player
                if let player = vm.playerManager.currentPlayer {
                    VideoPlayerView(player: player)
                        .ignoresSafeArea()
                }

                // Buffering indicator
                if vm.uiState.isBuffering {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                }

                // Custom controls overlay
                PlayerControlsOverlay(
                    isVisible: $showControls,
                    isPlaying: vm.uiState.isPlaying,
                    currentPosition: vm.uiState.formattedPosition,
                    duration: vm.uiState.formattedDuration,
                    progress: vm.uiState.progress,
                    screenTimeRemaining: vm.uiState.screenTimeRemaining,
                    onPlayPause: {
                        vm.togglePlayPause()
                        vm.syncState()
                        resetAutoHide()
                    },
                    onSeekBack: {
                        vm.seekBackward()
                        vm.syncState()
                        resetAutoHide()
                    },
                    onSeekForward: {
                        vm.seekForward()
                        vm.syncState()
                        resetAutoHide()
                    },
                    onSeek: { fraction in
                        vm.seek(to: fraction)
                        vm.syncState()
                        resetAutoHide()
                    },
                    onBack: {
                        vm.stopPlayback()
                        onDismiss()
                    },
                    onTap: {
                        showControls.toggle()
                        if showControls { resetAutoHide() }
                    },
                    recommendations: vm.uiState.recommendedVideos,
                    onRecommendationTap: { videoId in
                        vm.playVideo(videoId)
                    }
                )

                // Autoplay overlay
                if vm.uiState.isAutoplayActive {
                    AutoplayOverlayView(
                        nextVideo: vm.uiState.nextMediaItem,
                        secondsRemaining: vm.uiState.autoplayCountdown,
                        onCancel: { vm.cancelAutoplay() },
                        onPlayNow: { vm.playNow() }
                    )
                }

                // Time limit reached overlay
                if vm.uiState.isTimeLimitReached {
                    TimeLimitOverlay(onDismiss: onDismiss)
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            currentMediaItemId = mediaItemId
            if viewModel == nil {
                let newVM = PlayerViewModel(
                    repository: deps.jellyfinRepository,
                    screenTimeManager: deps.screenTimeManager,
                    networkMonitor: deps.networkMonitor
                )
                // Set up next video handler
                newVM.onPlayNextVideo = { [self] nextId in
                    currentMediaItemId = nextId
                    newVM.loadVideo(mediaItemId: nextId)
                }
                viewModel = newVM
                newVM.loadVideo(mediaItemId: mediaItemId)
            }
            resetAutoHide()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            viewModel?.stopPlayback()
        }
        // Sync state periodically
        .onReceive(Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()) { _ in
            viewModel?.syncState()
        }
        // iPad keyboard shortcuts
        .onKeyPress(.space) {
            viewModel?.togglePlayPause()
            viewModel?.syncState()
            return .handled
        }
        .onKeyPress(.leftArrow) {
            viewModel?.seekBackward()
            viewModel?.syncState()
            showControls = true
            resetAutoHide()
            return .handled
        }
        .onKeyPress(.rightArrow) {
            viewModel?.seekForward()
            viewModel?.syncState()
            showControls = true
            resetAutoHide()
            return .handled
        }
        .onKeyPress(.escape) {
            viewModel?.stopPlayback()
            onDismiss()
            return .handled
        }
    }

    private func resetAutoHide() {
        hideControlsTask?.cancel()
        hideControlsTask = Task {
            try? await Task.sleep(for: .seconds(7))
            if !Task.isCancelled && (viewModel?.uiState.isPlaying == true) {
                withAnimation(.easeOut(duration: 0.3)) {
                    showControls = false
                }
            }
        }
    }
}

// MARK: - AVPlayer SwiftUI Wrapper

struct VideoPlayerView: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = false // We use custom controls
        controller.videoGravity = .resizeAspect
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        controller.player = player
    }
}

// MARK: - Custom Controls Overlay

struct PlayerControlsOverlay: View {
    @Binding var isVisible: Bool
    let isPlaying: Bool
    let currentPosition: String
    let duration: String
    let progress: Float
    let screenTimeRemaining: Int?
    let onPlayPause: () -> Void
    let onSeekBack: () -> Void
    let onSeekForward: () -> Void
    let onSeek: (Float) -> Void
    let onBack: () -> Void
    let onTap: () -> Void
    var recommendations: [MediaItem] = []
    var onRecommendationTap: ((String) -> Void)? = nil

    @State private var sliderValue: Float = 0
    @State private var isDragging = false

    var body: some View {
        ZStack {
            // Tap area to toggle controls
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { onTap() }

            if isVisible {
                // Semi-transparent background
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { onTap() }

                // Back button (top-left)
                VStack {
                    HStack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 64, height: 64)
                                .background(.black.opacity(0.6))
                                .clipShape(Circle())
                        }
                        .accessibilityLabel("Back")

                        Spacer()

                        // Screen time indicator (top-right)
                        if let remaining = screenTimeRemaining {
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                Text("\(remaining) min")
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.black.opacity(0.6))
                            .clipShape(Capsule())
                        }
                    }
                    .padding(24)

                    Spacer()
                }

                // Center controls
                HStack(spacing: 48) {
                    // Seek back
                    Button(action: onSeekBack) {
                        Image(systemName: "gobackward.10")
                            .font(.system(size: 36))
                            .foregroundStyle(.white)
                            .frame(width: 80, height: 80)
                            .background(.white.opacity(0.2))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Rewind 10 seconds")

                    // Play / Pause
                    Button(action: onPlayPause) {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.white)
                            .frame(width: 120, height: 120)
                            .background(Color.kidPlayerPrimary)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel(isPlaying ? "Pause" : "Play")

                    // Seek forward
                    Button(action: onSeekForward) {
                        Image(systemName: "goforward.10")
                            .font(.system(size: 36))
                            .foregroundStyle(.white)
                            .frame(width: 80, height: 80)
                            .background(.white.opacity(0.2))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Forward 10 seconds")
                }

                // Bottom: recommendations + progress bar + time
                VStack(spacing: 0) {
                    Spacer()

                    // Recommendations row
                    if !recommendations.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(recommendations) { item in
                                    Button {
                                        onRecommendationTap?(item.id)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 4) {
                                            AsyncImage(url: URL(string: item.thumbnailUrl ?? "")) { phase in
                                                switch phase {
                                                case .success(let image):
                                                    image.resizable().aspectRatio(contentMode: .fill)
                                                case .failure, .empty:
                                                    Rectangle().fill(.white.opacity(0.15))
                                                @unknown default:
                                                    Rectangle().fill(.white.opacity(0.15))
                                                }
                                            }
                                            .frame(width: 140, height: 80)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))

                                            Text(item.displayTitle)
                                                .font(.caption2)
                                                .foregroundStyle(.white)
                                                .lineLimit(1)
                                                .frame(width: 140, alignment: .leading)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 24)
                            .padding(.vertical, 8)
                        }
                        .background(.black.opacity(0.5))

                        Divider().background(.white.opacity(0.2))
                    }

                    VStack(spacing: 8) {
                        Slider(
                            value: Binding(
                                get: { isDragging ? sliderValue : progress },
                                set: { newValue in
                                    sliderValue = newValue
                                    isDragging = true
                                }
                            ),
                            in: 0...1,
                            onEditingChanged: { editing in
                                if !editing {
                                    onSeek(sliderValue)
                                    isDragging = false
                                }
                            }
                        )
                        .tint(Color.kidPlayerPrimary)
                        .frame(height: 48) // Large touch target

                        HStack {
                            Text(currentPosition)
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white)

                            Spacer()

                            Text(duration)
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                    .background(
                        LinearGradient(
                            colors: [.clear, .black.opacity(0.7)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea()
                    )
                }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isVisible)
    }
}

// MARK: - Autoplay Overlay

struct AutoplayOverlayView: View {
    let nextVideo: MediaItem?
    let secondsRemaining: Int
    let onCancel: () -> Void
    let onPlayNow: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text("Up Next")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)

                if let video = nextVideo {
                    Text(video.displayTitle)
                        .font(.title3)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                }

                // Countdown circle
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.3), lineWidth: 8)
                        .frame(width: 100, height: 100)

                    Circle()
                        .trim(from: 0, to: CGFloat(secondsRemaining) / 5.0)
                        .stroke(Color.kidPlayerPrimary, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 100, height: 100)
                        .rotationEffect(.degrees(-90))

                    Text("\(secondsRemaining)")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(.white)
                }

                Text("Playing in \(secondsRemaining) second\(secondsRemaining != 1 ? "s" : "")")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))

                HStack(spacing: 16) {
                    Button("Cancel", action: onCancel)
                        .buttonStyle(.bordered)
                        .tint(.white)

                    Button("Play Now", action: onPlayNow)
                        .buttonStyle(.borderedProminent)
                        .tint(Color.kidPlayerPrimary)
                }
            }
            .padding(24)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .frame(maxWidth: 400)
        }
    }
}

// MARK: - Player Error View

struct PlayerErrorView: View {
    let message: String
    let onRetry: () -> Void
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.white)
                .padding()
                .background(Color.kidPlayerError)
                .clipShape(Circle())

            Text("Oops!")
                .font(.title.weight(.bold))
                .foregroundStyle(.white)

            Text(message)
                .font(.body)
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)

            HStack(spacing: 16) {
                Button("Go Back", action: onBack)
                    .buttonStyle(.bordered)
                    .tint(.white)

                Button {
                    onRetry()
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Try Again")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.kidPlayerPrimary)
            }
        }
        .frame(maxWidth: 400)
    }
}

// MARK: - Time Limit Overlay

struct TimeLimitOverlay: View {
    let onDismiss: () -> Void

    @State private var breatheAlpha: Double = 0.6

    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.kidPlayerAccent)
                    .opacity(breatheAlpha)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                            breatheAlpha = 1.0
                        }
                    }

                Text("Time for a break!")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.white)

                Text("You've used all your screen time for today")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)

                Text("Try again tomorrow!")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.6))

                Button {
                    onDismiss()
                } label: {
                    HStack {
                        Image(systemName: "person.fill")
                        Text("Ask a Parent")
                    }
                    .font(.title3.weight(.semibold))
                    .frame(height: KPDimensions.touchTargetRecommended)
                    .padding(.horizontal, 32)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.kidPlayerPrimary)
                .padding(.top, 20)
            }
            .padding(40)
        }
    }
}
