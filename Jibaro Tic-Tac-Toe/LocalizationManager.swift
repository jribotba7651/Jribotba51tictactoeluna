import SwiftUI
import Foundation

// MARK: - Localization Manager
// Single source of truth for the in-app language (EN/ES), chosen in Settings.
// Views observe `LocalizationManager.shared` so they re-render when the language changes.
final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    static let storageKey = "AppLanguage"

    @Published var currentLanguage: Language {
        didSet {
            UserDefaults.standard.set(currentLanguage.code, forKey: Self.storageKey)
        }
    }

    /// Languages offered by the picker in Settings.
    static let selectableLanguages: [Language] = [.english, .spanish]

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.storageKey),
           let language = Language(rawValue: saved),
           language != .system {
            currentLanguage = language
        } else {
            // No saved preference: follow the device language (Spanish if the device prefers it).
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            currentLanguage = preferred.hasPrefix("es") ? .spanish : .english
        }
    }

    var isSpanish: Bool { currentLanguage == .spanish }

    func localizedString(for key: String) -> String {
        guard let entry = LocalizedStrings.table[key] else {
            #if DEBUG
            print("⚠️ Missing localization key: \(key)")
            #endif
            return key
        }
        return isSpanish ? entry.es : entry.en
    }

    /// Localized format string (uses `%@` / `%d` placeholders).
    func localizedFormat(_ key: String, _ args: CVarArg...) -> String {
        String(format: localizedString(for: key), arguments: args)
    }
}

// MARK: - Shorthand
/// Localized string for `key` in the current app language.
func L(_ key: String) -> String {
    LocalizationManager.shared.localizedString(for: key)
}

/// Localized format string for `key` in the current app language.
func LF(_ key: String, _ args: CVarArg...) -> String {
    String(format: LocalizationManager.shared.localizedString(for: key), arguments: args)
}

// MARK: - Language Enum
enum Language: String, CaseIterable {
    case system = "system"
    case english = "en"
    case spanish = "es"

    var displayName: String {
        switch self {
        case .system: return "System"
        case .english: return "English"
        case .spanish: return "Español"
        }
    }

    var code: String { rawValue }

    var flag: String {
        switch self {
        case .system: return "🌐"
        case .english: return "🇺🇸"
        case .spanish: return "🇪🇸"
        }
    }
}

// MARK: - Localized String Extension
extension String {
    var localized: String {
        LocalizationManager.shared.localizedString(for: self)
    }
}

// MARK: - SwiftUI Environment Extension
struct LocalizationEnvironment: EnvironmentKey {
    static let defaultValue: LocalizationManager = LocalizationManager.shared
}

extension EnvironmentValues {
    var localization: LocalizationManager {
        get { self[LocalizationEnvironment.self] }
        set { self[LocalizationEnvironment.self] = newValue }
    }
}

