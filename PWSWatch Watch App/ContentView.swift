import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: WeatherViewModel
    @State private var currentIndex: Int = 0
    
    var body: some View {
        GeometryReader { _ in
            TabView(selection: $currentIndex) {
                ForEach(LocationManager.shared.availableLocations.indices, id: \.self) { index in
                    WeatherStationView(index: index)
                        .tag(index)
                }
            }
            .tabViewStyle(.page)
        }
        .onChange(of: currentIndex) { oldValue, newValue in
            guard newValue != oldValue else { return }
            print("ContentView: User swiped to index \(newValue)")
            LocationManager.shared.selectedLocationIndex = newValue
        }
        .onAppear {
            print("ContentView: Appeared, loading weather data")
            currentIndex = LocationManager.shared.selectedLocationIndex
            viewModel.loadWeatherData()
        }
    }
}

// MARK: - Weather Station View

struct WeatherStationView: View {
    let index: Int
    @EnvironmentObject private var viewModel: WeatherViewModel
    @State private var localWeatherData: WeatherData?
    @State private var isLoadingLocal = false
    @State private var localError: String?
    
    private var location: Location {
        LocationManager.shared.availableLocations[safe: index] ?? Location(
            name: "Default",
            apiKey: "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d",
            applicationKey: "F82C021251403B115F393CE6FD04C895",
            macAddress: "A0:A3:B3:7B:28:8B"
        )
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if isLoadingLocal && localWeatherData == nil {
                    loadingView
                } else if let weatherData = localWeatherData {
                    WeatherView(weatherData: weatherData)
                        .refreshable {
                            await refreshData()
                        }
                } else {
                    noDataView
                }
                
                // Show error banner if there is one (but don't hide weather data)
                if let errorMessage = localError, localWeatherData != nil {
                    errorBanner(errorMessage)
                }
            }
            .navigationTitle(location.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await refreshData() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(isLoadingLocal)
                }
            }
        }
        .onAppear {
            print("WeatherStationView: Appeared for \(location.name)")
            
            // Load cached data immediately
            localWeatherData = viewModel.weatherData(for: location)
            localError = viewModel.error(for: location)
            
            // Fetch fresh data if none cached or if data is stale
            if localWeatherData == nil || shouldRefreshData() {
                print("WeatherStationView: Loading data for \(location.name)")
                isLoadingLocal = true
                viewModel.fetchWeatherData(for: location)
                
                // Set timeout for loading state
                DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
                    isLoadingLocal = false
                }
            }
        }
        .onReceive(viewModel.$weatherDataCache) { cache in
            // Update local data when cache changes
            if let newData = cache[location.macAddress] {
                print("WeatherStationView: Received data update for \(location.name)")
                localWeatherData = newData
                isLoadingLocal = false
            }
        }
        .onReceive(viewModel.$errorCache) { errorCache in
            // Update local error when error cache changes
            localError = errorCache[location.macAddress]
            if localError != nil {
                isLoadingLocal = false
            }
        }
    }
    
    private func shouldRefreshData() -> Bool {
        guard let data = localWeatherData else { return true }
        // Refresh if data is older than 5 minutes
        let dataAge = Date().timeIntervalSince(data.timestamp)
        return dataAge > 300
    }
    
    private func refreshData() async {
        isLoadingLocal = true
        localError = nil
        viewModel.fetchWeatherData(for: location)
        // onReceive clears isLoadingLocal on success/error; this caps the spinner
        try? await Task.sleep(for: .seconds(8))
        isLoadingLocal = false
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Loading Weather")
                .font(.headline)
            
            Text(location.name)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
    
    private var noDataView: some View {
        VStack(spacing: 16) {
            Image(systemName: "cloud.bolt")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No Weather Data")
                .font(.headline)
            
            if let errorMessage = localError {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Button("Retry") {
                isLoadingLocal = true
                localError = nil
                viewModel.fetchWeatherData(for: location)
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
    
    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.caption)
            
            Text(message)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(8)
        .background(Color.orange.opacity(0.2))
        .cornerRadius(8)
        .padding(.horizontal)
    }
}

// MARK: - Extensions

extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    ContentView()
        .environmentObject(WeatherViewModel())
}