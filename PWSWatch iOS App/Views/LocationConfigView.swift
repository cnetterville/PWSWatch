//
//  LocationConfigView.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import SwiftUI
import WatchConnectivity

struct LocationConfigView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    @StateObject private var watchConnectivity = WatchConnectivityManager.shared
    @State private var showingAddLocation = false
    @State private var lastSyncTime: Date?
    @State private var isSyncing = false
    
    var body: some View {
        NavigationView {
            List {
                // Watch Sync Section
                Section {
                    WatchSyncStatusView(
                        lastSyncTime: lastSyncTime,
                        isSyncing: isSyncing,
                        onSyncTapped: syncToWatch
                    )
                }
                
                Section("Configured Locations") {
                    ForEach(configManager.locations) { location in
                        LocationRowView(location: location)
                    }
                    .onDelete(perform: deleteLocations)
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
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .sheet(isPresented: $showingAddLocation) {
                AddLocationView()
            }
            .onAppear {
                loadLastSyncTime()
            }
        }
    }
    
    private func deleteLocations(offsets: IndexSet) {
        configManager.removeLocations(at: offsets)
        // Auto-sync after deleting locations
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            syncToWatch()
        }
    }
    
    private func syncToWatch() {
        guard !isSyncing else { return }
        
        isSyncing = true
        
        // Send current locations to watch
        watchConnectivity.sendLocationsToWatch(configManager.locations)
        
        // Send selected location index
        let selectedIndex = configManager.getSelectedLocationIndex()
        watchConnectivity.sendSelectedLocationIndex(selectedIndex)
        
        // Update last sync time
        lastSyncTime = Date()
        UserDefaults.standard.set(lastSyncTime, forKey: "LastWatchSyncTime")
        
        // Stop syncing indicator after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            isSyncing = false
        }
        
        print("iOS: Manual sync to Watch initiated")
    }
    
    private func loadLastSyncTime() {
        lastSyncTime = UserDefaults.standard.object(forKey: "LastWatchSyncTime") as? Date
    }
}

// MARK: - Watch Sync Status View

struct WatchSyncStatusView: View {
    let lastSyncTime: Date?
    let isSyncing: Bool
    let onSyncTapped: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                Image(systemName: "applewatch")
                    .foregroundColor(.blue)
                Text("Apple Watch")
                    .font(.headline)
                Spacer()
            }
            
            // Status and Sync Button
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Circle()
                            .fill(watchStatusColor)
                            .frame(width: 8, height: 8)
                        Text(watchStatusText)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    if let lastSync = lastSyncTime {
                        Text("Last sync: \(formatSyncTime(lastSync))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Never synced")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Sync Button
                Button(action: onSyncTapped) {
                    HStack {
                        if isSyncing {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text("Sync")
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(isSyncing ? Color.gray : Color.blue)
                    .cornerRadius(8)
                }
                .disabled(isSyncing)
            }
        }
        .padding(.vertical, 8)
    }
    
    private var watchStatusColor: Color {
        if WCSession.default.isPaired {
            if WCSession.default.isReachable {
                return .green
            } else {
                return .orange
            }
        } else {
            return .red
        }
    }
    
    private var watchStatusText: String {
        if !WCSession.isSupported() {
            return "Not supported"
        } else if !WCSession.default.isPaired {
            return "Not paired"
        } else if WCSession.default.isReachable {
            return "Connected"
        } else {
            return "Not reachable"
        }
    }
    
    private func formatSyncTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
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