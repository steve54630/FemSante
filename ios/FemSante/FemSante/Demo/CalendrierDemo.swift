#if DEBUG
import Foundation
import Shared

/// Donnees de demonstration en memoire pour verifier la grille a l'ecran (DEBUG, `-calendrierDemo YES`).
/// Un cycle regulier de 28 jours : les regles du mois precedent et de ce mois, et des journees saisies.
final class CalendrierDemo: CycleSource, JournalSource, EntreesJournalSource, SaisieJournalSource, HistoriqueMesuresSource, RecapSource {
    private var jours: [JourCalendaire: JourCycle] = [:]
    private var douleurs: [JourCalendaire: Int]
    private var entrees: [JourCalendaire: JourneeJournal] = [:]

    init(aujourdhui: JourCalendaire = .aujourdhui()) {
        let debut = aujourdhui.ajouter(jours: -30)
        for decalage in [0, 1, 2, 3, 4] { // regles passees
            let jour = debut.ajouter(jours: decalage)
            jours[jour] = JourCycle(jour: jour, estRegles: true)
        }
        var d: [JourCalendaire: Int] = [:]
        for (decalage, douleur) in [(-14, 2), (-13, 5), (-12, 8), (-10, 3), (-5, 6), (-3, 9), (-1, 1)] {
            d[aujourdhui.ajouter(jours: decalage)] = douleur
        }
        douleurs = d

        // Une journee complete (il y a 3 jours) et une journee presque vide (il y a 14 jours).
        let complete = aujourdhui.ajouter(jours: -3)
        entrees[complete] = JourneeJournal(
            id: 1, jour: complete,
            general: EtatGeneral(estFatiguee: true, douleur: 9, coucherMinutes: 23 * 60 + 15, leverMinutes: 7 * 60),
            psychologique: EtatPsychologique(humeur: .mauvaise, causes: [.stress, .autre], autres: "Dispute", gratitude: "Une amie m'a appelée."),
            symptomes: EtatSymptomes(nausees: true, autres: "Ballonnements le soir", diarrhee: true, bristol: .type6,
                                     douleurParZone: [(.tete, 3), (.bassin, 8), (.lombaires, 8)]),
            contexte: EtatContexte(activite: .marche, detailActivite: "20 min", medicamentPris: true, medicaments: "Paracétamol",
                                   repasMatin: "Porridge", repasMidi: "Salade de lentilles", repasSoir: nil),
            mesures: MesuresCorporelles(poidsKg: 60.5, tailleCm: 70))
        let simple = aujourdhui.ajouter(jours: -14)
        entrees[simple] = JourneeJournal(id: 2, jour: simple, general: EtatGeneral(douleur: 2),
                                        psychologique: EtatPsychologique(humeur: .bonne, causes: [.stress]))
    }

    func joursRegles() -> Set<JourCalendaire> { Set(jours.values.filter(\.estRegles).map(\.jour)) }
    func joursSaisis() -> Set<JourCalendaire> { Set(jours.keys) }
    func jour(_ jour: JourCalendaire) -> JourCycle? { jours[jour] }
    func enregistrer(_ jour: JourCycle) throws { jours[jour.jour] = jour }
    func supprimer(_ jour: JourCalendaire) throws { jours[jour] = nil }
    func douleursParJour() -> [JourCalendaire: Int] { douleurs }
    func entree(le jour: JourCalendaire) -> JourneeJournal? { entrees[jour] }
    @discardableResult
    func enregistrer(_ brouillon: BrouillonJournee, le jour: JourCalendaire, id: Int64?) throws -> Int64 {
        let identifiant = id ?? (entrees.values.map(\.id).max() ?? 0) + 1
        entrees[jour] = JourneeJournal(id: identifiant, jour: jour, general: brouillon.general, psychologique: brouillon.psychologique,
                                       symptomes: brouillon.symptomes, contexte: brouillon.contexte, mesures: brouillon.mesures)
        douleurs[jour] = brouillon.general.douleur
        return identifiant
    }

    /// Une trentaine de journees sur trois mois (douleurs et zones variees, mesures chaque semaine), et deux cycles de 28 jours.
    func donnees(du debut: JourCalendaire, au fin: JourCalendaire) -> DonneesRecap {
        let zones: [[PainZone]] = [[.bassin], [.bassin, .lombaires], [.tete], [.abdomen, .bassin], [.hautDos]]
        var journees = entrees.values.map { $0 }
        for i in 0..<30 {
            let jour = fin.ajouter(jours: -(i * 3 + 4))
            guard entrees[jour] == nil else { continue }
            journees.append(JourneeJournal(
                id: Int64(100 + i), jour: jour,
                general: EtatGeneral(douleur: (i * 7) % 10 + 1, coucherMinutes: i % 3 == 0 ? 23 * 60 : nil, leverMinutes: i % 3 == 0 ? 7 * 60 : nil),
                symptomes: EtatSymptomes(zones: zones[i % zones.count], nausees: i % 4 == 0, autres: i % 5 == 0 ? "Journée difficile au travail, fatigue importante." : nil,
                                         constipation: i % 6 == 0, bristol: i % 6 == 0 ? .type2 : .nonRenseigne),
                contexte: EtatContexte(medicamentPris: i % 4 == 0),
                mesures: i % 2 == 0 ? MesuresCorporelles(poidsKg: 64 - Double(30 - i) * 0.1, tailleCm: 74 - Double(30 - i) * 0.05) : nil))
        }
        let cycle = [-84, -83, -82, -81, -56, -55, -54, -53, -28, -27, -26, -25].map { JourCycle(jour: fin.ajouter(jours: $0), estRegles: true) }
        return DonneesRecap(journees: journees.filter { $0.jour >= debut && $0.jour <= fin }.sorted { $0.jour < $1.jour },
                            cycle: cycle.filter { $0.jour >= debut && $0.jour <= fin })
    }

    /// Quelques mesures sur trois mois (poids et tour de taille ; la poitrine une seule fois).
    func historiqueMesures() -> [MesuresDuJour] {
        [(2026, 10, 2, 63.0, 74.0), (2026, 10, 19, 62.5, 73.0), (2026, 11, 6, 61.8, 72.5), (2026, 11, 24, 61.2, 72.0), (2026, 12, 3, 60.5, 71.0)]
            .map { MesuresDuJour(jour: JourCalendaire(annee: $0.0, mois: $0.1, jour: $0.2), mesures: MesuresCorporelles(poidsKg: $0.3, tailleCm: $0.4, poitrineCm: $0.2 == 6 ? 90 : nil)) }
    }

    func supprimerEntree(id: Int64) throws {
        guard let jour = entrees.first(where: { $0.value.id == id })?.key else { return }
        entrees[jour] = nil
        douleurs[jour] = nil
    }
}
#endif
