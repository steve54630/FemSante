import UIKit

/// Dessine le `DocumentRecap` en PDF A4 (`MedicalReportPdfGenerator`, Android) : meme mise en page, sobre et clinique
/// (noir sur blanc), avec le bandeau bleu et la vague orange en pied de page. Aucune dependance, aucun reseau :
/// le fichier n'est partage que si la personne le decide.
/// Les points sont ceux d'Android (A4 = 595 x 842, a 72 dpi) pour que les deux PDF se ressemblent.
struct GenerateurPdfRecap {

    func generer(_ document: DocumentRecap) -> Data {
        let rendu = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: Mise.largeur, height: Mise.hauteur),
                                          format: formatPdf(document))
        return rendu.pdfData { contexte in
            let page = Redacteur(contexte: contexte, piedDePage: document.piedDePage)
            page.texte(document.titre, Styles.titre)
            page.espace(4)
            page.texte(document.periode, Styles.sousTitre)
            page.texte(document.genereLe, Styles.sousTitre)
            page.espace(16)
            for section in document.sections {
                page.section(section.titre)
                for champ in section.champs {
                    page.champ(champ.libelle, champ.valeur)
                    if champ.courbe.count >= 3 { page.courbe(champ.courbe) }
                }
                page.espace(14)
            }
            if let journal = document.journal {
                page.section(journal.titre)
                if let vide = journal.texteVide { page.paragraphe(vide, Styles.valeur) }
                for jour in journal.jours { page.jour(jour) }
            }
        }
    }

    private func formatPdf(_ document: DocumentRecap) -> UIGraphicsPDFRendererFormat {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: document.titre, kCGPDFContextCreator as String: "FemSanté"]
        return format
    }

    // MARK: - Mise en page (points d'Android)

    private enum Mise {
        static let largeur: CGFloat = 595, hauteur: CGFloat = 842
        static let margeGauche: CGFloat = 48, margeHaute: CGFloat = 60
        /// Marge basse large : garde le contenu au-dessus du bandeau et de la vague.
        static let margeBasse: CGFloat = 72
        static let bandeau: CGFloat = 34
        static let largeurContenu = largeur - 2 * margeGauche
        static let largeurLibelle: CGFloat = 220
        static let ligne: CGFloat = 18, ligneNote: CGFloat = 15
    }

    private enum Styles {
        static let gris = UIColor(white: 90 / 255, alpha: 1)
        static let titre: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 22), .foregroundColor: UIColor.black]
        static let sousTitre: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: gris]
        static let section: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 14), .foregroundColor: UIColor.black]
        static let libelle: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: gris]
        static let valeur: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.black]
        static let note: [NSAttributedString.Key: Any] = [.font: UIFont.italicSystemFont(ofSize: 10), .foregroundColor: UIColor(white: 70 / 255, alpha: 1)]
        static let pied: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 10), .foregroundColor: UIColor.white]
        static let bleu = UIColor(red: 0, green: 0x85 / 255, blue: 0xAC / 255, alpha: 1)     // blue_app
        static let orange = UIColor(red: 0xEE / 255, green: 0x9E / 255, blue: 0x3D / 255, alpha: 1) // orange_app
        static let filet = UIColor(white: 200 / 255, alpha: 1)
    }

    /// Curseur de dessin : depose le texte de haut en bas et ouvre une page des que la place manque.
    private final class Redacteur {
        private let contexte: UIGraphicsPDFRendererContext
        private let piedDePage: String
        private var y: CGFloat = 0

        init(contexte: UIGraphicsPDFRendererContext, piedDePage: String) {
            self.contexte = contexte
            self.piedDePage = piedDePage
            nouvellePage()
        }

        private func nouvellePage() {
            contexte.beginPage()
            y = Mise.margeHaute
            dessinerBandeau()
        }

        /// Bandeau de marque : bande bleue, vague orange (comme l'app) et signature, sur chaque page.
        private func dessinerBandeau() {
            let haut = Mise.hauteur - Mise.bandeau
            let vague = UIBezierPath()
            vague.move(to: CGPoint(x: 300, y: haut))
            vague.addCurve(to: CGPoint(x: 470, y: haut - 27), controlPoint1: CGPoint(x: 380, y: haut), controlPoint2: CGPoint(x: 405, y: haut - 27))
            vague.addCurve(to: CGPoint(x: Mise.largeur, y: haut - 19), controlPoint1: CGPoint(x: 520, y: haut - 27), controlPoint2: CGPoint(x: 545, y: haut - 13))
            vague.addLine(to: CGPoint(x: Mise.largeur, y: haut))
            vague.close()
            Styles.orange.setFill(); vague.fill()
            Styles.bleu.setFill()
            UIRectFill(CGRect(x: 0, y: haut, width: Mise.largeur, height: Mise.bandeau))
            // Les coordonnees Android donnent la ligne de base ; UIKit place le haut du texte.
            dessiner(piedDePage, Styles.pied, x: Mise.margeGauche, ligneDeBase: Mise.hauteur - 13)
        }

        func assurerPlace(_ besoin: CGFloat) {
            if y + besoin > Mise.hauteur - Mise.margeBasse { nouvellePage() }
        }

        func espace(_ hauteur: CGFloat) { y += hauteur }

        /// Ecrit une ligne dont la ligne de base est a `ligneDeBase` (comme `Canvas.drawText`).
        private func dessiner(_ texte: String, _ style: [NSAttributedString.Key: Any], x: CGFloat, ligneDeBase: CGFloat) {
            let police = style[.font] as? UIFont ?? .systemFont(ofSize: 11)
            (texte as NSString).draw(at: CGPoint(x: x, y: ligneDeBase - police.ascender), withAttributes: style)
        }

        private func mesure(_ texte: String, _ style: [NSAttributedString.Key: Any]) -> CGFloat {
            (texte as NSString).size(withAttributes: style).width
        }

        func texte(_ valeur: String, _ style: [NSAttributedString.Key: Any]) {
            assurerPlace(Mise.ligne)
            dessiner(valeur, style, x: Mise.margeGauche, ligneDeBase: y)
            y += Mise.ligne
        }

        func texteIndente(_ valeur: String, _ style: [NSAttributedString.Key: Any], retrait: CGFloat) {
            assurerPlace(Mise.ligneNote)
            dessiner(valeur, style, x: Mise.margeGauche + retrait, ligneDeBase: y)
            y += Mise.ligneNote
        }

        func section(_ titre: String) {
            assurerPlace(Mise.ligne + 18)
            espace(2)
            dessiner(titre, Styles.section, x: Mise.margeGauche, ligneDeBase: y)
            y += 6
            Styles.filet.setStroke()
            let filet = UIBezierPath()
            filet.lineWidth = 0.8
            filet.move(to: CGPoint(x: Mise.margeGauche, y: y))
            filet.addLine(to: CGPoint(x: Mise.margeGauche + Mise.largeurContenu, y: y))
            filet.stroke()
            y += 14
        }

        /// Libelle (gris) puis valeur (noir) sur la meme ligne ; la valeur passe a la ligne si elle est longue.
        func champ(_ libelle: String, _ valeur: String) {
            let lignes = couper(valeur, Styles.valeur, largeur: Mise.largeurContenu - Mise.largeurLibelle)
            assurerPlace(max(Mise.ligne, CGFloat(lignes.count) * Mise.ligne))
            dessiner("\(libelle) : ", Styles.libelle, x: Mise.margeGauche, ligneDeBase: y)
            for (i, ligne) in lignes.enumerated() {
                if i > 0 { assurerPlace(Mise.ligne) }
                dessiner(ligne, Styles.valeur, x: Mise.margeGauche + Mise.largeurLibelle, ligneDeBase: y)
                y += Mise.ligne
            }
        }

        func paragraphe(_ texte: String, _ style: [NSAttributedString.Key: Any]) {
            for ligne in couper(texte, style, largeur: Mise.largeurContenu) {
                assurerPlace(Mise.ligne)
                dessiner(ligne, style, x: Mise.margeGauche, ligneDeBase: y)
                y += Mise.ligne
            }
        }

        /// Une ligne par jour, gardee solidaire de ses details (transit, notes).
        func jour(_ jour: DocumentRecap.Jour) {
            let details = jour.details.flatMap { couper($0, Styles.note, largeur: Mise.largeurContenu - 16) }
            assurerPlace(Mise.ligne + CGFloat(details.count) * Mise.ligneNote + 6)
            texte(jour.titre, Styles.valeur)
            for ligne in details { texteIndente(ligne, Styles.note, retrait: 16) }
            espace(6)
        }

        /// Petite courbe d'une mesure : ligne bleue, points aux extremites, repere de base gris clair.
        func courbe(_ valeurs: [Double]) {
            let hauteur: CGFloat = 46
            assurerPlace(hauteur + Mise.ligne + 6)
            let gauche = Mise.margeGauche + 8, droite = Mise.margeGauche + Mise.largeurContenu
            let haut = y, bas = y + hauteur
            var mini = valeurs.min() ?? 0, maxi = valeurs.max() ?? 0
            if mini == maxi { mini -= 1; maxi += 1 } // serie plate : on aere l'echelle
            func x(_ i: Int) -> CGFloat { gauche + (droite - gauche) * CGFloat(i) / CGFloat(valeurs.count - 1) }
            func yPour(_ v: Double) -> CGFloat { bas - CGFloat((v - mini) / (maxi - mini)) * (bas - haut) }

            let repere = UIBezierPath()
            repere.lineWidth = 0.6
            repere.move(to: CGPoint(x: gauche, y: bas)); repere.addLine(to: CGPoint(x: droite, y: bas))
            UIColor(white: 220 / 255, alpha: 1).setStroke(); repere.stroke()

            let trace = UIBezierPath()
            trace.lineWidth = 1.4; trace.lineCapStyle = .round; trace.lineJoinStyle = .round
            for (i, v) in valeurs.enumerated() {
                let p = CGPoint(x: x(i), y: yPour(v))
                i == 0 ? trace.move(to: p) : trace.addLine(to: p)
            }
            Styles.bleu.setStroke(); trace.stroke()
            Styles.bleu.setFill()
            for i in [0, valeurs.count - 1] {
                UIBezierPath(arcCenter: CGPoint(x: x(i), y: yPour(valeurs[i])), radius: 2.5, startAngle: 0, endAngle: .pi * 2, clockwise: true).fill()
            }
            y = bas + Mise.ligne + 6
        }

        /// Retour a la ligne mesure mot a mot (comme `wrapLines`, Android).
        func couper(_ texte: String, _ style: [NSAttributedString.Key: Any], largeur: CGFloat) -> [String] {
            var lignes: [String] = []
            var courante = ""
            for mot in texte.split(separator: " ", omittingEmptySubsequences: false).map(String.init) {
                let candidate = courante.isEmpty ? mot : "\(courante) \(mot)"
                if mesure(candidate, style) <= largeur {
                    courante = candidate
                } else {
                    if !courante.isEmpty { lignes.append(courante) }
                    courante = mot
                }
            }
            if !courante.isEmpty { lignes.append(courante) }
            return lignes
        }
    }
}
