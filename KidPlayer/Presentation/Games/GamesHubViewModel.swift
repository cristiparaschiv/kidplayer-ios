import Foundation
import SwiftData

@Observable
final class GamesHubViewModel {
    let rewardManager: RewardManager

    var games: [GameInfo] = []
    var totalStars: Int = 0

    init(rewardManager: RewardManager) {
        self.rewardManager = rewardManager
    }

    func load() {
        totalStars = rewardManager.totalStars
        games = Self.allGames
    }

    /// All 27 games. Set isAvailable to true as each game is implemented.
    static let allGames: [GameInfo] = [
        GameInfo(id: "memory", name: "Memory Match", iconName: "ic_game_memory", backgroundColor: 0x4CAF50, isAvailable: true),
        GameInfo(id: "tictactoe", name: "Tic Tac Toe", iconName: "ic_game_tictactoe", backgroundColor: 0x2196F3, isAvailable: true),
        GameInfo(id: "addition", name: "Addition", iconName: "ic_game_addition", backgroundColor: 0xFF9800, isAvailable: true),
        GameInfo(id: "subtraction", name: "Subtraction", iconName: "ic_game_subtraction", backgroundColor: 0xE91E63, isAvailable: true),
        GameInfo(id: "counting", name: "Counting", iconName: "ic_game_counting", backgroundColor: 0x9C27B0, isAvailable: true),
        GameInfo(id: "shapes", name: "Shapes", iconName: "ic_game_shapes", backgroundColor: 0x00BCD4, isAvailable: true),
        GameInfo(id: "spelling", name: "Spelling", iconName: "ic_game_spelling", backgroundColor: 0x795548, isAvailable: true),
        GameInfo(id: "lettermatch", name: "Letter Match", iconName: "ic_game_lettermatch", backgroundColor: 0x607D8B, isAvailable: true),
        GameInfo(id: "hangman", name: "Hangman", iconName: "ic_game_hangman", backgroundColor: 0xF44336, isAvailable: true),
        GameInfo(id: "pattern", name: "Pattern", iconName: "ic_game_pattern", backgroundColor: 0x3F51B5, isAvailable: true),
        GameInfo(id: "maze", name: "Maze", iconName: "ic_game_maze", backgroundColor: 0x009688, isAvailable: true),
        GameInfo(id: "coloring", name: "Coloring", iconName: "ic_game_coloring", backgroundColor: 0xFF5722, isAvailable: true),
        GameInfo(id: "sliding", name: "Sliding Puzzle", iconName: "ic_game_sliding", backgroundColor: 0x673AB7, isAvailable: true),
        GameInfo(id: "shapepuzzle", name: "Shape Puzzle", iconName: "ic_game_puzzle", backgroundColor: 0x8BC34A, isAvailable: true),
        GameInfo(id: "gridpuzzle", name: "Grid Puzzle", iconName: "ic_game_gridpuzzle", backgroundColor: 0xCDDC39, isAvailable: true),
        GameInfo(id: "match3", name: "Match 3", iconName: "ic_game_match3", backgroundColor: 0xFFC107, isAvailable: true),
        GameInfo(id: "ballsort", name: "Ball Sort", iconName: "ic_game_ballsort", backgroundColor: 0x00BCD4, isAvailable: true),
        GameInfo(id: "oddoneout", name: "Odd One Out", iconName: "ic_game_oddoneout", backgroundColor: 0xFF9800, isAvailable: true),
        GameInfo(id: "dots", name: "Connect Dots", iconName: "ic_game_dots", backgroundColor: 0x4CAF50, isAvailable: true),
        GameInfo(id: "compare", name: "Compare", iconName: "ic_game_compare", backgroundColor: 0x2196F3, isAvailable: true),
        GameInfo(id: "numberbonds", name: "Number Bonds", iconName: "ic_game_numberbonds", backgroundColor: 0xE91E63, isAvailable: true),
        GameInfo(id: "colormix", name: "Color Mix", iconName: "ic_game_colormix", backgroundColor: 0x9C27B0, isAvailable: true),
        GameInfo(id: "wordsearch", name: "Word Search", iconName: "ic_game_wordsearch", backgroundColor: 0x795548, isAvailable: true),
        GameInfo(id: "crossword", name: "Crossword", iconName: "ic_game_crossword", backgroundColor: 0x607D8B, isAvailable: true),
        GameInfo(id: "sudoku", name: "Sudoku", iconName: "ic_game_sudoku", backgroundColor: 0x3F51B5, isAvailable: true),
        GameInfo(id: "analogclock", name: "Analog Clock", iconName: "ic_game_analog_clock", backgroundColor: 0x009688, isAvailable: true),
        GameInfo(id: "spotdiff", name: "Spot Difference", iconName: "ic_game_spotdiff", backgroundColor: 0xF44336, isAvailable: true),
    ]
}
