//
//  ContentView.swift
//  PWSWatch iOS App
//
//

import SwiftUI

struct ContentView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    
    var body: some View {
        NavigationView {
            LocationConfigView()
        }
        .navigationTitle("PWSWatch")
        .onAppear {
            // Ensure ConfigurationManager is initialized and syncs with Watch
            if !configManager.locations.isEmpty {
                // Trigger sync by adding and removing a temporary location
                let tempLocation = ConfigurableLocation(
                    name: "SyncTest",
                    apiKey: "temp",
                    applicationKey: "temp",
                    macAddress: "temp"
                )
                configManager.addLocation(tempLocation)
                if let lastIndex = configManager.locations.lastIndex(where: { $0.name == "SyncTest" }) {
                    configManager.removeLocations(at: IndexSet(integer: lastIndex))
                }
            }
        }
    }
}

#Preview {
    ContentView()
}