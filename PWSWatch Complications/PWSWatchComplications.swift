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

// MARK: - Bundle Entry Point

@main
struct PWSWatchComplications: WidgetBundle {
    var body: some Widget {
        PWSWeatherComplication()
    }
}
