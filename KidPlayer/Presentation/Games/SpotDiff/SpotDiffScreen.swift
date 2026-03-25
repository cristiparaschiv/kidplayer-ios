import SwiftUI
import SwiftData

struct SpotDiffScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = SpotDiffViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Spot Difference", gameId: "spotdiff", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { showDifficultyPicker = true; viewModel.gameState = .ready }
        ) {
            if showDifficultyPicker { difficultyPicker } else { gameContent }
        }
        .onChange(of: viewModel.gameState) { _, s in
            if case .completed(_, _, let stars, _, _) = s { RewardManager(modelContext: modelContext).addStars(stars) }
        }
    }

    private var difficultyPicker: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🔍").font(.system(size: 80))
            Text("Spot the Difference").font(.largeTitle.weight(.bold))
            Text("Find the differences between two pictures!").font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(spacing: 12) {
                dBtn("Easy", "3 differences", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "5 differences", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "7 differences", .hard, Color.kidPlayerError)
            }.frame(maxWidth: 300)
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private func dBtn(_ t: String, _ s: String, _ d: Difficulty, _ c: Color) -> some View {
        Button { viewModel.startNewGame(difficulty: d); showDifficultyPicker = false } label: {
            VStack(spacing: 2) { Text(t).font(.headline.weight(.bold)); Text(s).font(.caption).opacity(0.8) }
                .frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetRecommended)
        }.buttonStyle(.borderedProminent).tint(c).clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    private var gameContent: some View {
        VStack(spacing: KPDimensions.spacingM) {
            HStack {
                Text("Round \(viewModel.currentRound)/\(viewModel.totalRounds)").font(.headline)
                Spacer()
                Text("Found \(viewModel.foundCount)/\(viewModel.totalDiffs)")
                    .font(.headline).foregroundStyle(Color.kidPlayerTertiary)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            // Two pictures side by side
            if let level = viewModel.currentLevel {
                GeometryReader { geo in
                    let picWidth = (geo.size.width - 48) / 2
                    let picHeight = min(geo.size.height - 16, picWidth)

                    HStack(spacing: 16) {
                        // Left (original)
                        pictureView(emojis: level.leftEmojis, differences: [], width: picWidth, height: picHeight, isRight: false)
                            .overlay(
                                Text("Original").font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(.black.opacity(0.5)).clipShape(Capsule())
                                    .padding(8),
                                alignment: .topLeading
                            )

                        // Right (with differences)
                        pictureView(emojis: level.rightEmojis, differences: level.differences, width: picWidth, height: picHeight, isRight: true)
                            .overlay(
                                Text("Find differences!").font(.caption.weight(.bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Color.kidPlayerPrimary.opacity(0.8)).clipShape(Capsule())
                                    .padding(8),
                                alignment: .topLeading
                            )
                    }
                    .padding(.horizontal, 16)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
            }
        }
    }

    private func pictureView(emojis: [(String, CGPoint)], differences: [DiffRegion], width: CGFloat, height: CGFloat, isRight: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16).fill(Color(hex: "E8F5E9"))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.3), lineWidth: 2))

            // Emojis
            ForEach(Array(emojis.enumerated()), id: \.offset) { _, item in
                Text(item.0)
                    .font(.system(size: min(width, height) * 0.1))
                    .position(x: item.1.x * width, y: item.1.y * height)
            }

            // Found markers
            ForEach(differences.filter(\.found)) { diff in
                Circle()
                    .stroke(Color.kidPlayerTertiary, lineWidth: 3)
                    .frame(width: width * 0.16, height: height * 0.16)
                    .position(x: diff.position.x * width, y: diff.position.y * height)

                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.kidPlayerTertiary)
                    .position(x: diff.position.x * width, y: diff.position.y * height)
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .contentShape(Rectangle())
        .onTapGesture { location in
            let normalized = CGPoint(x: location.x / width, y: location.y / height)
            viewModel.tapAt(normalized, isRightSide: isRight)
        }
    }
}
