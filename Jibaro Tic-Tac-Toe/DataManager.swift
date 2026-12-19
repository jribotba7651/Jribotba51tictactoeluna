import Foundation
import SwiftUI
import AudioToolbox

// MARK: - Gestor de datos persistentes
class DataManager: ObservableObject {
    static let shared = DataManager()

    // MARK: - Claves para UserDefaults
    private enum Keys {
        static let player1Name = "player1Name"
        static let player1Emoji = "player1Emoji"
        static let player2Name = "player2Name"
        static let player2Emoji = "player2Emoji"
        // Legacy (pre-1.3) single shared score; migrated into GameMode.lunaMode
        static let player1Wins = "player1Wins"
        static let player2Wins = "player2Wins"
        static let draws = "draws"
        static let scoresMigrated = "scoresPerModeMigrated"
        static func scores(for mode: GameMode) -> String { "scores.\(mode.storageKey)" }
        static let soundEnabled = "soundEnabled"
        static let gamesPlayedCount = "gamesPlayedCount"
    }

    // MARK: - Configuraciones de jugadores
    @Published var player1Config: PlayerConfig {
        didSet {
            savePlayerConfig(player1Config, for: .player1)
        }
    }

    @Published var player2Config: PlayerConfig {
        didSet {
            savePlayerConfig(player2Config, for: .player2)
        }
    }

    // MARK: - Puntuaciones del juego (una por modo)
    @Published private(set) var scoresByMode: [GameMode: GameScores] = [:]

