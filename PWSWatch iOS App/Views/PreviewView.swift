//
//  PreviewView.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import SwiftUI
// Removed: import PWSWatchShared - now using local versions

struct PreviewView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    @StateObject private var weatherService = WeatherService()
    @State private var selectedLocationIndex = 0
    @State private var weatherData: WeatherData?
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if configManager.locations.isEmpty {
                    ContentUnavailableView(
                        "No Locations Configured",
                        systemImage: "location.slash",
                        description: Text("Add a location in the Locations tab to see weather data preview")
                    )
                } else {
                    locationPicker
                    
                    if isLoading {
                        ProgressView("Loading weather data...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let errorMessage = errorMessage {
                        ContentUnavailableView(
                            "Error Loading Weather",
                            systemImage: "exclamationmark.triangle",
                            description: Text(errorMessage)
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let weatherData = weatherData {
                        weatherDataView(weatherData)
                    } else {
                        Button("Load Weather Data") {
                            loadWeatherData()
                        }
                        .buttonStyle(.borderedProminent)
                        
                        Spacer()
                    }
                }
            }
            .padding()
            .navigationTitle("Weather Preview")
            .refreshable {
                if !configManager.locations.isEmpty {
                    loadWeatherData()
                }
            }
        }
        .onChange(of: selectedLocationIndex) { _, _ in
            weatherData = nil
            errorMessage = nil
        }
    }
    
    private var locationPicker: some View {
        Picker("Location", selection: $selectedLocationIndex) {
            ForEach(0..<configManager.locations.count, id: \.self) { index in
                Text(configManager.locations[index].name)
                    .tag(index)
            }
        }
        .pickerStyle(.segmented)
    }
    
    private func weatherDataView(_ data: WeatherData) -> some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                if let temp = data.temperature {
                    WeatherCard(title: "Temperature", value: "\(Int(temp))°F", icon: "thermometer")
                }
                
                if let humidity = data.humidity {
                    WeatherCard(title: "Humidity", value: "\(Int(humidity))%", icon: "humidity")
                }
                
                if let pressure = data.pressure {
                    WeatherCard(title: "Pressure", value: String(format: "%.2f in", pressure), icon: "barometer")
                }
                
                if let windSpeed = data.windSpeed {
                    WeatherCard(title: "Wind Speed", value: String(format: "%.1f mph", windSpeed), icon: "wind")
                }
                
                if let rainRate = data.rainRate {
                    WeatherCard(title: "Rain Rate", value: String(format: "%.2f in/hr", rainRate), icon: "cloud.rain")
                }
                
                if let dailyRain = data.dailyRain {
                    WeatherCard(title: "Daily Rain", value: String(format: "%.2f in", dailyRain), icon: "cloud.heavyrain")
                }
                
                if let uvIndex = data.uvIndex {
                    WeatherCard(title: "UV Index", value: String(format: "%.1f", uvIndex), icon: "sun.max")
                }
                
                if let solarRadiation = data.solarRadiation {
                    WeatherCard(title: "Solar Radiation", value: String(format: "%.0f W/m²", solarRadiation), icon: "sun.max.fill")
                }
            }
            .padding()
        }
    }
    
    private func loadWeatherData() {
        guard selectedLocationIndex < configManager.locations.count else { return }
        
        isLoading = true
        errorMessage = nil
        
        let configLocation = configManager.locations[selectedLocationIndex]
        let location = configLocation.toLegacyLocation()
        
        weatherService.fetchWeatherData(for: location) { result in
            DispatchQueue.main.async {
                isLoading = false
                
                switch result {
                case .success(let data):
                    weatherData = data
                    errorMessage = nil
                case .failure(let error):
                    weatherData = nil
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

struct WeatherCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    PreviewView()
}