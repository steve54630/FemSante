//
//  FemSanteApp.swift
//  FemSante
//
//  Created by Audrey Retournay on 29/12/2026.
//

import SwiftUI

@main
struct FemSanteApp: App {
    @State private var listeCourses = ListeCoursesStore()
    @State private var acces: AccesContenuStore
    @State private var session: SessionStore
    @State private var cycle: ServicesCycle

    init() {
        Polices.enregistrer()
        let acces = AccesContenuStore()
        _acces = State(initialValue: acces)
        let session = SessionStore(service: ConnexionRepository(), stockage: TrousseauSession(), acces: acces)
        _session = State(initialValue: session)
        _cycle = State(initialValue: ServicesCycle(session: session))
        #if DEBUG
        // Pour verifier l'ecran sans cliquer : `-listeDemo YES` pre-remplit la liste.
        if UserDefaults.standard.bool(forKey: "listeDemo") {
            let store = ListeCoursesStore()
            store.vider()
            store.ajouter("houmous_betteraves"); store.fixerNombre("houmous_betteraves", 2)
            store.ajouter("salade_ete"); store.ajouter("veloute_epinards_amandes")
            store.fixerCoche("Sel, poivre", true)
            _listeCourses = State(initialValue: store)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RacineView()
                .environment(listeCourses)
                .environment(acces)
                .environment(session)
                .environment(cycle)
        }
    }
}
