import SwiftUI
import Shared

/// Les ellipses d'une zone, dessinees a l'echelle de la vue (espace de conception 280 x 430 d'Android).
private struct FormeZone: Shape {
    let ovales: [CarteCorps.Ovale]
    func path(in rect: CGRect) -> Path {
        let e = rect.width / CarteCorps.largeur
        var p = Path()
        for o in ovales { p.addEllipse(in: CGRect(x: (o.cx - o.rx) * e, y: (o.cy - o.ry) * e, width: 2 * o.rx * e, height: 2 * o.ry * e)) }
        return p
    }
}

/// La silhouette (`buildSilhouette`, Android) : tete, cou, torse, bras inclines de 8 degres, bassin, jambes.
private struct Silhouette: Shape {
    func path(in rect: CGRect) -> Path {
        let e = rect.width / CarteCorps.largeur
        func arrondi(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, rayon: Double, rotation: (angle: Double, px: Double, py: Double)? = nil) -> Path {
            var p = Path(roundedRect: CGRect(x: x1 * e, y: y1 * e, width: (x2 - x1) * e, height: (y2 - y1) * e), cornerRadius: rayon * e)
            if let r = rotation {
                let t = CGAffineTransform(translationX: r.px * e, y: r.py * e).rotated(by: r.angle * .pi / 180).translatedBy(x: -r.px * e, y: -r.py * e)
                p = p.applying(t)
            }
            return p
        }
        var p = Path()
        p.addEllipse(in: CGRect(x: (140 - 26) * e, y: (52 - 26) * e, width: 52 * e, height: 52 * e))
        p.addPath(Path(CGRect(x: 131 * e, y: 76 * e, width: 18 * e, height: 12 * e)))
        p.addPath(arrondi(104, 86, 176, 236, rayon: 30))
        p.addPath(arrondi(82, 94, 100, 214, rayon: 9, rotation: (8, 91, 98)))
        p.addPath(arrondi(180, 94, 198, 214, rayon: 9, rotation: (-8, 189, 98)))
        p.addEllipse(in: CGRect(x: (140 - 46) * e, y: (238 - 28) * e, width: 92 * e, height: 56 * e))
        p.addPath(arrondi(110, 232, 137, 397, rayon: 13))
        p.addPath(arrondi(143, 232, 170, 397, rayon: 13))
        return p
    }
}

/// Carte du corps (`BodyPainMapView`, Android) : silhouette de face ou de dos dont chaque zone se colore selon son
/// intensite (1 a 10). On touche une zone pour la selectionner ; chaque zone est un element VoiceOver.
struct CarteCorpsView: View {
    let douleurs: [(zone: PainZone, niveau: Int)]
    let dos: Bool
    let zoneSelectionnee: PainZone?
    let onToucher: (PainZone) -> Void

    private func niveau(_ zone: PainZone) -> Int { douleurs.first { $0.zone.name == zone.name }?.niveau ?? 0 }

    var body: some View {
        GeometryReader { geo in
            let e = geo.size.width / CarteCorps.largeur
            ZStack(alignment: .topLeading) {
                Silhouette().fill(Color(hex: 0xEBE5DB))
                Silhouette().stroke(Color(hex: 0xD6CDBE), lineWidth: 1.5 * e)
                ForEach(CarteCorps.zones(dos: dos), id: \.zone.name) { z in
                    let n = niveau(z.zone)
                    ZStack {
                        if n > 0 {
                            FormeZone(ovales: z.formes).fill(Color(hex: CarteCorps.couleurChaleur(niveau: n)))
                        } else {
                            FormeZone(ovales: z.formes).fill(Color(hex: 0xE3DACB))
                            FormeZone(ovales: z.formes).stroke(Color(hex: 0xCDC3B2), lineWidth: e)
                        }
                        if z.zone.name == zoneSelectionnee?.name {
                            FormeZone(ovales: z.formes)
                                .stroke(Color(hex: 0x3A3A3A), style: StrokeStyle(lineWidth: 2.5 * e, dash: [6 * e, 4 * e]))
                        }
                    }
                    .contentShape(FormeZone(ovales: z.formesTactiles))
                    .onTapGesture { onToucher(z.zone) }
                    .accessibilityElement()
                    .accessibilityLabel(CarteCorps.descriptionAccessible(zone: z.zone, niveau: n))
                    .accessibilityAddTraits(z.zone.name == zoneSelectionnee?.name ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { onToucher(z.zone) }
                }
            }
            .frame(width: geo.size.width, height: geo.size.width * CarteCorps.hauteur / CarteCorps.largeur, alignment: .topLeading)
        }
        .aspectRatio(CarteCorps.largeur / CarteCorps.hauteur, contentMode: .fit)
        .frame(maxWidth: 320) // une silhouette de 280 x 430 ne doit pas devenir geante sur une grande largeur
        .frame(maxWidth: .infinity)
    }
}
