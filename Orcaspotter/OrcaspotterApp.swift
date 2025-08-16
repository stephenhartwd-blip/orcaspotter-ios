//
//  OrcaspotterApp.swift
//  Orcaspotter
//
//  Created by Stephen Hart on 2025-08-15.
//

import SwiftUI

@main
struct OrcaspotterApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
