//
//  WeatherView.swift
//  PWSWatch Watch App
//

import SwiftUI

struct WeatherView: View {
    let weatherData: WeatherData
    var isCellularMode: Bool = false
    var onRefresh: (() -> Void)? = nil

    @AppStorage(UnitSystem.storageKey) private var unitSystemRaw: String = UnitSystem.imperial.rawValue

    private var unitSystem: UnitSystem {
        UnitSystem(rawValue: unitSystemRaw) ?? .imperial
    }

    private let columns = [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                // Status row: timestamp · cellular indicator · refresh button
                HStack {
                    TimelineView(.periodic(from: .now, by: 60)) { _ in
                        Text(formattedUpdateTime)
                            .font(.system(size: 10))
                            .foregroundStyle(isStale ? Color.orange : Color.secondary)
                    }
                    if isCellularMode {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 9))
                            .foregroundStyle(.orange)
                    }
                    Spacer()
                    if let refresh = onRefresh {
                        Button(action: refresh) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 2)

                temperatureHero

                LazyVGrid(columns: columns, spacing: 6) {
                    metricTiles
                }
                .padding(.horizontal, 2)
                .padding(.bottom, 6)
                .opacity(isStale ? 0.65 : 1.0)
            }
        }
    }

    // MARK: - Hero

    @ViewBuilder
    private var temperatureHero: some View {
        VStack(spacing: 3) {
            if let temp = weatherData.temperature {
                let (val, _) = UnitConverter.temperature(temp, system: unitSystem)
                Text("\(val)°")
                    .font(.system(size: 64, weight: .thin))
                    .foregroundStyle(tempColor(temp))
            }

            if let feelsLike = weatherData.feelsLike {
                let (val, unit) = UnitConverter.temperature(feelsLike, system: unitSystem)
                Text("Feels like \(val)\(unit)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Metric Tiles

    @ViewBuilder
    private var metricTiles: some View {
        // Outdoor conditions
        if let humidity = weatherData.humidity {
            WeatherMetricTile(
                icon: "humidity.fill", iconColor: .blue,
                value: "\(Int(humidity.rounded()))", unit: "%", label: "Humidity"
            )
        }
        if let windSpeed = weatherData.windSpeed {
            WindTile(speed: windSpeed, direction: weatherData.windDirection, unitSystem: unitSystem)
        }
        if let windGust = weatherData.windGust {
            let (val, unit) = UnitConverter.windSpeed(windGust, system: unitSystem)
            WeatherMetricTile(
                icon: "wind", iconColor: windGust > 25 ? .orange : .cyan,
                value: val, unit: unit, label: "Gust"
            )
        }
        if let pressure = weatherData.pressure {
            let (val, unit) = UnitConverter.pressure(pressure, system: unitSystem)
            WeatherMetricTile(
                icon: "gauge.with.needle", iconColor: .purple,
                value: val, unit: unit, label: "Pressure"
            )
        }
        if let dewPoint = weatherData.dewPoint {
            let (val, unit) = UnitConverter.temperature(dewPoint, system: unitSystem)
            WeatherMetricTile(
                icon: "thermometer.and.liquid.waves", iconColor: .teal,
                value: val, unit: unit, label: "Dew Point"
            )
        }

        // Sun
        if let uvIndex = weatherData.uvIndex {
            WeatherMetricTile(
                icon: "sun.max.fill", iconColor: uvColor(uvIndex),
                value: String(format: "%.1f", uvIndex), unit: "", label: "UV Index"
            )
        }
        if let solar = weatherData.solarRadiation {
            WeatherMetricTile(
                icon: "sparkles", iconColor: .yellow,
                value: "\(Int(solar.rounded()))", unit: "W/m²", label: "Solar"
            )
        }

        // Rain
        if let rainRate = weatherData.rainRate {
            let (val, unit) = UnitConverter.rainRate(rainRate, system: unitSystem)
            WeatherMetricTile(
                icon: "cloud.rain.fill", iconColor: rainRate > 0 ? .blue : .secondary,
                value: val, unit: unit, label: "Rain Rate"
            )
        }
        if let dailyRain = weatherData.dailyRain {
            let (val, unit) = UnitConverter.rain(dailyRain, system: unitSystem)
            WeatherMetricTile(
                icon: "drop.fill", iconColor: .cyan,
                value: val, unit: unit, label: "Daily Rain"
            )
        }
        if let hourlyRain = weatherData.rainLastHour {
            let (val, unit) = UnitConverter.rain(hourlyRain, system: unitSystem)
            WeatherMetricTile(
                icon: "drop.circle.fill", iconColor: .cyan,
                value: val, unit: unit, label: "Hourly Rain"
            )
        }

        // Indoor
        if let indoorTemp = weatherData.indoorTemperature {
            let (val, unit) = UnitConverter.temperature(indoorTemp, system: unitSystem)
            WeatherMetricTile(
                icon: "house.fill", iconColor: .orange,
                value: val, unit: unit, label: "Indoor"
            )
        }
        if let indoorHumidity = weatherData.indoorHumidity {
            WeatherMetricTile(
                icon: "humidity", iconColor: .mint,
                value: "\(Int(indoorHumidity.rounded()))", unit: "%", label: "Indoor RH"
            )
        }
    }

    // MARK: - Helpers

    private var isStale: Bool {
        Date().timeIntervalSince(weatherData.timestamp) > 1200
    }

    private func tempColor(_ temp: Double) -> Color {
        switch temp {
        case ..<40:    return .blue
        case 40..<60:  return .cyan
        case 60..<75:  return .green
        case 75..<90:  return .orange
        default:       return .red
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

    private var formattedUpdateTime: String {
        let minutes = Int(Date().timeIntervalSince(weatherData.timestamp) / 60)
        switch minutes {
        case ..<1:  return "Updated just now"
        case 1:     return "Updated 1 min ago"
        case ..<60: return "Updated \(minutes) min ago"
        default:    return "Updated \(minutes / 60)h ago"
        }
    }
}

// MARK: - Metric Tile

struct WeatherMetricTile: View {
    let icon: String
    let iconColor: Color
    let value: String
    let unit: String
    let label: String

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(iconColor)

            HStack(alignment: .lastTextBaseline, spacing: 1) {
                Text(value)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                        .minimumScaleFactor(0.8)
                        .lineLimit(1)
                }
            }

            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Wind Tile

struct WindTile: View {
    let speed: Double
    let direction: Double?
    var unitSystem: UnitSystem = .imperial

    private var convertedSpeed: (value: String, unit: String) {
        UnitConverter.windSpeed(speed, system: unitSystem)
    }

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            ZStack {
                if let dir = direction {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.cyan)
                        .rotationEffect(.degrees(dir))
                } else {
                    Image(systemName: "wind")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.cyan)
                }
            }

            HStack(alignment: .lastTextBaseline, spacing: 1) {
                Text(convertedSpeed.value)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                Text(convertedSpeed.unit)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }

            Text(direction.map { compassDirection($0) } ?? "Wind")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func compassDirection(_ degrees: Double) -> String {
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let index = Int((degrees + 22.5) / 45.0) % 8
        return "From \(directions[index])"
    }
}
