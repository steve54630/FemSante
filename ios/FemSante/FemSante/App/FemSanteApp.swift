//
//  FemSanteApp.swift
//  FemSante
//
//  Created by Audrey Retournay on 29/12/2026.
//

import SwiftUI

@main
struct FemSanteApp: App {
    init() {
        Polices.enregistrer()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
