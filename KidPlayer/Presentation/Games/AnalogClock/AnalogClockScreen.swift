import SwiftUI
import SwiftData

struct AnalogClockScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = AnalogClockViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Analog Clock", gameId: "analogclock", gameState: viewModel.gameState, onBack: onBack,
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
            Text("🕐").font(.system(size: 80))
            Text("Analog Clock").font(.largeTitle.weight(.bold))
            Text("What time does the clock show?").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "Hours only (3:00)", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "Half hours (3:30)", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "Quarter hours (3:15)", .hard, Color.kidPlayerError)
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
        VStack(spacing: 0) {
            Text("Round \(viewModel.currentRound) of \(viewModel.totalRounds)")
                .font(.headline).foregroundStyle(.secondary).padding(.top, KPDimensions.paddingL)

            Spacer()

            if let problem = viewModel.currentProblem {
                VStack(spacing: 32) {
                    Text("What time is it?").font(.title2.weight(.bold))

                    // Clock face
                    clockFace(hour: problem.hour, minute: problem.minute)
                        .frame(width: 220, height: 220)

                    // Options
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(problem.options, id: \.self) { opt in
                            answerBtn(opt, correct: problem.correctAnswer)
                        }
                    }.frame(maxWidth: 400).padding(.horizontal, 24)
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Clock Face

    private func clockFace(hour: Int, minute: Int) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 10

            // Clock circle
            let circlePath = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            context.fill(circlePath, with: .color(.white))
            context.stroke(circlePath, with: .color(.black), lineWidth: 3)

            // Hour markers
            for i in 1...12 {
                let angle = Double(i) * .pi / 6 - .pi / 2
                let markerStart = CGPoint(x: center.x + cos(angle) * (radius - 15), y: center.y + sin(angle) * (radius - 15))
                let markerEnd = CGPoint(x: center.x + cos(angle) * (radius - 5), y: center.y + sin(angle) * (radius - 5))
                var path = Path()
                path.move(to: markerStart)
                path.addLine(to: markerEnd)
                context.stroke(path, with: .color(.black), lineWidth: 2)

                // Number
                let numPos = CGPoint(x: center.x + cos(angle) * (radius - 28), y: center.y + sin(angle) * (radius - 28))
                context.draw(Text("\(i)").font(.system(size: 16, weight: .bold)), at: numPos)
            }

            // Hour hand
            let hourAngle = (Double(hour % 12) + Double(minute) / 60.0) * .pi / 6 - .pi / 2
            let hourLen = radius * 0.5
            var hourPath = Path()
            hourPath.move(to: center)
            hourPath.addLine(to: CGPoint(x: center.x + cos(hourAngle) * hourLen, y: center.y + sin(hourAngle) * hourLen))
            context.stroke(hourPath, with: .color(.black), lineWidth: 6)

            // Minute hand
            let minAngle = Double(minute) * .pi / 30 - .pi / 2
            let minLen = radius * 0.75
            var minPath = Path()
            minPath.move(to: center)
            minPath.addLine(to: CGPoint(x: center.x + cos(minAngle) * minLen, y: center.y + sin(minAngle) * minLen))
            context.stroke(minPath, with: .color(Color.kidPlayerPrimary), lineWidth: 4)

            // Center dot
            let dotPath = Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12))
            context.fill(dotPath, with: .color(.black))
        }
        .background(Color.clear)
    }

    private func answerBtn(_ option: String, correct: String) -> some View {
        let sel = viewModel.selectedAnswer == option
        let isCorr = option == correct
        let show = viewModel.selectedAnswer != nil
        let bg: Color = show && isCorr ? Color.kidPlayerTertiary : (show && sel && !isCorr ? Color.kidPlayerError : Color.kidPlayerPrimary)

        return Button { viewModel.selectAnswer(option) } label: {
            HStack {
                Text(option).font(.system(size: 28, weight: .bold))
                if show && isCorr { Image(systemName: "checkmark.circle.fill").font(.title2) }
                else if show && sel && !isCorr { Image(systemName: "xmark.circle.fill").font(.title2) }
            }.frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetLarge)
                .foregroundStyle(.white).background(bg)
                .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
                .shadow(color: bg.opacity(0.3), radius: 6, y: 3)
        }.disabled(viewModel.selectedAnswer != nil)
            .scaleEffect(sel ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: sel)
    }
}
