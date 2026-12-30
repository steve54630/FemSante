import Foundation

/// La saisie d'aujourd'hui, lue dans le journal local (`getDailyEntryByDate`, Android). Sans base, sans compte ou
/// sans saisie : `nil`, et « Pour toi » montre le bandeau incitatif.
struct SaisieDuJourRepository: SaisieDuJourSource {
    let journal: EntreesJournalSource?
    var aujourdhui: () -> JourCalendaire = { .aujourdhui() }

    func saisieDuJour() async throws -> EntreeJournal? {
        // `aujourdhui` est relu a chaque appel : l'ecran reste juste apres minuit.
        journal?.entree(le: aujourdhui()).map(EntreeJournal.init)
    }
}
