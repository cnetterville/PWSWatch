import SwiftUI

struct ContentView: View {
    @ObservedObject private var viewModel = WeatherViewModel()
    @ObservedObject private var locationManager = LocationManager.shared
    
    var body: some View {
        NavigationView {
            VStack {
                if viewModel.isLoading && viewModel.weatherData == nil {
                    loadingView
                } else if let weatherData = viewModel.weatherData {
                    WeatherView(weatherData: weatherData)
                        .refreshable {
                            viewModel.refreshData()
                        }
                } else {
                    noDataView
                }
                
                // Show error message if there is one, but don't hide weather data
                if viewModel.errorMessage != nil {
                    errorMessage
                        .padding(.bottom, 8)
                }
            }
            .navigationTitle(locationManager.currentLocation.name)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.loadWeatherData()
            }
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            VStack(spacing: 4) {
                Text("Loading Weather Data")
                    .font(.headline)
                
                Text("Pull down to refresh or check your connection")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            // Add a timeout indicator and manual retry button
            if viewModel.isLoading {
                Button("Retry") {
                    viewModel.refreshData()
                }
                .buttonStyle(.bordered)
                .padding(.top, 8)
            }
        }
        .padding()
    }
    
    private var noDataView: some View {
        VStack(spacing: 16) {
            Image(systemName: "cloud.slash")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            VStack(spacing: 4) {
                Text("No Weather Data")
                    .font(.headline)
                
                Text("Unable to load weather information")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Button("Retry") {
                viewModel.refreshData()
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
    
    @ViewBuilder
    private var errorMessage: some View {
        if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    
                    Text("Connection Issue")
                        .font(.caption.bold())
                }
                
                Text(errorMessage)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                Button("Retry") {
                    viewModel.refreshData()
                }
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            .padding(12)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(12)
            .padding(.horizontal)
        }
    }
}

#Preview {
    ContentView()
}