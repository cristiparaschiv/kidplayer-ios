import SwiftUI
import SwiftData

struct SpellingScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = SpellingViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Spelling", gameId: "spelling",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: { showDifficultyPicker = true; viewModel.gameState = .ready }
        ) {
            if showDifficultyPicker { difficultyPicker }
            else { gameContent }
        }
        .onChange(of: viewModel.gameState) { _, newState in
            if case .completed(_, _, let stars, _, _) = newState {
                RewardManager(modelContext: modelContext).addStars(stars)
            }
        }
    }

    private var difficultyPicker: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🔤").font(.system(size: 80))
            Text("Spelling").font(.largeTitle.weight(.bold))
            Text("Spell the word letter by letter").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                diffBtn("Easy", sub: "3-letter words", diff: .easy, col: Color.kidPlayerTertiary)
                diffBtn("Medium", sub: "4-letter words", diff: .medium, col: Color.kidPlayerSecondary)
                diffBtn("Hard", sub: "5-letter words", diff: .hard, col: Color.kidPlayerError)
            }.frame(maxWidth: 300)
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private func diffBtn(_ t: String, sub: String, diff: Difficulty, col: Color) -> some View {
        Button {
            viewModel.startNewGame(difficulty: diff); showDifficultyPicker = false
        } label: {
            VStack(spacing: 2) { Text(t).font(.headline.weight(.bold)); Text(sub).font(.caption).opacity(0.8) }
                .frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetRecommended)
        }.buttonStyle(.borderedProminent).tint(col).clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    private var gameContent: some View {
        VStack(spacing: 0) {
            Text("Round \(viewModel.currentRound) of \(viewModel.totalRounds)")
                .font(.headline).foregroundStyle(.secondary).padding(.top, KPDimensions.paddingL)

            Spacer()

            if let word = viewModel.currentWord {
                VStack(spacing: 32) {
                    // Emoji hint
                    Text(word.emoji).font(.system(size: 80))

                    // Letter slots
                    HStack(spacing: 8) {
                        ForEach(0..<word.word.count, id: \.self) { i in
                            let letters = Array(word.word)
                            let filled = i < viewModel.enteredLetters.count
                            Text(filled ? String(viewModel.enteredLetters[i]) : "")
                                .font(.system(size: 36, weight: .bold))
                                .frame(width: 56, height: 64)
                                .background(filled ? Color.kidPlayerTertiary.opacity(0.2) : Color.white)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(filled ? Color.kidPlayerTertiary : Color.gray.opacity(0.3), lineWidth: 2)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .offset(x: viewModel.wrongShake ? -10 : 0)
                    .animation(.default.repeatCount(3, autoreverses: true).speed(6), value: viewModel.wrongShake)

                    // Scrambled letter buttons
                    HStack(spacing: 10) {
                        ForEach(Array(viewModel.availableLetters.enumerated()), id: \.offset) { index, letter in
                            if letter != " " {
                                Button {
                                    viewModel.tapLetter(at: index)
                                } label: {
                                    Text(String(letter))
                                        .font(.system(size: 28, weight: .bold))
                                        .frame(width: 56, height: 56)
                                        .foregroundStyle(.white)
                                        .background(Color.kidPlayerPrimary)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                        .shadow(color: Color.kidPlayerPrimary.opacity(0.3), radius: 4, y: 2)
                                }
                            } else {
                                Color.clear.frame(width: 56, height: 56)
                            }
                        }
                    }

                    // Undo button
                    if !viewModel.enteredLetters.isEmpty {
                        Button {
                            viewModel.removeLast()
                        } label: {
                            HStack {
                                Image(systemName: "delete.backward")
                                Text("Undo")
                            }.font(.headline)
                        }
                        .foregroundStyle(Color.kidPlayerError)
                    }
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
