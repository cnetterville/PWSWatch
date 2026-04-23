//
//  WeatherProvider.swift
//  PWSWatch Complications
//

import Foundation
import WidgetKit

// MARK: - Timeline Entry

struct WeatherEntry: TimelineEntry {
    let date: Date
    let locationName: String
    let temperature: Double?
    let humidity: Double?
    let windSpeed: Double?
    let uvIndex: Double?
    let solarRadiation: Double?
    let rainRate: Double?

    static var placeholder: WeatherEntry {
        WeatherEntry(
            date: Date(),
            locationName: "Houston",
            temperature: 78,
            humidity: 72,
            windSpeed: 8,
            uvIndex: 5,
            solarRadiation: 420,
            rainRate: 0
        )
    }

    var iconName: String {
        if let rain = rainRate, rain > 0  { return "cloud.rain.fill" }
        if let h = humidity, h > 80       { return "cloud.fill" }
        if let s = solarRadiation, s > 500 { return "sun.max.fill" }
        if let uv = uvIndex, uv > 7       { return "sun.max.fill" }
        return "cloud.sun.fill"
    }
}

// MARK: - Timeline Provider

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
            let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date())
                ?? Date().addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    // MARK: - Private

    private func fetchEntry(completion: @escaping (WeatherEntry) -> Void) {
        let defaults = UserDefaults(suiteName: appGroupID)
        guard
            let apiKey = defaults?.string(forKey: "complication.apiKey"),
            let applicationKey = defaults?.string(forKey: "complication.applicationKey"),
            let macAddress = defaults?.string(forKey: "complication.macAddress"),
            !apiKey.isEmpty, !macAddress.isEmpty
        else {
            completion(.placeholder)
            return
        }

        let locationName = defaults?.string(forKey: "complication.locationName") ?? "Weather"

        let urlString = "https://cdnapi.ecowitt.net/api/v3/device/real_time" +
            "?application_key=\(applicationKey)&api_key=\(apiKey)&mac=\(macAddress)&call_back=all"
        guard let url = URL(string: urlString) else {
            completion(.placeholder)
            return
        }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data else {
                completion(emptyEntry(locationName: locationName))
                return
            }
            completion(parseResponse(data, locationName: locationName))
        }.resume()
    }

    private func emptyEntry(locationName: String) -> WeatherEntry {
        WeatherEntry(date: Date(), locationName: locationName,
                     temperature: nil, humidity: nil, windSpeed: nil,
                     uvIndex: nil, solarRadiation: nil, rainRate: nil)
    }

    private func parseResponse(_ data: Data, locationName: String) -> WeatherEntry {
        // Inline Ecowitt v3 API response model
        struct Resp: Decodable {
            let code: Int
            let data: Outer?

            enum CodingKeys: String, CodingKey { case code, data }

            init(from decoder: Decoder) throws {
                let c = try decoder.container(keyedBy: CodingKeys.self)
                code = try c.decode(Int.self, forKey: .code)
                // data can be a dict OR an empty array on error — handle gracefully
                data = try? c.decodeIfPresent(Outer.self, forKey: .data)
            }

            struct Outer: Decodable {
                let outdoor: Outdoor?
                let wind: Wind?
                let solar_and_uvi: SolarUVI?
                let rainfall: Rainfall?
                let rainfall_piezo: Rainfall?

                struct Outdoor: Decodable {
                    let temperature: Val?
                    let humidity: Val?
                }
                struct Wind: Decodable {
                    let wind_speed: Val?
                }
                struct SolarUVI: Decodable {
                    let solar: Val?
                    let uvi: Val?
                }
                struct Rainfall: Decodable {
                    let rain_rate: Val?
                }
                struct Val: Decodable {
                    let value: String
                    var doubleValue: Double? { Double(value) }
                }
            }
        }

        guard
            let resp = try? JSONDecoder().decode(Resp.self, from: data),
            resp.code == 0,
            let d = resp.data
        else {
            return emptyEntry(locationName: locationName)
        }

        let rain = d.rainfall_piezo ?? d.rainfall
        return WeatherEntry(
            date: Date(),
            locationName: locationName,
            temperature: d.outdoor?.temperature?.doubleValue,
            humidity: d.outdoor?.humidity?.doubleValue,
            windSpeed: d.wind?.wind_speed?.doubleValue,
            uvIndex: d.solar_and_uvi?.uvi?.doubleValue,
            solarRadiation: d.solar_and_uvi?.solar?.doubleValue,
            rainRate: rain?.rain_rate?.doubleValue
        )
    }
}