// MARK: - String table (EN / ES)
enum LocalizedStrings {
    static let table: [String: (en: String, es: String)] = [
        // Common
        "menu": ("Menu", "Menú"),
        "back": ("Back", "Volver"),
        "back_to_menu": ("Back to Menu", "Volver al menú"),
        "new_game": ("New Game", "Nueva Partida"),
        "settings": ("Settings", "Configuración"),
        "done": ("Done", "Listo"),
        "ok": ("OK", "OK"),
        "player_1": ("Player 1", "Jugador 1"),
        "player_2": ("Player 2", "Jugador 2"),

        // Main menu
        "menu_subtitle": ("Play and Have Fun!", "¡Juega y Diviértete!"),
        "mode_luna_title": ("🌙 Luna Mode", "🌙 Modo Luna"),
        "mode_unbeatable_title": ("🤖 Unbeatable Mode", "🤖 Modo Invencible"),
        "mode_infinity_title": ("∞ Infinity Level", "∞ Nivel Infinito"),
        "mode_memory_title": ("🧠 Boricua Memory", "🧠 Memoria Boricua"),
        "mode_luna_subtitle": ("You and Luna vs fun", "Tú y Luna vs la diversión"),
        "mode_unbeatable_subtitle": ("Challenge the unbeatable AI", "Desafía a la IA imposible"),
        "mode_infinity_subtitle": ("Infinite mode with Papa ⭐", "Modo infinito con Papá ⭐"),
        "mode_memory_subtitle": ("Find the boricua pairs", "Encuentra las parejas boricuas"),
        "mode_luna_f1": ("Luna 🌙 vs Papa ⭐", "Luna 🌙 vs Papá ⭐"),
        "mode_luna_f2": ("Magical effects ✨", "Efectos mágicos ✨"),
        "mode_luna_f3": ("Family fun 💕", "Mensajes en español 💕"),
        "mode_unbeatable_f1": ("Unbeatable AI", "IA imbatible"),
        "mode_unbeatable_f2": ("Minimax Algorithm", "Algoritmo Minimax"),
        "mode_unbeatable_f3": ("Dare to try!", "¡Atrévete a intentarlo!"),
        "mode_infinity_f1": ("Infinite mode", "Modo infinito"),
        "mode_infinity_f2": ("Special Papa ⭐", "Papá ⭐ especial"),
        "mode_infinity_f3": ("Coming soon...", "Próximamente..."),
        "mode_memory_f1": ("Boricua symbols 🇵🇷", "Símbolos boricuas 🇵🇷"),
        "mode_memory_f2": ("12 colorful cards 🌈", "12 cartas coloridas 🌈"),
        "mode_memory_f3": ("Memory and fun 🎉", "Memoria y diversión 🎉"),

        // Settings
        "name": ("Name:", "Nombre:"),
        "emoji": ("Emoji:", "Emoji:"),
        "player_name_placeholder": ("Player name", "Nombre del jugador"),
        "game_configuration": ("Game Settings", "Configuración del Juego"),
        "game_sounds": ("Game sounds:", "Sonidos del juego:"),
        "language": ("Language:", "Idioma:"),
        "reset_scores": ("Reset Scores", "Reiniciar Puntuaciones"),
        "privacy_options": ("Privacy options", "Opciones de privacidad"),
        "purchases": ("Purchases", "Compras"),
        "ads_removed": ("Ads Removed", "Anuncios Removidos"),
        "thanks_purchase": ("Thank you for your purchase! Enjoy the game without ads.", "¡Gracias por tu compra! Disfruta del juego sin anuncios."),
        "restore_purchases": ("Restore Purchases", "Restaurar Compras"),
        "remove_ads": ("Remove Ads", "Remover Anuncios"),
        "no_interruptions": ("Enjoy the game without interruptions", "Disfruta del juego sin interrupciones"),
        "buy": ("Buy", "Comprar"),
        "restore": ("Restore", "Restaurar"),
        "processing": ("Processing...", "Procesando..."),
        "purchase_success": ("Purchase Successful!", "¡Compra Exitosa!"),
        "ads_removed_message": ("Ads have been removed. Thank you for your purchase!", "Los anuncios han sido removidos. ¡Gracias por tu compra!"),
        "purchase_error": ("Purchase Error", "Error en la Compra"),
        "purchase_error_message": ("There was a problem with the purchase. Please try again.", "Hubo un problema con la compra. Inténtalo de nuevo."),
        "iap_products_not_loaded": ("Products are not loaded yet. Please try again in a moment.", "Los productos no están cargados. Por favor, intenta de nuevo en un momento."),
        "iap_cannot_pay": ("Payments are not available. Check your device settings.", "No se pueden realizar pagos. Verifica la configuración de tu dispositivo."),
        "iap_nothing_to_restore": ("No purchases were found to restore.", "No se encontraron compras para restaurar."),
        "iap_load_failed": ("Could not load products: %@", "Error al cargar productos: %@"),
        "iap_restore_failed": ("Could not restore purchases: %@", "Error al restaurar compras: %@"),

        // Tic-Tac-Toe game screen and messages
        "new_game_infinity": ("New Game ∞", "Nueva Partida ∞"),
        "new_memory": ("New Memory", "Nueva Memoria"),
        "msg_player_won": ("%@ won! ✨🎉", "¡%@ ganó! ✨🎉"),
        "msg_player2_won": ("%@ won! ⭐🎊", "¡%@ ganó! ⭐🎊"),
        "msg_draw_good_game": ("It's a draw! Good game 🏆", "¡Empate! Buen juego 🏆"),
        "msg_you_won": ("Congratulations! You won! 🎉", "¡Felicidades! ¡Ganaste! 🎉"),
        "msg_ai_won": ("😆🤣🤪 The AI wins! Keep trying...", "😆🤣🤪 ¡La IA gana! Sigue intentando..."),
        "msg_draw_well_played": ("It's a draw! Well played 🤝", "¡Es un empate! Bien jugado 🤝"),
        "msg_player_won_infinite": ("%@ won infinitely! ∞🎉", "¡%@ ganó infinitamente! ∞🎉"),
        "msg_player2_won_infinite": ("%@ won infinitely! ∞⭐", "¡%@ ganó infinitamente! ∞⭐"),
        "msg_draw_infinite": ("Infinite draw! ∞🏆", "¡Empate infinito! ∞🏆"),
        "msg_memory_completed": ("Memory Match completed! 🧠🎉", "¡Memory Match completado! 🧠🎉"),
        "msg_turn_of": ("%@'s turn - Good luck! 😊", "Turno de %@ - ¡Buena suerte! 😊"),
        "msg_your_turn": ("Your turn - Good luck! 🍀", "Tu turno - ¡Buena suerte! 🍀"),
        "msg_ai_thinking": ("AI is thinking... 🤖", "La IA está pensando... 🤖"),
        "msg_infinite_turn_of": ("%@'s infinite turn ∞", "Turno infinito de %@ ∞"),
        "msg_find_pairs": ("Find the pairs! 🧠✨", "¡Encuentra las parejas! 🧠✨"),

        // Memory Match
        "memory_boricua": ("Boricua Memory", "Memoria Boricua"),
        "find_pairs": ("Find the pairs!", "¡Encuentra las parejas!"),
        "score": ("Score", "Puntos"),
        "moves": ("Moves", "Movidas"),
        "time": ("Time", "Tiempo"),
        "congratulations": ("Congratulations!", "¡Felicidades!"),
        "all_pairs_found": ("You found all the pairs!", "¡Encontraste todas las parejas!"),
        "final_score": ("Final Score", "Puntuación final"),
        "total_moves": ("Total Moves", "Total de movidas"),
        "best_score": ("Best Score", "Mejor puntuación"),
        "total_time": ("Total Time", "Tiempo total"),
        "play_again": ("Play Again", "Jugar de nuevo"),
        "choose_card_design": ("Choose your card design", "Elige tu diseño de carta"),
        "bandera_design": ("Boricua Flag", "Bandera Boricua"),
        "tainos_design": ("Taíno Designs", "Diseños Taínos"),
        "choose_difficulty": ("Choose your difficulty level!", "¡Elige tu nivel de dificultad!"),
        "back_to_levels": ("Back to Levels", "Volver a Niveles"),
        "level_format": ("Level: %@", "Nivel: %@"),
        "level_easy": ("Easy", "Fácil"),
        "level_medium": ("Medium", "Medio"),
        "level_hard": ("Hard", "Difícil"),
        "level_expert": ("Expert", "Experto"),
        "cards": ("cards", "cartas"),
        "pairs_format": ("%d pairs", "%d pares"),

        // Three-in-One
        "three_in_one_puzzle": ("Three-in-One Puzzle", "Rompecabezas Tres en Uno"),
        "choose_variant": ("Choose a variant", "Elige una variante"),
        "player_turn": ("Player's turn", "Turno de Jugador"),
        "player_1_won": ("🎉 Player 1 won!", "🎉 ¡Jugador 1 ganó!"),
        "player_2_won": ("🎊 Player 2 won!", "🎊 ¡Jugador 2 ganó!"),
        "draw": ("🤝 Draw!", "🤝 ¡Empate!"),
        "time_remaining": ("Time remaining", "Tiempo restante"),
        "variant_classic": ("Classic", "Clásico"),
        "variant_timed": ("Timed", "Cronometrado"),
        "variant_pattern": ("Pattern", "Patrón"),
        "variant_classic_desc": ("Traditional 3x3 Tic-Tac-Toe", "Tic-Tac-Toe tradicional de 3x3"),
        "variant_timed_desc": ("30 seconds per move", "30 segundos por movimiento"),
        "variant_pattern_desc": ("Win by creating specific patterns", "Gana creando patrones específicos"),
    ]
}
