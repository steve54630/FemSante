import Foundation
import Shared

/// **Seul point d'appel** du recap medical Kotlin (`MedicalReportBuilder`, `MedicalReportFormatter`,
/// `MedicalReportText` de `:shared`) : l'agregation et chaque phrase du PDF viennent du meme code qu'Android.
/// Ici on ne fait que convertir les donnees lues en base vers les types Kotlin, et le resultat vers du Swift.
struct RecapMedicalKotlin {

    /// Premier jour de la periode (`today.minusMonths(n)`, Android).
    func debut(_ periode: PeriodeRecap, fin: JourCalendaire) -> JourCalendaire {
        JourCalendaire(jourEpoch: MedicalReportText.shared.periodStart(toDay: fin.jourEpoch, months: Int32(periode.mois)))
    }

    func document(donnees: DonneesRecap, profil: ProfilCycle, du debut: JourCalendaire, au fin: JourCalendaire,
                  detail: DetailRecap, aujourdhui: JourCalendaire) -> DocumentRecap {
        let rapport = MedicalReportBuilder.shared.build(
            fromDay: debut.jourEpoch, toDay: fin.jourEpoch,
            entries: donnees.journees.map(Self.entree),
            cycleDays: donnees.cycle.map { ReportCycleDayInput(epochDay: $0.jour.jourEpoch, isPeriod: $0.estRegles) },
            profile: profil.versKotlin
        )
        let formate = MedicalReportFormatter.shared.format(
            report: rapport, format: detail == .journal ? .summaryAndJournal : .summaryOnly, todayEpochDay: aujourdhui.jourEpoch
        )
        return DocumentRecap(formate)
    }

    private static func entree(_ j: JourneeJournal) -> ReportDayInput {
        let m = j.mesures
        return ReportDayInput(
            epochDay: j.jour.jourEpoch,
            painLevel: j.general.map { KotlinInt(int: Int32($0.douleur)) },
            zones: j.symptomes?.zones ?? [],
            nausea: j.symptomes?.nausees ?? false,
            constipation: j.symptomes?.constipation ?? false,
            diarrhea: j.symptomes?.diarrhee ?? false,
            bristolType: j.symptomes.flatMap { $0.bristol == .nonRenseigne ? nil : KotlinInt(int: Int32($0.bristol.numero)) },
            medicationTaken: j.contexte?.medicamentPris ?? false,
            notes: j.symptomes?.autres,
            bedTimeMinutes: j.general?.coucherMinutes.map { KotlinInt(int: Int32($0)) },
            wakeTimeMinutes: j.general?.leverMinutes.map { KotlinInt(int: Int32($0)) },
            measures: m.map {
                ReportMeasures(weightKg: $0.poidsKg.map(KotlinDouble.init(value:)), waistCm: $0.tailleCm.map(KotlinDouble.init(value:)),
                               hipsCm: $0.hanchesCm.map(KotlinDouble.init(value:)), thighsCm: $0.cuissesCm.map(KotlinDouble.init(value:)),
                               chestCm: $0.poitrineCm.map(KotlinDouble.init(value:)), armsCm: $0.brasCm.map(KotlinDouble.init(value:)))
            }
        )
    }
}

private extension ProfilCycle {
    var versKotlin: CycleProfile {
        switch self {
        case .regulier: .regulier
        case .irregulier: .irregulier
        case .absentOuPilule: .absentOuPilule
        }
    }
}

private extension DocumentRecap {
    init(_ d: ReportDocument) {
        self.init(
            titre: d.title, periode: d.periodLine, genereLe: d.generatedLine,
            sections: d.sections.map { s in
                Section(titre: s.title, champs: s.fields.map { Champ(libelle: $0.label, valeur: $0.value, courbe: $0.chartPoints.map(\.doubleValue)) })
            },
            journal: d.journal.map { j in
                Journal(titre: j.title, texteVide: j.emptyText, jours: j.days.map { Jour(titre: $0.headline, details: $0.details) })
            },
            piedDePage: d.footer
        )
    }
}
