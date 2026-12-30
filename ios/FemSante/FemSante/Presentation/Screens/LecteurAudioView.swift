import SwiftUI

/// Lecteur audio (`activity_audio.xml`) : titre, vignette casque, gros controles toujours visibles.
struct LecteurAudioView: View {
    let titre: String
    let lecteur: LecteurMedia
    @State private var glisse: Double?

    var body: some View {
        VStack(spacing: 0) {
            Text(titre).font(Police.texte(24, gras: true, relativeTo: .title)).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity).padding(.top, 24).accessibilityAddTraits(.isHeader)

            RoundedRectangle(cornerRadius: 18).fill(Color.jourMoyen)
                .frame(width: 180, height: 180)
                .overlay(Image(systemName: "headphones").font(.system(size: 72)).foregroundStyle(Color.orangeApp))
                .padding(.top, 40).accessibilityHidden(true)

            VStack(spacing: 4) {
                Slider(value: Binding(get: { glisse ?? lecteur.temps }, set: { glisse = $0 }),
                       in: 0...max(lecteur.duree, 1)) { enCours in
                    if !enCours, let cible = glisse { lecteur.aller(a: cible); glisse = nil }
                }
                .tint(Color.orangeApp)
                .accessibilityLabel("Position dans l'audio")
                HStack {
                    Text(horloge(glisse ?? lecteur.temps)); Spacer(); Text(horloge(lecteur.duree))
                }
                .font(Police.texte(13)).foregroundStyle(.secondary)
            }
            .padding(.top, 40).padding(.horizontal, Espacement.l)

            HStack(spacing: 40) {
                bouton("gobackward.15", "Reculer de 15 secondes") { lecteur.sauter(de: -15) }
                bouton(lecteur.enLecture ? "pause.circle.fill" : "play.circle.fill",
                       lecteur.enLecture ? "Pause" : "Lecture", taille: 64) { lecteur.basculer() }
                bouton("goforward.15", "Avancer de 15 secondes") { lecteur.sauter(de: 15) }
            }
            .padding(.top, Espacement.l)
            Spacer(minLength: 0)
        }
        .padding(Espacement.l)
    }

    private func bouton(_ icone: String, _ libelle: String, taille: CGFloat = 34, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icone).font(.system(size: taille)).foregroundStyle(Color.bleuApp)
                .frame(minWidth: 48, minHeight: 48)
        }
        .accessibilityLabel(libelle)
    }

    private func horloge(_ secondes: Double) -> String {
        guard secondes.isFinite, secondes >= 0 else { return "0:00" }
        let total = Int(secondes)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
