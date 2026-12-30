import Foundation
import Shared

/// Carte du corps (`BodyPainMapView`, Android) : la geometrie des zones, dans le meme **espace de conception fixe**
/// de 280 x 430. Pure et testable : l'ecran ne fait que la dessiner a l'echelle et relayer les touchers.
enum CarteCorps {
    static let largeur: Double = 280
    static let hauteur: Double = 430

    /// Une ellipse de l'espace de conception (`oval`, Android).
    struct Ovale: Equatable {
        let cx: Double, cy: Double, rx: Double, ry: Double
        func contient(_ x: Double, _ y: Double) -> Bool {
            let dx = (x - cx) / rx, dy = (y - cy) / ry
            return dx * dx + dy * dy <= 1
        }
        func elargi(deLargeur marge: Double) -> Ovale { Ovale(cx: cx, cy: cy, rx: rx + marge, ry: ry) }
    }

    /// Une zone : ou elle est (face ou dos), son dessin, et sa surface de toucher (`touchPaths`), elargie pour les zones
    /// etroites (bras, cuisses) afin d'avoir une cible confortable sans changer le dessin.
    struct Zone {
        let zone: PainZone
        let dos: Bool
        let formes: [Ovale]
        let formesTactiles: [Ovale]

        func toucheContient(_ x: Double, _ y: Double) -> Bool { formesTactiles.contains { $0.contient(x, y) } }
    }

    private static let margeTactile = 8.0

    /// Dans l'ordre d'Android : c'est l'ordre de recherche du toucher et celui de l'exploration VoiceOver.
    static let zones: [Zone] = [
        Zone(zone: .tete, dos: false, formes: [Ovale(cx: 140, cy: 52, rx: 26, ry: 27)]),
        Zone(zone: .seins, dos: false, formes: [Ovale(cx: 140, cy: 116, rx: 30, ry: 22)]),
        Zone(zone: .bras, dos: false, formes: [Ovale(cx: 90, cy: 150, rx: 13, ry: 42), Ovale(cx: 190, cy: 150, rx: 13, ry: 42)], elargir: true),
        Zone(zone: .abdomen, dos: false, formes: [Ovale(cx: 140, cy: 172, rx: 28, ry: 22)]),
        Zone(zone: .bassin, dos: false, formes: [Ovale(cx: 140, cy: 222, rx: 40, ry: 24)]),
        Zone(zone: .cuisses, dos: false, formes: [Ovale(cx: 124, cy: 285, rx: 15, ry: 46), Ovale(cx: 156, cy: 285, rx: 15, ry: 46)], elargir: true),
        Zone(zone: .hautDos, dos: true, formes: [Ovale(cx: 140, cy: 120, rx: 32, ry: 26)]),
        Zone(zone: .lombaires, dos: true, formes: [Ovale(cx: 140, cy: 184, rx: 32, ry: 22)]),
        Zone(zone: .jambes, dos: true, formes: [Ovale(cx: 124, cy: 330, rx: 14, ry: 52), Ovale(cx: 156, cy: 330, rx: 14, ry: 52)]),
    ]

    static func zones(dos: Bool) -> [Zone] { zones.filter { $0.dos == dos } }

    /// La zone touchee en (x, y), dans l'espace de conception, sur la face ou le dos affiche.
    static func zone(enX x: Double, y: Double, dos: Bool) -> PainZone? {
        zones(dos: dos).first { $0.toucheContient(x, y) }?.zone
    }

    /// Echelle de chaleur : pale (1) -> rouge profond (10), couleurs d'Android.
    static let chaleur: [UInt32] = [0xFCE9C0, 0xFADCA6, 0xF7C97F, 0xF3B15A, 0xEF9A44, 0xEA8340, 0xE4703F, 0xDB5638, 0xD03E30, 0xC62D2A]

    static func couleurChaleur(niveau: Int) -> UInt32 { chaleur[min(max(niveau, 1), 10) - 1] }

    /// Phrase lue par VoiceOver pour une zone.
    static func descriptionAccessible(zone: PainZone, niveau: Int) -> String {
        let nom = zone.libelle ?? zone.name
        return niveau > 0 ? "\(nom), douleur niveau \(niveau) sur 10" : "\(nom), aucune douleur"
    }
}

private extension CarteCorps.Zone {
    init(zone: PainZone, dos: Bool, formes: [CarteCorps.Ovale], elargir: Bool = false) {
        self.init(zone: zone, dos: dos, formes: formes,
                  formesTactiles: elargir ? formes.map { $0.elargi(deLargeur: 8) } : formes)
    }
}
