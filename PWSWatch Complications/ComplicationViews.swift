//
//  ComplicationViews.swift
//  PWSWatch Complications
//

import SwiftUI
import WidgetKit

// MARK: - Entry View (routes to the right layout per family)

struct WeatherComplicationEntryView: View {
    var entry: WeatherEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            CircularComplicationView(entry: entry)
        case .accessoryRectangular:
            RectangularComplicationView(entry: entry)
        case .accessoryInline:
            InlineComplicationView(entry: entry)
        case .accessoryCorner:
            CornerComplicationView(entry: entry)
        default:
            CircularComplicationView(entry: entry)
        }
    }
}

// MARK: - Circular
// Circular ring (gauge) with humidity as fill fraction; temp + icon inside.

struct CircularComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        Gauge(value: (entry.humidity ?? 0) / 100.0) {
            VStack(spacing: 1) {
                Image(systemName: entry.iconName)
                    .font(.system(size: 10, weight: .semibold))
                if let temp = entry.temperature {
                    Text("\(Int(temp))°")
                        .font(.system(size: 15, weight: .bold))
                } else {
                    Text("--")
                        .font(.system(size: 15, weight: .bold))
                }
            }
        }
        .gaugeStyle(.accessoryCircular)
        .containerBackground(.clear, for: .widget)
    }
}

// MARK: - Rectangular
// 3-line layout: location + temp / humidity + wind / rain or solar

struct RectangularComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            // Row 1: location name + temperature
            HStack(alignment: .firstTextBaseline) {
                Text(entry.locationName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 4)
                HStack(alignment: .lastTextBaseline, spacing: 2) {
                    Image(systemName: entry.iconName)
                        .font(.system(size: 11))
                    Text(entry.temperature.map { "\(Int($0))°" } ?? "--")
                        .font(.system(size: 18, weight: .light))
                }
            }

            // Row 2: humidity + wind speed
            HStack(spacing: 10) {
                if let h = entry.humidity {
                    Label("\(Int(h))%", systemImage: "humidity.fill")
                }
                if let w = entry.windSpeed {
                    Label("\(Int(w))mph", systemImage: "wind")
                }
                if let uv = entry.uvIndex {
                    Label(String(format: "%.0f", uv), systemImage: "sun.max.fill")
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)

            // Row 3: rain rate (if active) or solar radiation
            Group {
                if let rain = entry.rainRate, rain > 0 {
                    Label(String(format: "%.2f\"/hr", rain), systemImage: "cloud.rain.fill")
                        .foregroundStyle(.blue)
                } else if let solar = entry.solarRadiation {
                    Label("\(Int(solar)) W/m²", systemImage: "sparkles")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.system(size: 11))
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Inline
// Single line: icon + temperature · humidity

struct InlineComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        if let temp = entry.temperature, let humidity = entry.humidity {
            Label("\(Int(temp))° · \(Int(humidity))%", systemImage: entry.iconName)
        } else if let temp = entry.temperature {
            Label("\(Int(temp))°", systemImage: entry.iconName)
        } else {
            Label("--°", systemImage: "thermometer")
        }
    }
}

// MARK: - Corner
// Temperature value with humidity label + icon in the corner arc.

struct CornerComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        Text(entry.temperature.map { "\(Int($0))°" } ?? "--")
            .font(.system(size: 20, weight: .medium))
            .widgetLabel {
                if let humidity = entry.humidity {
                    Label("\(Int(humidity))%", systemImage: entry.iconName)
                } else {
                    Label(entry.locationName, systemImage: entry.iconName)
                }
            }
    }
}

// MARK: - Previews

#Preview("Circular", as: .accessoryCircular) {
    PWSWeatherComplication()
} timeline: {
    WeatherEntry.placeholder
}

#Preview("Rectangular", as: .accessoryRectangular) {
    PWSWeatherComplication()
} timeline: {
    WeatherEntry.placeholder
}

#Preview("Inline", as: .accessoryInline) {
    PWSWeatherComplication()
} timeline: {
    WeatherEntry.placeholder
}

#Preview("Corner", as: .accessoryCorner) {
    PWSWeatherComplication()
} timeline: {
    WeatherEntry.placeholder
}
