//
//  WeatherView.swift
//  PWSWatch Watch App
//
//  Created by Assistant on 2025.
//

import SwiftUI

struct WeatherView: View {
    let weatherData: WeatherData

    private let columns = [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                temperatureHero
                    .padding(.top, 4)

                LazyVGrid(columns: columns, spacing: 6) {
                    metricTiles
                }
                .padding(.horizontal, 2)

                Text(formattedUpdateTime)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .padding(.bottom, 6)
            }
        }
    }

    // MARK: - Hero

    @ViewBuilder
    private var temperatureHero: some View {
        VStack(spacing: 3) {
            HStack(alignment: .center, spacing: 6) {
                WeatherConditionIcon(weatherData: weatherData)
                    .font(.system(size: 26))

                if let temp = weatherData.temperature {
                    Text("\(Int(temp.rounded()))°")
                        .font(.system(size: 52, weight: .thin))
                }
            }

            if let feelsLike = weatherData.feelsLike {
                Text("Feels like \(Int(feelsLike.rounded()))°")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Metric Tiles

    @ViewBuilder
    private var metricTiles: some View {
        if let humidity = weatherData.humidity {
            WeatherMetricTile(
                icon: "humidity.fill", iconColor: .blue,
                value: "\(Int(humidity.rounded()))", unit: "%", label: "Humidity"
            )
        }

        if let windSpeed = weatherData.windSpeed {
            WindTile(speed: windSpeed, direction: weatherData.windDirection)
        }

        if let pressure = weatherData.pressure {
            WeatherMetricTile(
                icon: "gauge.with.needle", iconColor: .purple,
                value: String(format: "%.2f", pressure), unit: "in", label: "Pressure"
            )
        }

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

        if let dewPoint = weatherData.dewPoint {
            WeatherMetricTile(
                icon: "thermometer.and.liquid.waves", iconColor: .teal,
                value: "\(Int(dewPoint.rounded()))°", unit: "", label: "Dew Point"
            )
        }

        if let rainRate = weatherData.rainRate {
            WeatherMetricTile(
                icon: "cloud.rain.fill", iconColor: rainRate > 0 ? .blue : .secondary,
                value: String(format: "%.2f", rainRate), unit: "in/hr", label: "Rain Rate"
            )
        }

        if let dailyRain = weatherData.dailyRain {
            WeatherMetricTile(
                icon: "drop.fill", iconColor: .cyan,
                value: String(format: "%.2f", dailyRain), unit: "in", label: "Daily Rain"
            )
        }

        if let hourlyRain = weatherData.rainLastHour {
            WeatherMetricTile(
                icon: "drop.circle.fill", iconColor: .cyan,
                value: String(format: "%.2f", hourlyRain), unit: "in", label: "Hourly Rain"
            )
        }

        if let indoorTemp = weatherData.indoorTemperature {
            WeatherMetricTile(
                icon: "house.fill", iconColor: .orange,
                value: "\(Int(indoorTemp.rounded()))°", unit: "", label: "Indoor"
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

    private func uvColor(_ uv: Double) -> Color {
        switch uv {
        case ..<3:  return .green
        case 3..<6: return .yellow
        case 6..<8: return .orange
        case 8..<11: return .red
        default:    return .purple
        }
    }

    private var formattedUpdateTime: String {
        let timeSince = Date().timeIntervalSince(weatherData.timestamp)
        let minutes = Int(timeSince / 60)
        if minutes < 1 {
            return "Updated just now"
        } else if minutes == 1 {
            return "Updated 1 min ago"
        } else if minutes < 60 {
            return "Updated \(minutes) min ago"
        } else {
            let hours = minutes / 60
            return "Updated \(hours)h ago"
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
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.1))
        }
    }
}

// MARK: - Wind Tile

struct WindTile: View {
    let speed: Double
    let direction: Double?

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
                Text("\(Int(speed.rounded()))")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                Text("mph")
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
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.1))
        }
    }

    private func compassDirection(_ degrees: Double) -> String {
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let index = Int((degrees + 22.5) / 45.0) % 8
        return directions[index]
    }
}

// MARK: - Condition Icon

struct WeatherConditionIcon: View {
    let weatherData: WeatherData

    var body: some View {
        Group {
            if let rainRate = weatherData.rainRate, rainRate > 0 {
                Image(systemName: "cloud.rain.fill")
                    .foregroundColor(.blue)
            } else if let humidity = weatherData.humidity, humidity > 80 {
                Image(systemName: "cloud.fill")
                    .foregroundColor(.gray)
            } else if let solar = weatherData.solarRadiation, solar > 500 {
                Image(systemName: "sun.max.fill")
                    .foregroundColor(.yellow)
            } else if let uv = weatherData.uvIndex, uv > 7 {
                Image(systemName: "sun.max.fill")
                    .foregroundColor(.yellow)
            } else {
                Image(systemName: "cloud.sun.fill")
                    .foregroundColor(.orange)
            }
        }
    }
}
