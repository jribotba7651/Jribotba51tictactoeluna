import Foundation
import SwiftUI

// MARK: - Enumeraciones del juego
enum GameMode: CaseIterable {
    case lunaMode
    case unbeatableMode
    case memoryMatch
    case infinityLevel

    var title: String {
        switch self {
        case .lunaMode: return L("mode_luna_title")
        case .unbeatableMode: return L("mode_unbeatable_title")
        case .infinityLevel: return L("mode_infinity_title")
        case .memoryMatch: return L("mode_memory_title")
        }
    }

    var subtitle: String {
        switch self {
        case .lunaMode: return L("mode_luna_subtitle")
        case .unbeatableMode: return L("mode_unbeatable_subtitle")
        case .infinityLevel: return L("mode_infinity_subtitle")
        case .memoryMatch: return L("mode_memory_subtitle")
        }
    }

    var icon: String {
        switch self {
        case .lunaMode: return ""
        case .unbeatableMode: return ""
        case .infinityLevel: return "∞"
        case .memoryMatch: return "🧠"
        }
    }

    var features: [String] {
        let prefix: String
        switch self {
        case .lunaMode: prefix = "mode_luna_f"
        case .unbeatableMode: prefix = "mode_unbeatable_f"
        case .infinityLevel: prefix = "mode_infinity_f"
        case .memoryMatch: prefix = "mode_memory_f"
        }
        return (1...3).map { L("\(prefix)\($0)") }
    }

    /// Stable key used to persist this mode's scores. Do not change once shipped.
    var storageKey: String {
        switch self {
        case .lunaMode: return "lunaMode"
        case .unbeatableMode: return "unbeatableMode"
        case .memoryMatch: return "memoryMatch"
        case .infinityLevel: return "infinityLevel"
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .lunaMode:
            return [Color.pink.opacity(0.8), Color.orange.opacity(0.6)]
        case .unbeatableMode:
            return [Color.blue.opacity(0.8), Color.purple.opacity(0.6)]
        case .infinityLevel:
            return [Color.purple.opacity(0.8), Color.indigo.opacity(0.6)]
        case .memoryMatch:
            return [Color.green.opacity(0.8), Color.teal.opacity(0.6)]
        }
    }
}

enum Player: String, CaseIterable, Equatable {
    case player1 = "player1"
    case player2 = "player2"
    case none = "none"

    var opponent: Player {
        switch self {
        case .player1: return .player2
        case .player2: return .player1
        case .none: return .none
        }
    }
}

enum GameState: Equatable {
    case menu
    case playing
    case gameOver(winner: Player)
    case settings
}

enum CellState {
    case empty
    case player1
    case player2

    var player: Player {
        switch self {
        case .empty: return .none
        case .player1: return .player1
        case .player2: return .player2
        }
    }
}

// MARK: - Modelo de configuración de jugador
struct PlayerConfig {
    var name: String
    var emoji: String

    static let defaultPlayer1 = PlayerConfig(name: "Luna", emoji: "🌙")
    static let defaultPlayer2 = PlayerConfig(name: "Papá", emoji: "⭐")
}

// MARK: - Modelo de puntuaciones
struct GameScores: Codable, Equatable {
    var player1Wins: Int = 0
    var player2Wins: Int = 0
    var draws: Int = 0
    /// Highest single-game score (used by Memory Match).
    var bestScore: Int = 0

    mutating func reset() {
        self = GameScores()
    }

    mutating func addWin(for player: Player) {
        switch player {
        case .player1:
            player1Wins += 1
        case .player2:
            player2Wins += 1
        case .none:
            draws += 1
        }
    }
}

// MARK: - Estado del tablero de juego
struct GameBoard {
    private var board: [[CellState]] = Array(repeating: Array(repeating: .empty, count: 3), count: 3)

    subscript(row: Int, col: Int) -> CellState {
        get {
            guard isValidPosition(row: row, col: col) else { return .empty }
            return board[row][col]
        }
        set {
            guard isValidPosition(row: row, col: col) else { return }
            board[row][col] = newValue
        }
    }

    private func isValidPosition(row: Int, col: Int) -> Bool {
        return row >= 0 && row < 3 && col >= 0 && col < 3
    }

    func isEmpty(row: Int, col: Int) -> Bool {
        return self[row, col] == .empty
    }

    func isFull() -> Bool {
        for row in 0..<3 {
            for col in 0..<3 {
                if board[row][col] == .empty {
                    return false
                }
            }
        }
        return true
    }

    mutating func makeMove(row: Int, col: Int, player: Player) -> Bool {
        guard isEmpty(row: row, col: col) else { return false }

        switch player {
        case .player1:
            self[row, col] = .player1
        case .player2:
            self[row, col] = .player2
        case .none:
            return false
        }
        return true
    }

    mutating func reset() {
        board = Array(repeating: Array(repeating: .empty, count: 3), count: 3)
    }

    // Para uso del algoritmo Minimax
    func getAvailableMoves() -> [(Int, Int)] {
        var moves: [(Int, Int)] = []
        for row in 0..<3 {
            for col in 0..<3 {
                if board[row][col] == .empty {
                    moves.append((row, col))
                }
            }
        }
        return moves
    }

    func getCopy() -> GameBoard {
        var copy = GameBoard()
        copy.board = self.board
        return copy
    }
}

// MARK: - Emojis disponibles para selección
struct EmojiCollection {
    static let availableEmojis = [
        "🌙", "⭐", "❤️", "💙",
        "🔥", "⚡", "🌈", "✨",
        "🦄", "🐱", "🐶", "🦋",
        "🌸", "🍀", "🎈", "🎯"
    ]
}