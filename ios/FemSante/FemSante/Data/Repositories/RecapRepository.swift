import Foundation

/// Le journal et le cycle d'une periode, lus dans la base chiffree : rien ne quitte l'appareil.
struct RecapRepository: RecapSource {
    let journal: JournalRepository
    let cycle: CycleRepository

    func donnees(du debut: JourCalendaire, au fin: JourCalendaire) -> DonneesRecap {
        DonneesRecap(journees: journal.journees(du: debut, au: fin), cycle: cycle.joursCycle(du: debut, au: fin))
    }
}
