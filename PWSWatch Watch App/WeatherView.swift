//
//  WeatherView.swift
//  PWSWatch Watch App
//
//  Created by Assistant on 2025.
//

import SwiftUI

struct WeatherView: View {
    let weatherData: WeatherData  // Using the simpler WeatherData model
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Main temperature display with condition icon
                HStack(alignment: .center, spacing: 8) {
                    // Condition icon based on weather data
                    WeatherConditionIcon(weatherData: weatherData)
                        .frame(width: 30, height: 30)
                    
                    // Temperature
                    if let temperature = weatherData.temperature {
                        Text("\(Int(temperature))°")
                            .font(.system(size: 48, weight: .light))
                            .foregroundColor(.primary)
                    }
                }
                .padding(.top, 8)
                
                // Update time
                Text(formattedUpdateTime)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                // Additional weather metrics in a list format
                VStack(spacing: 8) {
                    // Outdoor metrics
                    if let humidity = weatherData.humidity {
                        WeatherMetricRow(
                            title: "Humidity",
                            value: "\(Int(humidity))",
                            unit: "%"
                        )
                    }
                    
                    if let pressure = weatherData.pressure {
                        WeatherMetricRow(
                            title: "Pressure",
                            value: String(format: "%.2f", pressure),
                            unit: "in"
                        )
                    }
                    
                    if let windSpeed = weatherData.windSpeed {
                        WeatherMetricRow(
                            title: "Wind",
                            value: "\(Int(windSpeed))",
                            unit: "mph"
                        )
                    }
                    
                    if let uvIndex = weatherData.uvIndex {
                        WeatherMetricRow(
                            title: "UV Index",
                            value: "\(Int(uvIndex))",
                            unit: ""
                        )
                    }
                    
                    // Rain data - show when available
                    if let rainRate = weatherData.rainRate {
                        WeatherMetricRow(
                            title: "Rain Rate",
                            value: String(format: "%.2f", rainRate),
                            unit: "in/hr"
                        )
                    }
                    
                    if let dailyRain = weatherData.dailyRain {
                        WeatherMetricRow(
                            title: "Daily Rain",
                            value: String(format: "%.2f", dailyRain),
                            unit: "in"
                        )
                    }
                    
                    if let hourlyRain = weatherData.rainLastHour {
                        WeatherMetricRow(
                            title: "Hourly Rain",
                            value: String(format: "%.2f", hourlyRain),
                            unit: "in"
                        )
                    }
                    
                    if let solar = weatherData.solarRadiation {
                        WeatherMetricRow(
                            title: "Solar",
                            value: "\(Int(solar))",
                            unit: "W/m²"
                        )
                    }
                    
                    // Indoor metrics
                    if let indoorTemp = weatherData.indoorTemperature {
                        WeatherMetricRow(
                            title: "Indoor",
                            value: "\(Int(indoorTemp))",
                            unit: "°"
                        )
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }
    
    private var formattedUpdateTime: String {
        let timeSince = Date().timeIntervalSince(weatherData.timestamp)
        let minutes = Int(timeSince / 60)
        
        if minutes < 1 {
            return "Updated just now"
        } else if minutes == 1 {
            return "Updated 1 minute ago"
        } else if minutes < 60 {
            return "Updated \(minutes) minutes ago"
        } else {
            let hours = minutes / 60
            if hours == 1 {
                return "Updated 1 hour ago"
            } else {
                return "Updated \(hours) hours ago"
            }
        }
    }
}

struct WeatherMetricRow: View {
    let title: String
    let value: String
    let unit: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            HStack(alignment: .bottom, spacing: 2) {
                Text(value)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(value == "N/A" ? .secondary : .primary)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal)
    }
}

struct WeatherConditionIcon: View {
    let weatherData: WeatherData
    
    var body: some View {
        Group {
            if let rainRate = weatherData.rainRate, rainRate > 0 {
                // It's raining
                Image(systemName: "cloud.rain.fill")
                    .foregroundColor(.blue)
            } else if let humidity = weatherData.humidity, humidity > 80 {
                // High humidity, likely cloudy
                Image(systemName: "cloud.fill")
                    .foregroundColor(.gray)
            } else if let solarRadiation = weatherData.solarRadiation, solarRadiation > 500 {
                // Sunny (high solar radiation)
                Image(systemName: "sun.max.fill")
                    .foregroundColor(.yellow)
            } else if let uvIndex = weatherData.uvIndex, uvIndex > 7 {
                // Sunny (high UV index)
                Image(systemName: "sun.max.fill")
                    .foregroundColor(.yellow)
            } else {
                // Default to partly cloudy
                Image(systemName: "cloud.sun.fill")
                    .foregroundColor(.orange)
            }
        }
    }
}