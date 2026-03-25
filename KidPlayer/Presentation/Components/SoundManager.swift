import AVFoundation
import os

/// Manages all sound effects and music playback for the app.
/// Matches the Android app's GameMusicManager and SoundManager.
final class SoundManager {
    static let shared = SoundManager()

    private var musicPlayer: AVAudioPlayer?
    private var sfxPlayer: AVAudioPlayer?
    private var introPlayer: AVAudioPlayer?
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Sound")

    private init() {}

    // MARK: - Game Music

    /// Play background music loop (candy_town.mp3)
    func playBackgroundMusic() {
        playFile("candy_town", ext: "mp3", on: &musicPlayer, loop: true, volume: 0.3)
    }

    /// Stop background music
    func stopBackgroundMusic() {
        musicPlayer?.stop()
        musicPlayer = nil
    }

    /// Play "pick a game" sound when entering games hub
    func playPickAGame() {
        playFile("pick_a_game", ext: "mp3", on: &introPlayer, volume: 0.8)
    }

    // MARK: - Game Intros

    /// Play game intro voice line
    func playGameIntro(gameId: String) {
        let fileName: String
        switch gameId {
        case "memory": fileName = "intro_match"
        case "tictactoe": fileName = "intro_tic_tac_toe"
        case "addition": fileName = "intro_addition"
        case "subtraction": fileName = "intro_subtraction"
        case "counting": fileName = "intro_counting"
        case "shapes": fileName = "intro_shapes"
        case "spelling": fileName = "intro_spelling"
        case "lettermatch": fileName = "intro_letter_match"
        case "hangman": fileName = "intro_hangman"
        case "pattern": fileName = "intro_pattern"
        case "maze": fileName = "intro_maze"
        case "coloring": fileName = "intro_coloring"
        case "sliding": fileName = "intro_sliding_puzzle"
        case "shapepuzzle": fileName = "intro_puzzle"
        case "gridpuzzle": fileName = "intro_grid_puzzle"
        case "match3": fileName = "intro_match_3"
        case "ballsort": fileName = "intro_ball_sort"
        case "oddoneout": fileName = "intro_odd_one_out"
        case "dots": fileName = "intro_connect_dots"
        case "compare": fileName = "intro_compare"
        case "numberbonds": fileName = "intro_number_bonds"
        case "colormix": fileName = "intro_color_mix"
        case "wordsearch": fileName = "intro_word_search"
        case "crossword": fileName = "intro_crossword"
        case "sudoku": fileName = "intro_sudoku"
        case "analogclock": fileName = "intro_analog_clock"
        case "spotdiff": fileName = "intro_spot_the_diference"
        default: return
        }

        playFile(fileName, ext: "mp3", on: &introPlayer, volume: 0.9)
    }

    // MARK: - Sound Effects

    /// Play correct/success sound
    func playCorrect() {
        playFile("sound_switch", ext: "m4a", on: &sfxPlayer, volume: 0.7)
    }

    /// Play wrong/error sound
    func playWrong() {
        playFile("sound_click", ext: "m4a", on: &sfxPlayer, volume: 0.7)
    }

    /// Play tap sound
    func playTap() {
        playFile("sound_tap", ext: "m4a", on: &sfxPlayer, volume: 0.5)
    }

    /// Play game completion sound
    func playCompletion() {
        playFile("you_did_well", ext: "mp3", on: &introPlayer, volume: 0.9)
    }

    // MARK: - Private

    private func playFile(_ name: String, ext: String, on player: inout AVAudioPlayer?, loop: Bool = false, volume: Float = 1.0) {
        // Try Audio folder first (folder reference), then root bundle
        let url: URL? = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio")
            ?? Bundle.main.url(forResource: name, withExtension: ext)

        guard let url else {
            logger.warning("Audio file not found: \(name).\(ext)")
            return
        }

        do {
            // Ensure audio session is active
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)

            player = try AVAudioPlayer(contentsOf: url)
            player?.volume = volume
            player?.numberOfLoops = loop ? -1 : 0
            player?.play()
        } catch {
            logger.error("Failed to play \(name): \(error.localizedDescription)")
        }
    }
}
