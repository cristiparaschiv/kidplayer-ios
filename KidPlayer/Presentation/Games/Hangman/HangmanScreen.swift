import SwiftUI
import SwiftData

struct HangmanScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = HangmanViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Hangman", gameId: "hangman",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: { viewModel.startNewGame() }
        ) {
            if viewModel.gameState == .ready {
                startPrompt
            } else {
                gameContent
            }
        }
        .onChange(of: viewModel.gameState) { _, newState in
            if case .completed(_, _, let stars, _, _) = newState {
                RewardManager(modelContext: modelContext).addStars(stars)
            }
        }
    }

    private var startPrompt: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🌻").font(.system(size: 80))
            Text("Hangman").font(.largeTitle.weight(.bold))
            Text("Guess the word letter by letter").font(.title3).foregroundStyle(.secondary)
            Text("6 wrong guesses and the flower wilts!").font(.body).foregroundStyle(.secondary)
            Button {
                viewModel.startNewGame()
            } label: {
                Text("Start Game").font(.title3.weight(.bold))
                    .frame(width: 200, height: KPDimensions.touchTargetRecommended)
            }.buttonStyle(.borderedProminent).tint(Color.kidPlayerPrimary)
                .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private var gameContent: some View {
        VStack(spacing: KPDimensions.spacingL) {
            // Category hint
            if let word = viewModel.currentWord {
                Text("Category: \(word.category)")
                    .font(.headline).foregroundStyle(.secondary)
                    .padding(.top, KPDimensions.paddingL)
            }

            // Flower/figure
            flowerView
                .frame(height: 160)

            // Lives indicator
            HStack(spacing: 4) {
                ForEach(0..<viewModel.maxWrongGuesses, id: \.self) { i in
                    Image(systemName: i < viewModel.wrongGuesses ? "heart.slash.fill" : "heart.fill")
                        .foregroundStyle(i < viewModel.wrongGuesses ? Color.gray : Color.kidPlayerError)
                        .font(.title3)
                }
            }

            // Word display
            Text(viewModel.revealedWord)
                .font(.system(size: 36, weight: .bold, design: .monospaced))
                .tracking(4)
                .padding(.horizontal, 24)

            // Show answer when game over
            if viewModel.isGameOver, let word = viewModel.currentWord {
                Text("The word was: \(word.word)")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(Color.kidPlayerError)
            }

            Spacer()

            // Keyboard
            letterKeyboard
                .padding(.bottom, KPDimensions.paddingL)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Flower (kid-friendly alternative to hangman figure)

    private var flowerView: some View {
        let stage = viewModel.wrongGuesses

        return ZStack {
            // Stem (always visible)
            Rectangle()
                .fill(Color.green)
                .frame(width: 6, height: 60)
                .offset(y: 30)

            // Leaves (disappear as wrong guesses increase)
            if stage < 5 {
                Ellipse().fill(Color.green.opacity(0.7)).frame(width: 30, height: 16)
                    .rotationEffect(.degrees(-30)).offset(x: -20, y: 25)
            }
            if stage < 6 {
                Ellipse().fill(Color.green.opacity(0.7)).frame(width: 30, height: 16)
                    .rotationEffect(.degrees(30)).offset(x: 20, y: 35)
            }

            // Petals (disappear with wrong guesses)
            let petalColors: [Color] = [.red, .orange, .yellow, .pink]
            ForEach(0..<min(4, max(0, 4 - stage)), id: \.self) { i in
                Ellipse()
                    .fill(petalColors[i])
                    .frame(width: 28, height: 40)
                    .offset(y: -25)
                    .rotationEffect(.degrees(Double(i) * 90))
            }

            // Center
            Circle()
                .fill(stage >= 4 ? Color.brown : Color.kidPlayerAccent)
                .frame(width: 24, height: 24)
                .offset(y: -5)

            // Face
            if stage < 3 {
                Text("😊").font(.system(size: 18)).offset(y: -6)
            } else if stage < 5 {
                Text("😟").font(.system(size: 18)).offset(y: -6)
            } else {
                Text("😢").font(.system(size: 18)).offset(y: -6)
            }
        }
    }

    // MARK: - Keyboard

    private var letterKeyboard: some View {
        let rows: [[Character]] = [
            Array("QWERTYUIOP"),
            Array("ASDFGHJKL"),
            Array("ZXCVBNM")
        ]

        return VStack(spacing: 8) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(row, id: \.self) { letter in
                        letterButton(letter)
                    }
                }
            }
        }
        .frame(maxWidth: 600)
        .padding(.horizontal, 16)
    }

    private func letterButton(_ letter: Character) -> some View {
        let guessed = viewModel.guessedLetters.contains(letter)
        let isCorrect = guessed && (viewModel.currentWord?.word.contains(letter) ?? false)
        let isWrong = guessed && !(viewModel.currentWord?.word.contains(letter) ?? true)

        let bg: Color
        if isCorrect { bg = Color.kidPlayerTertiary }
        else if isWrong { bg = Color.gray.opacity(0.3) }
        else { bg = Color.kidPlayerPrimary }

        return Button {
            viewModel.guessLetter(letter)
        } label: {
            Text(String(letter))
                .font(.system(size: 18, weight: .bold))
                .frame(width: 44, height: 44)
                .foregroundStyle(guessed ? .white.opacity(0.5) : .white)
                .background(bg)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .disabled(guessed || !viewModel.gameState.isPlaying)
    }
}
