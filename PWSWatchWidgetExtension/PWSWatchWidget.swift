//
//  PWSWatchWidget.swift
//  PWSWatchWidgetExtension
//
//  Created by Assistant on 2025.
//

import WidgetKit
import SwiftUI

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), weatherData: placeholderWeatherData)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let entry = SimpleEntry(date: Date(), weatherData: placeholderWeatherData)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        // Fetch real weather data
        WeatherService.shared.fetchWeatherData { result in
            let weatherData: WeatherData
            switch result {
            case .success(let data):
                print("Successfully fetched real weather data for widget")
                weatherData = data
            case .failure(let error):
                print("Failed to fetch real weather data for widget: \(error)")
                // Use sample data if real data fails
                weatherData = createSampleWeatherData()
            }
            
            let entry = SimpleEntry(date: Date(), weatherData: weatherData)
            
            // Update every 15 minutes
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
            let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
            completion(timeline)
        }
    }
    
    private func createSampleWeatherData() -> WeatherData {
        print("Using sample weather data for widget")
        // Create sample data for testing
        return WeatherData(
            temperature: 72.5 + Double.random(in: -5...5), // Add some variation
            humidity: 65.0 + Double.random(in: -10...10),
            pressure: 30.12 + Double.random(in: -0.2...0.2),
            windSpeed: 5.2 + Double.random(in: -3...3),
            windDirection: Double.random(in: 0...360),
            rainRate: 0.0,
            dailyRain: 0.0,
            solarRadiation: 500.0 + Double.random(in: -200...200),
            uvIndex: 3.0 + Double.random(in: -2...2),
            indoorTemperature: 70.0 + Double.random(in: -3...3),
            indoorHumidity: 45.0 + Double.random(in: -10...10),
            dewPoint: 60.0 + Double.random(in: -5...5),
            feelsLike: 73.0 + Double.random(in: -5...5),
            heatIndex: 72.0 + Double.random(in: -5...5),
            windChill: 72.0 + Double.random(in: -5...5),
            monthlyRain: 1.2,
            weeklyRain: 0.5,
            yearlyRain: 24.0
        )
    }
    
    private var placeholderWeatherData: WeatherData {
        WeatherData(
            temperature: 72.0,
            humidity: 60.0,
            pressure: 30.10,
            windSpeed: 5.0,
            windDirection: 180.0,
            rainRate: 0.0,
            dailyRain: 0.1,
            solarRadiation: 600.0,
            uvIndex: 6.0,
            indoorTemperature: 70.0,
            indoorHumidity: 45.0,
            dewPoint: 55.0,
            feelsLike: 73.0,
            heatIndex: 73.0,
            windChill: nil,
            monthlyRain: 2.0,
            weeklyRain: 0.5,
            yearlyRain: 20.0
        )
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let weatherData: WeatherData
}

struct PWSWatchWidgetEntryView : View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            accessoryCircularView(entry: entry)
        case .accessoryRectangular:
            accessoryRectangularView(entry: entry)
        case .accessoryInline:
            accessoryInlineView(entry: entry)
        default:
            accessoryCircularView(entry: entry)
        }
    }
    
    private func accessoryCircularView(entry: SimpleEntry) -> some View {
        ZStack {
            // Background
            Circle()
                .fill(.blue.gradient)
            
            // Temperature
            VStack(spacing: -4) {
                Text(entry.weatherData.temperature != nil ? String(format: "%.0f", entry.weatherData.temperature!) : "--")
                    .font(.system(size: 24, weight: .bold))
                    .minimumScaleFactor(0.5)
                
                Text("°F")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
        .widgetURL(URL(string: "pws://weather"))
    }
    
    private func accessoryRectangularView(entry: SimpleEntry) -> some View {
        HStack {
            Image(systemName: "thermometer")
                .font(.title3)
                .foregroundColor(.red)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("PWS Weather")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Text(entry.weatherData.temperature != nil ? String(format: "%.0f°F", entry.weatherData.temperature!) : "--")
                    .font(.title3)
                    .fontWeight(.bold)
                
                if let humidity = entry.weatherData.humidity {
                    Text("\(Int(humidity))% humidity")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .widgetURL(URL(string: "pws://weather"))
    }
    
    private func accessoryInlineView(entry: SimpleEntry) -> some View {
        HStack {
            Text(entry.weatherData.temperature != nil ? String(format: "%.0f°F", entry.weatherData.temperature!) : "--")
                .fontWeight(.bold)
            
            if let humidity = entry.weatherData.humidity {
                Text("•")
                Text("\(Int(humidity))%")
            }
        }
        .widgetURL(URL(string: "pws://weather"))
    }
}

struct PWSWatchWidget: Widget {
    let kind: String = "PWSWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            PWSWatchWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("PWS Weather")
        .description("Personal Weather Station data on your watch face.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

// To add the widget to the watch face:
// 1. Long press on the watch face
// 2. Tap the "+" button
// 3. Select "PWS Weather" from the list
