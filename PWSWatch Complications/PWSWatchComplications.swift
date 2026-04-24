//
//  PWSWatchComplications.swift
//  PWSWatch Complications
//

import WidgetKit
import SwiftUI

// MARK: - Widget

struct PWSWeatherComplication: Widget {
    static let kind = "PWSWeatherComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WeatherProvider()) { entry in
            WeatherComplicationEntryView(entry: entry)
        }
        .configurationDisplayName("Weather Station")
        .description("Current conditions from your personal weather station.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }
}

struct PWSRainComplication: Widget {
    static let kind = "PWSRainComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WeatherProvider()) { entry in
            RainCircularView(entry: entry)
        }
        .configurationDisplayName("Rain Rate")
        .description("Current rain rate from your personal weather station.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct PWSWindComplication: Widget {
    static let kind = "PWSWindComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WeatherProvider()) { entry in
            WindCircularView(entry: entry)
        }
        .configurationDisplayName("Wind Speed")
        .description("Current wind speed from your personal weather station.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct PWSUVComplication: Widget {
    static let kind = "PWSUVComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WeatherProvider()) { entry in
            UVCircularView(entry: entry)
        }
        .configurationDisplayName("UV Index")
        .description("Current UV index from your personal weather station.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct PWSHumidityComplication: Widget {
    static let kind = "PWSHumidityComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WeatherProvider()) { entry in
            HumidityCircularView(entry: entry)
        }
        .configurationDisplayName("Humidity")
        .description("Current humidity from your personal weather station.")
        .supportedFamilies([.accessoryCircular])
    }
}

// MARK: - Bundle Entry Point

@main
struct PWSWatchComplications: WidgetBundle {
    var body: some Widget {
        PWSWeatherComplication()
        PWSRainComplication()
        PWSWindComplication()
        PWSUVComplication()
        PWSHumidityComplication()
    }
}
