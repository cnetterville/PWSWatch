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

// MARK: - Rain Circular
// Ring fills 0–2 in/hr (heavy rain threshold); icon + rate in center.

struct RainCircularView: View {
    let entry: WeatherEntry
    private let maxRate: Double = 2.0

    var body: some View {
        let rate = entry.rainRate ?? 0
        Gauge(value: min(rate, maxRate), in: 0...maxRate) {
            VStack(spacing: 1) {
                Image(systemName: "cloud.rain.fill")
                    .font(.system(size: 10, weight: .semibold))
                if let r = entry.rainRate {
                    Text(r > 0 ? String(format: "%.2f\"", r) : "0\"")
                        .font(.system(size: 11, weight: .bold))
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

// MARK: - Wind Circular
// Ring fills 0–50 mph; icon + speed in center.

struct WindCircularView: View {
    let entry: WeatherEntry
    private let maxWind: Double = 50.0

    var body: some View {
        Gauge(value: min(entry.windSpeed ?? 0, maxWind), in: 0...maxWind) {
            VStack(spacing: 1) {
                Image(systemName: "wind")
                    .font(.system(size: 10, weight: .semibold))
                if let w = entry.windSpeed {
                    Text("\(Int(w))")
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

// MARK: - UV Circular
// Ring fills 0–11 (UV index scale); icon + index in center.

struct UVCircularView: View {
    let entry: WeatherEntry
    private let maxUV: Double = 11.0

    var body: some View {
        Gauge(value: min(entry.uvIndex ?? 0, maxUV), in: 0...maxUV) {
            VStack(spacing: 1) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 10, weight: .semibold))
                if let uv = entry.uvIndex {
                    Text(String(format: "%.0f", uv))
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

// MARK: - Humidity Circular
// Ring fills 0–100%; icon + percentage in center.

struct HumidityCircularView: View {
    let entry: WeatherEntry

    var body: some View {
        Gauge(value: (entry.humidity ?? 0) / 100.0) {
            VStack(spacing: 1) {
                Image(systemName: "humidity.fill")
                    .font(.system(size: 10, weight: .semibold))
                if let h = entry.humidity {
                    Text("\(Int(h))%")
                        .font(.system(size: 13, weight: .bold))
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

#Preview("Rain", as: .accessoryCircular) {
    PWSRainComplication()
} timeline: {
    WeatherEntry.placeholder
}

#Preview("Wind", as: .accessoryCircular) {
    PWSWindComplication()
} timeline: {
    WeatherEntry.placeholder
}

#Preview("UV", as: .accessoryCircular) {
    PWSUVComplication()
} timeline: {
    WeatherEntry.placeholder
}

#Preview("Humidity", as: .accessoryCircular) {
    PWSHumidityComplication()
} timeline: {
    WeatherEntry.placeholder
}
