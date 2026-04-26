//
//  WeatherService.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation

class WeatherService {
    static let shared = WeatherService()

    private init() {}

    func fetchWeatherData(for location: Location) async throws -> WeatherData {
        guard let url = URL(string: "https://cdnapi.ecowitt.net/api/v3/device/real_time?application_key=\(location.applicationKey)&api_key=\(location.apiKey)&mac=\(location.macAddress)&call_back=all") else {
            throw WeatherError.noData
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, _) = try await URLSession.shared.data(for: request)

        let result = try JSONDecoder().decode(EcowittResponse.self, from: data)

        guard result.code == 0, let ecowittData = result.data else {
            let msg = "\(result.msg) (Code: \(result.code))"
            print("WeatherService: API error - \(msg)")
            throw WeatherError.noData
        }

        return ecowittData.toWeatherData()
    }
}

enum WeatherError: Error, LocalizedError {
    case noData

    var errorDescription: String? {
        "No weather data available. Sync with the iOS app."
    }
}
