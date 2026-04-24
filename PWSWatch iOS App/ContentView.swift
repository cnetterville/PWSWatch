//
//  ContentView.swift
//  PWSWatch iOS App
//
//

import SwiftUI

struct ContentView: View {
    @StateObject private var configManager = ConfigurationManager.shared

    var body: some View {
        TabView {
            LocationConfigView()
                .tabItem { Label("Stations", systemImage: "antenna.radiowaves.left.and.right") }
            PreviewView()
                .tabItem { Label("Weather", systemImage: "cloud.sun.fill") }
        }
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