    // MARK: - Configuraciones adicionales
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
        }
    }

    // MARK: - Contador de juegos para anuncios
    @Published var gamesPlayedCount: Int {
        didSet {
            UserDefaults.standard.set(gamesPlayedCount, forKey: Keys.gamesPlayedCount)
        }
    }

    private init() {
        // Cargar configuración del jugador 1
        let player1Name = UserDefaults.standard.string(forKey: Keys.player1Name) ?? PlayerConfig.defaultPlayer1.name
        let player1Emoji = UserDefaults.standard.string(forKey: Keys.player1Emoji) ?? PlayerConfig.defaultPlayer1.emoji
        self.player1Config = PlayerConfig(name: player1Name, emoji: player1Emoji)

        // Cargar configuración del jugador 2
        let player2Name = UserDefaults.standard.string(forKey: Keys.player2Name) ?? PlayerConfig.defaultPlayer2.name
        let player2Emoji = UserDefaults.standard.string(forKey: Keys.player2Emoji) ?? PlayerConfig.defaultPlayer2.emoji
        self.player2Config = PlayerConfig(name: player2Name, emoji: player2Emoji)

        // Cargar configuración adicional (sonido activado por defecto si nunca se ha cambiado)
        self.soundEnabled = UserDefaults.standard.object(forKey: Keys.soundEnabled) as? Bool ?? true
        
        // Cargar contador de juegos
        self.gamesPlayedCount = UserDefaults.standard.integer(forKey: Keys.gamesPlayedCount)

        // Cargar puntuaciones por modo (migrando la puntuación compartida anterior)
        migrateLegacyScoresIfNeeded()
        loadScores()
    }

    // MARK: - Métodos de guardado
    private func savePlayerConfig(_ config: PlayerConfig, for player: Player) {
        switch player {
        case .player1:
            UserDefaults.standard.set(config.name, forKey: Keys.player1Name)
            UserDefaults.standard.set(config.emoji, forKey: Keys.player1Emoji)
        case .player2:
            UserDefaults.standard.set(config.name, forKey: Keys.player2Name)
            UserDefaults.standard.set(config.emoji, forKey: Keys.player2Emoji)
        case .none:
            break
        }
    }

    /// Before 1.3 all modes shared one score stored under player1Wins/player2Wins/draws.
    /// Move it into the default mode (Luna, 2 players) once, then drop the legacy keys.
    private func migrateLegacyScoresIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Keys.scoresMigrated) else { return }

        let legacy = GameScores(
            player1Wins: defaults.integer(forKey: Keys.player1Wins),
            player2Wins: defaults.integer(forKey: Keys.player2Wins),
            draws: defaults.integer(forKey: Keys.draws)
        )
        if legacy != GameScores(), defaults.data(forKey: Keys.scores(for: .lunaMode)) == nil {
            save(legacy, for: .lunaMode)
        }
        defaults.removeObject(forKey: Keys.player1Wins)
        defaults.removeObject(forKey: Keys.player2Wins)
        defaults.removeObject(forKey: Keys.draws)
        defaults.set(true, forKey: Keys.scoresMigrated)
    }

    private func loadScores() {
        var loaded: [GameMode: GameScores] = [:]
        for mode in GameMode.allCases {
            if let data = UserDefaults.standard.data(forKey: Keys.scores(for: mode)),
               let scores = try? JSONDecoder().decode(GameScores.self, from: data) {
                loaded[mode] = scores
            }
        }
        scoresByMode = loaded
    }

    private func save(_ scores: GameScores, for mode: GameMode) {
        if let data = try? JSONEncoder().encode(scores) {
            UserDefaults.standard.set(data, forKey: Keys.scores(for: mode))
        }
    }

    // MARK: - Métodos públicos
    func scores(for mode: GameMode) -> GameScores {
        scoresByMode[mode] ?? GameScores()
    }

    func resetAllScores() {
        for mode in GameMode.allCases {
            UserDefaults.standard.removeObject(forKey: Keys.scores(for: mode))
        }
        scoresByMode = [:]
    }

    func addWin(for player: Player, mode: GameMode) {
        var scores = scores(for: mode)
        scores.addWin(for: player)
        scoresByMode[mode] = scores
        save(scores, for: mode)
    }

    /// Records a finished single-player game (Memory Match): counts the completion and keeps the best score.
    func recordCompletedGame(score: Int, mode: GameMode) {
        var scores = scores(for: mode)
        scores.addWin(for: .player1)
        scores.bestScore = max(scores.bestScore, score)
        scoresByMode[mode] = scores
        save(scores, for: mode)
    }

    func getPlayerConfig(for player: Player) -> PlayerConfig {
        switch player {
        case .player1:
            return player1Config
        case .player2:
            return player2Config
        case .none:
            return PlayerConfig(name: "", emoji: "")
        }
    }

    func updatePlayerName(_ name: String, for player: Player) {
        switch player {
        case .player1:
            player1Config.name = name
        case .player2:
            player2Config.name = name
        case .none:
            break
        }
    }

    func updatePlayerEmoji(_ emoji: String, for player: Player) {
        switch player {
        case .player1:
            player1Config.emoji = emoji
        case .player2:
            player2Config.emoji = emoji
        case .none:
            break
        }
    }

    func getPlayerEmoji(for player: Player) -> String {
        switch player {
        case .player1:
            return player1Config.emoji
        case .player2:
            return player2Config.emoji
        case .none:
            return ""
        }
    }

    func getPlayerName(for player: Player) -> String {
        switch player {
        case .player1:
            return player1Config.name
        case .player2:
            return player2Config.name
        case .none:
            return ""
        }
    }
}

// MARK: - Sound effects
/// Every game sound goes through here so the Settings "Game sounds" switch mutes all of them.
/// Uses short built-in iOS system sounds (no bundled audio); they also respect the ring/silent switch.
enum SoundEffect {
    case move, match, mismatch, win, draw

    fileprivate var systemSoundID: SystemSoundID {
        switch self {
        case .move: return 1104      // keyboard "tock"
        case .match: return 1057     // "tink"
        case .mismatch: return 1053
        case .win: return 1025
        case .draw: return 1105
        }
    }
}

enum SoundManager {
    static func play(_ effect: SoundEffect) {
        guard DataManager.shared.soundEnabled else { return }
        AudioServicesPlaySystemSound(effect.systemSoundID)
    }
}
