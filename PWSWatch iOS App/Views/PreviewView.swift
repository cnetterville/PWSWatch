//
//  PreviewView.swift
//  PWSWatch iOS App
//

import SwiftUI

struct PreviewView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    @State private var selectedLocationIndex = 0
    @State private var weatherData: WeatherData?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                if configManager.locations.isEmpty {
                    ContentUnavailableView(
                        "No Locations Configured",
                        systemImage: "location.slash",
                        description: Text("Add a location in the Locations tab to see weather data preview")
                    )
                } else {
                    locationPicker

                    if let data = weatherData {
                        timestampRow(data.timestamp)
                    }

                    ZStack(alignment: .top) {
                        if let data = weatherData {
                            weatherDataView(data)
                        } else if isLoading {
                            ProgressView("Loading weather data...")
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if let error = errorMessage {
                            ContentUnavailableView(
                                "Error Loading Weather",
                                systemImage: "exclamationmark.triangle",
                                description: Text(error)
                            )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            Spacer()
                        }

                        // Error banner shown over stale data instead of replacing it
                        if weatherData != nil, let error = errorMessage {
                            errorBanner(error)
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("Weather Preview")
            .refreshable {
                if !configManager.locations.isEmpty {
                    await loadWeatherData()
                }
            }
        }
        .onAppear {
            Task { await loadWeatherData() }
        }
        .onChange(of: selectedLocationIndex) { _, _ in
            errorMessage = nil
            Task { await loadWeatherData() }
        }
    }

    // MARK: - Location Picker

    private var locationPicker: some View {
        Group {
            if configManager.locations.count <= 2 {
                Picker("Location", selection: $selectedLocationIndex) {
                    ForEach(0..<configManager.locations.count, id: \.self) { index in
                        Text(configManager.locations[index].name).tag(index)
                    }
                }
                .pickerStyle(.segmented)
            } else {
                Picker("Location", selection: $selectedLocationIndex) {
                    ForEach(0..<configManager.locations.count, id: \.self) { index in
                        Text(configManager.locations[index].name).tag(index)
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Timestamp

    private func timestampRow(_ timestamp: Date) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            HStack {
                Image(systemName: "clock")
                    .font(.caption2)
                Text(formattedAge(of: timestamp))
                    .font(.caption)
            }
            .foregroundStyle(isStale(timestamp) ? Color.orange : Color.secondary)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    // MARK: - Weather Grid

    private func weatherDataView(_ data: WeatherData) -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                if let temp = data.temperature {
                    WeatherCard(title: "Temperature", value: "\(Int(temp))°F",
                                icon: "thermometer", iconColor: tempColor(temp))
                }
                if let feelsLike = data.feelsLike {
                    WeatherCard(title: "Feels Like", value: "\(Int(feelsLike))°F",
                                icon: "thermometer.medium", iconColor: tempColor(feelsLike))
                }
                if let humidity = data.humidity {
                    WeatherCard(title: "Humidity", value: "\(Int(humidity))%",
                                icon: "humidity", iconColor: .blue)
                }
                if let dewPoint = data.dewPoint {
                    WeatherCard(title: "Dew Point", value: "\(Int(dewPoint))°F",
                                icon: "thermometer.and.liquid.waves", iconColor: .teal)
                }
                if let pressure = data.pressure {
                    WeatherCard(title: "Pressure", value: String(format: "%.2f in", pressure),
                                icon: "barometer", iconColor: .purple)
                }
                if let windSpeed = data.windSpeed {
                    WeatherCard(title: "Wind Speed", value: String(format: "%.1f mph", windSpeed),
                                icon: "wind", iconColor: .cyan)
                }
                if let windGust = data.windGust {
                    WeatherCard(title: "Wind Gust", value: String(format: "%.1f mph", windGust),
                                icon: "wind", iconColor: windGust > 25 ? .orange : .cyan)
                }
                if let uvIndex = data.uvIndex {
                    WeatherCard(title: "UV Index", value: String(format: "%.1f", uvIndex),
                                icon: "sun.max.fill", iconColor: uvColor(uvIndex))
                }
                if let solarRadiation = data.solarRadiation {
                    WeatherCard(title: "Solar", value: String(format: "%.0f W/m²", solarRadiation),
                                icon: "sparkles", iconColor: .yellow)
                }
                if let rainRate = data.rainRate {
                    WeatherCard(title: "Rain Rate", value: String(format: "%.2f in/hr", rainRate),
                                icon: "cloud.rain.fill", iconColor: rainRate > 0 ? .blue : .secondary)
                }
                if let dailyRain = data.dailyRain {
                    WeatherCard(title: "Daily Rain", value: String(format: "%.2f in", dailyRain),
                                icon: "drop.fill", iconColor: .cyan)
                }
                if let indoorTemp = data.indoorTemperature {
                    WeatherCard(title: "Indoor Temp", value: "\(Int(indoorTemp))°F",
                                icon: "house.fill", iconColor: .orange)
                }
                if let indoorHumidity = data.indoorHumidity {
                    WeatherCard(title: "Indoor RH", value: "\(Int(indoorHumidity))%",
                                icon: "humidity", iconColor: .mint)
                }
            }
            .padding()
        }
    }

    // MARK: - Error Banner

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.caption)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
        .padding(.top, 4)
    }

    // MARK: - Helpers

    private func tempColor(_ temp: Double) -> Color {
        switch temp {
        case ..<40:   return .blue
        case 40..<60: return .cyan
        case 60..<75: return .green
        case 75..<90: return .orange
        default:      return .red
        }
    }

    private func uvColor(_ uv: Double) -> Color {
        switch uv {
        case ..<3:   return .green
        case 3..<6:  return .yellow
        case 6..<8:  return .orange
        case 8..<11: return .red
        default:     return .purple
        }
    }

    private func isStale(_ timestamp: Date) -> Bool {
        Date().timeIntervalSince(timestamp) > 1200
    }

    private func formattedAge(of timestamp: Date) -> String {
        let minutes = Int(Date().timeIntervalSince(timestamp) / 60)
        switch minutes {
        case ..<1:  return "Updated just now"
        case 1:     return "Updated 1 min ago"
        case ..<60: return "Updated \(minutes) min ago"
        default:    return "Updated \(minutes / 60)h ago"
        }
    }

    // MARK: - Network

    private func loadWeatherData() async {
        guard selectedLocationIndex < configManager.locations.count else { return }

        isLoading = true
        errorMessage = nil

        let location = configManager.locations[selectedLocationIndex].toLegacyLocation()

        do {
            let data = try await WeatherService.shared.fetchWeatherData(for: location)
            isLoading = false
            weatherData = data
            errorMessage = nil
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            // weatherData intentionally preserved to keep stale reading visible
        }
    }
}

// MARK: - Weather Card

struct WeatherCard: View {
    let title: String
    let value: String
    let icon: String
    var iconColor: Color = .blue

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(iconColor)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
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
