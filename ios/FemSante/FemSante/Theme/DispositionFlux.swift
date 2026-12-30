import SwiftUI

/// Retour a la ligne automatique des puces (`ChipGroup` cote Android).
struct DispositionFlux: Layout {
    var espacement: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        disposer(dans: proposal.width ?? .infinity, subviews: subviews).taille
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let resultat = disposer(dans: bounds.width, subviews: subviews)
        for (index, origine) in resultat.origines.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origine.x, y: bounds.minY + origine.y), proposal: .unspecified)
        }
    }

    private func disposer(dans largeur: CGFloat, subviews: Subviews) -> (taille: CGSize, origines: [CGPoint]) {
        var origines: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, hauteurLigne: CGFloat = 0, largeurMax: CGFloat = 0
        for sous in subviews {
            let t = sous.sizeThatFits(.unspecified)
            if x > 0, x + t.width > largeur { x = 0; y += hauteurLigne + 4; hauteurLigne = 0 }
            origines.append(CGPoint(x: x, y: y))
            x += t.width + espacement
            hauteurLigne = max(hauteurLigne, t.height)
            largeurMax = max(largeurMax, x - espacement)
        }
        return (CGSize(width: largeurMax, height: y + hauteurLigne), origines)
    }
}
