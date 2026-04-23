//
//  PWSWatch__Complications.swift
//  PWSWatch ​Complications
//

import WidgetKit
import SwiftUI

// MARK: - Timeline Entry

struct WeatherEntry: TimelineEntry {
    let date: Date
    let locationName: String
    let temperature: Double?
    let humidity: Double?
    let windSpeed: Double?
    let windDirection: Double?
    let uvIndex: Double?
    let solarRadiation: Double?
    let rainRate: Double?

    static var placeholder: WeatherEntry {
        WeatherEntry(
            date: Date(), locationName: "Houston",
            temperature: 78, humidity: 72, windSpeed: 8,
            windDirection: 180, uvIndex: 5, solarRadiation: 400, rainRate: 0
        )
    }

    var iconName: String {
        if let r = rainRate, r > 0 { return "cloud.rain.fill" }
        if let h = humidity, h > 80 { return "cloud.fill" }
        if let s = solarRadiation, s > 500 { return "sun.max.fill" }
        if let u = uvIndex, u > 7 { return "sun.max.fill" }
        return "cloud.sun.fill"
    }
}

// MARK: - Provider

struct WeatherProvider: TimelineProvider {
    private let appGroupID = "group.com.nettervile.pwsview"

    func placeholder(in context: Context) -> WeatherEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (WeatherEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder)
        } else {
            fetchEntry(completion: completion)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeatherEntry>) -> Void) {
        fetchEntry { entry in
            let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    // MARK: - Fetch

    private func fetchEntry(completion: @escaping (WeatherEntry) -> Void) {
        let defaults = UserDefaults(suiteName: appGroupID)
        let locationName = defaults?.string(forKey: "complication.locationName") ?? "Weather"

        guard
            let apiKey = defaults?.string(forKey: "complication.apiKey"), !apiKey.isEmpty,
            let appKey = defaults?.string(forKey: "complication.applicationKey"), !appKey.isEmpty,
            let mac = defaults?.string(forKey: "complication.macAddress"), !mac.isEmpty,
            let url = URL(string: "https://cdnapi.ecowitt.net/api/v3/device/real_time?application_key=\(appKey)&api_key=\(apiKey)&mac=\(mac)&call_back=all")
        else {
            completion(.placeholder)
            return
        }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data else {
                completion(WeatherEntry(date: Date(), locationName: locationName,
                                        temperature: nil, humidity: nil, windSpeed: nil,
                                        windDirection: nil, uvIndex: nil, solarRadiation: nil, rainRate: nil))
                return
            }
            completion(parse(data, locationName: locationName))
        }.resume()
    }

    // MARK: - Parse

    private func parse(_ data: Data, locationName: String) -> WeatherEntry {
        struct Resp: Decodable {
            let code: Int
            let data: EData?
            enum CodingKeys: String, CodingKey { case code, data }
            init(from decoder: Decoder) throws {
                let c = try decoder.container(keyedBy: CodingKeys.self)
                code = try c.decode(Int.self, forKey: .code)
                data = try? c.decodeIfPresent(EData.self, forKey: .data)
            }
        }
        struct EData: Decodable {
            let outdoor: Outdoor?
            let wind: Wind?
            let solar_and_uvi: SolarUVI?
            let rainfall: Rain?
            let rainfall_piezo: Rain?
            struct Outdoor: Decodable { let temperature: Val?; let humidity: Val? }
            struct Wind: Decodable { let wind_speed: Val?; let wind_direction: Val? }
            struct SolarUVI: Decodable { let solar: Val?; let uvi: Val? }
            struct Rain: Decodable { let rain_rate: Val? }
            struct Val: Decodable { let value: String; var d: Double? { Double(value) } }
        }

        guard let resp = try? JSONDecoder().decode(Resp.self, from: data),
              resp.code == 0, let d = resp.data else {
            return WeatherEntry(date: Date(), locationName: locationName,
                                temperature: nil, humidity: nil, windSpeed: nil,
                                windDirection: nil, uvIndex: nil, solarRadiation: nil, rainRate: nil)
        }

        let rain = d.rainfall_piezo ?? d.rainfall
        return WeatherEntry(
            date: Date(),
            locationName: locationName,
            temperature: d.outdoor?.temperature?.d,
            humidity: d.outdoor?.humidity?.d,
            windSpeed: d.wind?.wind_speed?.d,
            windDirection: d.wind?.wind_direction?.d,
            uvIndex: d.solar_and_uvi?.uvi?.d,
            solarRadiation: d.solar_and_uvi?.solar?.d,
            rainRate: rain?.rain_rate?.d
        )
    }
}

