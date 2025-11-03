import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: WeatherViewModel
    @ObservedObject private var locationManager = LocationManager.shared
    
    var body: some View {
        TabView(selection: $locationManager.selectedLocationIndex) {
            ForEach(0..<locationManager.availableLocations.count, id: \.self) { index in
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
                    .navigationTitle(locationManager.availableLocations[index].name)
                    .navigationBarTitleDisplayMode(.inline)
                }
                .tag(index)
            }
        }
        .tabViewStyle(.page)
        .onAppear {
            print("ContentView: Appeared, loading weather data")
            viewModel.loadWeatherData()
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Loading Weather")
                .font(.headline)
            
            Text(locationManager.currentLocation.name)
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

#Preview {
    ContentView()
        .environmentObject(WeatherViewModel())
}