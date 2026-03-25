import Foundation

struct MazeCell {
    var topWall = true
    var bottomWall = true
    var leftWall = true
    var rightWall = true
    var visited = false
}

struct MazePosition: Equatable {
    var row: Int
    var col: Int
}

enum MazeDirection: CaseIterable {
    case up, down, left, right

    var offset: (row: Int, col: Int) {
        switch self {
        case .up: (-1, 0)
        case .down: (1, 0)
        case .left: (0, -1)
        case .right: (0, 1)
        }
    }
}

/// Generates a perfect maze using recursive backtracking algorithm.
/// Every cell is reachable and there is exactly one path between any two cells.
struct MazeGenerator {
    static func generate(rows: Int, cols: Int) -> [[MazeCell]] {
        var grid = Array(repeating: Array(repeating: MazeCell(), count: cols), count: rows)
        var stack: [MazePosition] = []

        // Start from top-left
        let start = MazePosition(row: 0, col: 0)
        grid[0][0].visited = true
        stack.append(start)

        while !stack.isEmpty {
            let current = stack.last!
            let neighbors = unvisitedNeighbors(of: current, in: grid, rows: rows, cols: cols)

            if neighbors.isEmpty {
                stack.removeLast()
            } else {
                let (next, direction) = neighbors.randomElement()!

                // Remove wall between current and next
                switch direction {
                case .up:
                    grid[current.row][current.col].topWall = false
                    grid[next.row][next.col].bottomWall = false
                case .down:
                    grid[current.row][current.col].bottomWall = false
                    grid[next.row][next.col].topWall = false
                case .left:
                    grid[current.row][current.col].leftWall = false
                    grid[next.row][next.col].rightWall = false
                case .right:
                    grid[current.row][current.col].rightWall = false
                    grid[next.row][next.col].leftWall = false
                }

                grid[next.row][next.col].visited = true
                stack.append(next)
            }
        }

        return grid
    }

    private static func unvisitedNeighbors(of pos: MazePosition, in grid: [[MazeCell]], rows: Int, cols: Int) -> [(MazePosition, MazeDirection)] {
        var result: [(MazePosition, MazeDirection)] = []
        for dir in MazeDirection.allCases {
            let newRow = pos.row + dir.offset.row
            let newCol = pos.col + dir.offset.col
            if newRow >= 0 && newRow < rows && newCol >= 0 && newCol < cols && !grid[newRow][newCol].visited {
                result.append((MazePosition(row: newRow, col: newCol), dir))
            }
        }
        return result
    }
}
