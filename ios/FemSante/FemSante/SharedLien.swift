import Shared

/// Verifie que le framework Kotlin "Shared" est lie. A remplacer par le pont (Interop/) a l'etape 3.
enum SharedLien {
    static let moteurDisponible: Bool = {
        _ = RecommendationEngine.shared
        return true
    }()
}
