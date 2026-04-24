//
//  LocationConfigView.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import SwiftUI

struct LocationConfigView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    @StateObject private var watchConnectivity = WatchConnectivityManager.shared
    @State private var showingAddLocation = false

    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(configManager.locations) { location in
                        LocationRowView(location: location)
                    }
                    .onDelete(perform: { configManager.removeLocations(at: $0) })
                } header: {
                    Text("Configured Locations")
                } footer: {
                    TimelineView(.periodic(from: .now, by: 60)) { _ in
                        if let t = watchConnectivity.lastSyncTime {
                            Label("Synced to Watch \(t.formatted(.relative(presentation: .named)))", systemImage: "applewatch")
                                .font(.caption)
                        }
                    }
                }

                Section {
                    Button(action: { showingAddLocation = true }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.blue)
                            Text("Add Location")
                        }
                    }
                }
            }
            .navigationTitle("Locations")
            .sheet(isPresented: $showingAddLocation) {
                AddLocationView()
            }
        }
    }
}


struct LocationRowView: View {
    let location: ConfigurableLocation
    @State private var showingEdit = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(location.name)
                    .font(.headline)
                Spacer()
                Button("Edit") {
                    showingEdit = true
                }
                .font(.caption)
                .foregroundColor(.blue)
            }
            
            Text("MAC: \(location.macAddress)")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text("API Key: \(String(location.apiKey.prefix(8)))...")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
        .sheet(isPresented: $showingEdit) {
            EditLocationView(location: location)
        }
    }
}

#Preview {
    LocationConfigView()
}