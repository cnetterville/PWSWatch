import SwiftUI
import WatchKit

struct ContentView: View {
    @StateObject private var viewModel = WeatherViewModel()
    @StateObject private var locationManager = LocationManager.shared
    
    var body: some View {
        NavigationStack {
            mainContent
                .navigationTitle(locationManager.currentLocation.name)
                .toolbar { toolbarContent }
                .setupViewModifiers()
        }
    }
    
    // MARK: - Main Content
    
    @ViewBuilder
    private var mainContent: some View {
        ScrollView {
            LazyVStack {
                locationIndicator
                connectivityStatus
                weatherContent
                errorMessage
                lastUpdateInfo
                cellularModeInfo
            }
        }
    }
    
    // MARK: - Content Components
    
    @ViewBuilder
    private var locationIndicator: some View {
        if locationManager.availableLocations.count > 1 {
            HStack {
                Text("\(locationManager.selectedLocationIndex + 1) of \(locationManager.availableLocations.count)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: "hand.point.left.fill")
                        .font(.caption2)
                        .foregroundColor(.orange)
                    Text("Swipe to change")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 4)
        }
    }
    
    @ViewBuilder
    private var connectivityStatus: some View {
        if locationManager.isCellularMode || locationManager.isSyncingWithiOS {
            ConnectivityStatusView(locationManager: locationManager)
        }
    }
    
    @ViewBuilder
    private var weatherContent: some View {
        if viewModel.isLoading {
            loadingView
        } else if let weatherData = viewModel.weatherData {
            WeatherView(weatherData: weatherData)
        } else {
            emptyStateView
        }
    }
    
    @ViewBuilder
    private var loadingView: some View {
        VStack(spacing: 8) {
            ProgressView()
                .scaleEffect(0.8)
            Text("Loading weather...")
                .font(.caption)
                .foregroundColor(.secondary)
            Text(locationManager.currentLocation.name)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
    
    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "cloud.slash")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            
            Text("No weather data available")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Pull down to refresh or check your connection")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Refresh Now") {
                viewModel.refreshData()
                WKInterfaceDevice.current().play(.click)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    @ViewBuilder
    private var errorMessage: some View {
        if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 8) {
                Text("⚠️ Error")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.red)
                
                Text(errorMessage)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Button("Retry") {
                    viewModel.refreshData()
                    WKInterfaceDevice.current().play(.click)
                }
                .font(.caption)
                .buttonStyle(.bordered)
            }
            .padding()
            .background(Color.red.opacity(0.1))
            .cornerRadius(8)
            .padding(.horizontal)
        }
    }
    
    @ViewBuilder
    private var lastUpdateInfo: some View {
        if let lastUpdate = viewModel.lastUpdateTime {
            HStack {
                Circle()
                    .fill(dataFreshnessColor(lastUpdate))
                    .frame(width: 6, height: 6)
                
                Text("Updated: \(formatDate(lastUpdate))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
        }
    }
    
    @ViewBuilder
    private var cellularModeInfo: some View {
        if locationManager.isCellularMode {
            CellularModeInfoView(lastSync: locationManager.lastSuccessfulSync)
        }
    }
    
    // MARK: - Toolbar
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: {
                viewModel.refreshData()
                WKInterfaceDevice.current().play(.click)
            }) {
                Image(systemName: viewModel.isLoading ? "arrow.clockwise" : "arrow.clockwise")
                    .foregroundColor(viewModel.needsUpdate ? .orange : .accentColor)
                    .rotationEffect(.degrees(viewModel.isLoading ? 360 : 0))
                    .animation(viewModel.isLoading ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: viewModel.isLoading)
            }
            .disabled(viewModel.isLoading)
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func dataFreshnessColor(_ date: Date) -> Color {
        let timeSince = Date().timeIntervalSince(date)
        if timeSince < 5 * 60 { return .green }      // Fresh (< 5 min)
        else if timeSince < 15 * 60 { return .yellow } // Getting old (< 15 min)
        else { return .red }                            // Stale (> 15 min)
    }
}

// MARK: - View Modifiers Extension

extension View {
    @ViewBuilder
    func setupViewModifiers() -> some View {
        self
            .onAppear {
                let viewModel = WeatherViewModel()
                viewModel.loadWeatherData()
            }
            .refreshable {
                await handleRefresh()
            }
            .onChange(of: LocationManager.shared.availableLocations) { _, _ in
                let viewModel = WeatherViewModel()
                viewModel.loadWeatherData()
            }
            .onChange(of: LocationManager.shared.currentLocation.name) { _, _ in
                let viewModel = WeatherViewModel()
                viewModel.loadWeatherData()
            }
            .setupGestures()
    }
    
    @ViewBuilder
    func setupGestures() -> some View {
        let locationManager = LocationManager.shared
        
        self.gesture(
            DragGesture()
                .onEnded { value in
                    if abs(value.translation.height) < 50 && locationManager.availableLocations.count > 1 {
                        if value.translation.width > 50 {
                            // Swipe right - previous location
                            let viewModel = WeatherViewModel()
                            viewModel.previousLocation()
                            WKInterfaceDevice.current().play(.directionUp)
                        } else if value.translation.width < -50 {
                            // Swipe left - next location  
                            let viewModel = WeatherViewModel()
                            viewModel.nextLocation()
                            WKInterfaceDevice.current().play(.directionDown)
                        }
                    }
                }
        )
    }
    
    private func handleRefresh() async {
        await withCheckedContinuation { continuation in
            WKInterfaceDevice.current().play(.start)
            
            let viewModel = WeatherViewModel()
            let locationManager = LocationManager.shared
            
            viewModel.refreshData()
            
            if !locationManager.isCellularMode {
                locationManager.forceSyncWithiOS()
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                WKInterfaceDevice.current().play(.success)
                continuation.resume()
            }
        }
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