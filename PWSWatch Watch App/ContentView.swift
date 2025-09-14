import SwiftUI
import WatchKit

struct ContentView: View {
    @StateObject private var viewModel = WeatherViewModel()
    @StateObject private var locationManager = LocationManager.shared
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack {
                    // Connectivity status - only show when relevant
                    if locationManager.isCellularMode || locationManager.isSyncingWithiOS {
                        ConnectivityStatusView(locationManager: locationManager)
                    }
                    
                    if viewModel.isLoading {
                        ProgressView("Loading weather...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                    } else if let weatherData = viewModel.weatherData {
                        WeatherView(weatherData: weatherData)
                    } else {
                        Text("No weather data available")
                            .foregroundColor(.secondary)
                            .padding()
                    }
                    
                    // Show error message if there is one
                    if let errorMessage = viewModel.errorMessage {
                        Text("Error: \(errorMessage)")
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                            .multilineTextAlignment(.center)
                    }
                    
                    // Show last update time
                    if let lastUpdate = viewModel.lastUpdateTime {
                        Text("Updated: \(formatDate(lastUpdate))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                    }
                    
                    // Show location cache info if in cellular mode
                    if locationManager.isCellularMode {
                        CellularModeInfoView(lastSync: locationManager.lastSuccessfulSync)
                    }
                }
            }
            .navigationTitle(locationManager.currentLocation.name)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: viewModel.previousLocation) {
                        Image(systemName: "chevron.left")
                    }
                    .disabled(viewModel.isLoading || viewModel.locationCount <= 1)
                }
                
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // Manual sync button - only show when not in cellular mode
                    if !locationManager.isCellularMode {
                        Button(action: {
                            locationManager.forceSyncWithiOS()
                            WKInterfaceDevice.current().play(.click)
                        }) {
                            Image(systemName: locationManager.isSyncingWithiOS ? "arrow.triangle.2.circlepath" : "square.and.arrow.down")
                        }
                        .disabled(locationManager.isSyncingWithiOS)
                    }
                    
                    // Weather refresh button
                    Button(action: {
                        viewModel.refreshData()
                        WKInterfaceDevice.current().play(.click)
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(viewModel.isLoading)
                    
                    Button(action: viewModel.nextLocation) {
                        Image(systemName: "chevron.right")
                    }
                    .disabled(viewModel.isLoading || viewModel.locationCount <= 1)
                }
            }
            .onAppear {
                viewModel.loadWeatherData()
            }
            .refreshable {
                await withCheckedContinuation { continuation in
                    viewModel.refreshData()
                    // Only try to sync if not in cellular mode
                    if !locationManager.isCellularMode {
                        locationManager.forceSyncWithiOS()
                    }
                    
                    // Give it a moment to complete
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        continuation.resume()
                    }
                }
            }
            // React to location changes when they do come from iOS
            .onChange(of: locationManager.availableLocations) { _, _ in
                viewModel.loadWeatherData()
            }
            .onChange(of: locationManager.currentLocation.name) { _, _ in
                viewModel.loadWeatherData()
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Connectivity Status View

struct ConnectivityStatusView: View {
    @ObservedObject var locationManager: LocationManager
    
    var body: some View {
        HStack {
            // Status icon
            Group {
                if locationManager.isCellularMode {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .foregroundColor(.orange)
                } else if locationManager.isSyncingWithiOS {
                    ProgressView()
                        .scaleEffect(0.7)
                } else {
                    Image(systemName: "checkmark.circle")
                        .foregroundColor(.green)
                }
            }
            
            // Status text
            Text(locationManager.connectivityStatus)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .animation(.easeInOut(duration: 0.3), value: locationManager.isCellularMode)
        .animation(.easeInOut(duration: 0.3), value: locationManager.isSyncingWithiOS)
    }
}

// MARK: - Cellular Mode Info View

struct CellularModeInfoView: View {
    let lastSync: Date?
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Image(systemName: "info.circle")
                    .foregroundColor(.orange)
                Text("Using cached locations")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text("Sync locations from iPhone app when needed")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            if let lastSync = lastSync {
                Text("Last sync: \(formatSyncTime(lastSync))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(8)
        .padding(.horizontal)
    }
    
    private func formatSyncTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    ContentView()
}