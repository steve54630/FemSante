import Foundation
import Shared

/// La saisie d'une journee en cours (`EntryViewModel`, Android) : les cinq etats, plus les regles de coherence qui
/// les relient. Aucune interface ici : l'ecran de saisie appelle ces methodes, la base ne voit que le resultat.
struct BrouillonJournee: Equatable {
    var general = EtatGeneral()
    var psychologique = EtatPsychologique(humeur: .moyenne)
    var symptomes = EtatSymptomes()
    var contexte = EtatContexte()
    var mesures = MesuresCorporelles()

    /// Une nouvelle journee : humeur « Moyenne », activite « Repos » (valeurs de depart d'Android).
    init() {}

    /// Pre-remplit la saisie avec une journee existante (modification). Un etat absent prend sa valeur par defaut ;
    /// l'humeur par defaut d'un etat psychologique absent est « Bonne », comme dans `loadExistingData` (Android).
    init(_ existante: JourneeJournal) {
        general = existante.general ?? EtatGeneral()
        psychologique = existante.psychologique ?? EtatPsychologique(humeur: .bonne)
        symptomes = existante.symptomes ?? EtatSymptomes()
        contexte = existante.contexte ?? EtatContexte()
        mesures = existante.mesures ?? MesuresCorporelles()
    }

    // MARK: - Corps & douleur

    /// Douleur par zone (carte du corps). La liste des zones suit les zones douloureuses (compatibilite avec les
    /// recommandations) et la douleur du jour **derive** de l'intensite maximale : c'est elle qui colore le
    /// calendrier (`updatePainByZone`, Android).
    mutating func definirDouleurParZone(_ parZone: [(zone: PainZone, niveau: Int)]) {
        symptomes.douleurParZone = parZone
        symptomes.zones = parZone.map(\.zone)
        general.douleur = parZone.map(\.niveau).max() ?? 0
    }

    /// Fixe (1 a 10) ou retire (0) l'intensite d'une zone, en gardant l'ordre de saisie (`setIntensity`, Android).
    mutating func definirIntensite(zone: PainZone, niveau: Int) {
        var liste = symptomes.douleurParZone
        let index = liste.firstIndex { $0.zone.name == zone.name }
        if (1...10).contains(niveau) {
            if let index { liste[index].niveau = niveau } else { liste.append((zone, niveau)) }
        } else if let index {
            liste.remove(at: index)
        }
        definirDouleurParZone(liste)
    }

    func intensite(de zone: PainZone) -> Int { symptomes.douleurParZone.first { $0.zone.name == zone.name }?.niveau ?? 0 }

    /// Nausees, transit et notes. Constipation et diarrhee s'excluent (la constipation l'emporte) ; le type de Bristol
    /// n'est garde que s'il est coherent avec le choix, sinon « non renseigne » (`updateSymptomExtras`, Android).
    mutating func definirExtrasSymptomes(nausees: Bool, constipation: Bool, diarrhee: Bool, bristol: TypeBristol, notes: String?) {
        let seulementDiarrhee = diarrhee && !constipation
        let propose = TypeBristol.types(constipation: constipation, diarrhee: seulementDiarrhee)
        symptomes.nausees = nausees
        symptomes.constipation = constipation
        symptomes.diarrhee = seulementDiarrhee
        symptomes.bristol = propose.contains(bristol) ? bristol : .nonRenseigne
        symptomes.autres = notes
    }

    // MARK: - Moral & sommeil

    mutating func definirMoral(humeur: DayQuality, causes: [DifficultyCause], autres: String?) {
        psychologique.humeur = humeur
        psychologique.causes = causes
        psychologique.autres = autres
    }

    mutating func definirFatigue(_ fatiguee: Bool) { general.estFatiguee = fatiguee }

    /// Heures de coucher et de lever, en minutes depuis minuit (`nil` : non renseigne).
    mutating func definirSommeil(coucherMinutes: Int?, leverMinutes: Int?) {
        general.coucherMinutes = coucherMinutes
        general.leverMinutes = leverMinutes
    }

    mutating func definirGratitude(_ texte: String?) { psychologique.gratitude = texte }

    // MARK: - Mode de vie

    /// Au repos, le champ de precision est masque : on n'en garde pas le texte (`updateContextState`, Android).
    mutating func definirContexte(activite: PhysicalActivity, detail: String?, medicamentPris: Bool, medicaments: String?,
                                  repasMatin: String?, repasMidi: String?, repasSoir: String?) {
        contexte = EtatContexte(activite: activite, detailActivite: activite.name == PhysicalActivity.repos.name ? nil : detail,
                                medicamentPris: medicamentPris, medicaments: medicaments,
                                repasMatin: repasMatin, repasMidi: repasMidi, repasSoir: repasSoir)
    }

    // MARK: - Mesures

    mutating func definirMesures(_ mesures: MesuresCorporelles) { self.mesures = mesures }
}
