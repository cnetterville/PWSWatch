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
                if viewModel.isLoading && viewModel.weatherData == nil {
                    loadingView
                } else if let weatherData = viewModel.weatherData {
                    WeatherView(weatherData: weatherData)
                } else {
                    noDataView
                }
                
                // Show error banner if there is one (but don't hide weather data)
                if let errorMessage = viewModel.errorMessage, viewModel.weatherData != nil {
                    errorBanner(errorMessage)
                }
            }
            .navigationTitle(location.name)
            .navigationBarTitleDisplayMode(.inline)
        }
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
            
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Button("Retry") {
                viewModel.refreshData()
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