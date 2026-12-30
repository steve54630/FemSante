import Foundation

protocol FichesNaturoSource {
    func fiches() -> [FicheNaturo]
}

protocol PlantesSource {
    func plantes() -> [Plante]
}
