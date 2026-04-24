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
            if !configManager.locations.isEmpty {
                WatchConnectivityManager.shared.sendLocationsToWatch(configManager.locations)
            }
        }
    }
}

#Preview {
    ContentView()
}