// MARK: - Entry View

struct WeatherComplicationEntryView: View {
    var entry: WeatherEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:    CircularComplicationView(entry: entry)
            case .accessoryRectangular: RectangularComplicationView(entry: entry)
            case .accessoryInline:      InlineComplicationView(entry: entry)
            case .accessoryCorner:      CornerComplicationView(entry: entry)
            default:                    CircularComplicationView(entry: entry)
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

// MARK: - Circular

struct CircularComplicationView: View {
    let entry: WeatherEntry

    private var ringColor: Color {
        guard let temp = entry.temperature else { return .gray }
        switch temp {
        case ..<40:   return .blue
        case 40..<60: return .cyan
        case 60..<75: return .green
        case 75..<90: return .orange
        default:      return .red
        }
    }

    var body: some View {
        Gauge(value: (entry.humidity ?? 0) / 100.0) {
            EmptyView()
        } currentValueLabel: {
            Text(entry.temperature.map { "\(Int($0.rounded()))°" } ?? "--")
                .font(.system(size: 20, weight: .bold))
                .minimumScaleFactor(0.5)
                .foregroundStyle(ringColor)
        }
        .gaugeStyle(.accessoryCircular)
        .tint(ringColor)
    }
}

// MARK: - Rectangular

struct RectangularComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.locationName)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                if let t = entry.temperature {
                    HStack(alignment: .lastTextBaseline, spacing: 2) {
                        Image(systemName: entry.iconName)
                            .font(.system(size: 11))
                        Text("\(Int(t.rounded()))°")
                            .font(.system(size: 18, weight: .light))
                    }
                }
            }
            HStack(spacing: 10) {
                if let h = entry.humidity {
                    Label("\(Int(h))%", systemImage: "humidity.fill")
                }
                if let w = entry.windSpeed {
                    Label("\(Int(w))mph", systemImage: "wind")
                }
                if let u = entry.uvIndex {
                    Label(String(format: "%.0f", u), systemImage: "sun.max.fill")
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)

            if let r = entry.rainRate, r > 0 {
                Label(String(format: "%.2f\" /hr", r), systemImage: "cloud.rain.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.blue)
            } else if let s = entry.solarRadiation {
                Label("\(Int(s)) W/m²", systemImage: "sparkles")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Inline

struct InlineComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        if let t = entry.temperature, let h = entry.humidity {
            Label("\(Int(t.rounded()))° · \(Int(h.rounded()))%", systemImage: entry.iconName)
        } else if let t = entry.temperature {
            Label("\(Int(t.rounded()))°", systemImage: entry.iconName)
        } else {
            Label("--°", systemImage: "thermometer")
        }
    }
}

// MARK: - Corner

struct CornerComplicationView: View {
    let entry: WeatherEntry

    var body: some View {
        if let t = entry.temperature {
            Text("\(Int(t.rounded()))°")
                .font(.system(size: 20, weight: .medium))
                .widgetLabel {
                    Label(
                        entry.humidity.map { "\(Int($0.rounded()))%" } ?? entry.locationName,
                        systemImage: entry.iconName
                    )
                }
        } else {
            Text("--")
                .widgetLabel {
                    Label(entry.locationName, systemImage: "thermometer")
                }
        }
    }
}

// MARK: - Widget

struct PWSWatch__Complications: Widget {
    let kind = "PWSWeatherComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WeatherProvider()) { entry in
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

// MARK: - Preview

#Preview(as: .accessoryRectangular) {
    PWSWatch__Complications()
} timeline: {
    WeatherEntry.placeholder
}
