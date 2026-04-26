//
//  WeatherService.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import Foundation

public class WeatherService: ObservableObject {
    public static let shared = WeatherService()
    
    public init() {}
    
    public func fetchWeatherData(for location: Location) async throws -> WeatherData {
        guard let url = URL(string: "https://cdnapi.ecowitt.net/api/v3/device/real_time?application_key=\(location.applicationKey)&api_key=\(location.apiKey)&mac=\(location.macAddress)&call_back=all") else {
            throw WeatherError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, _) = try await URLSession.shared.data(for: request)
        let result = try JSONDecoder().decode(EcowittResponse.self, from: data)

        if result.code == 0, let ecowittData = result.data {
            return ecowittData.toWeatherData()
        } else {
            let msg = "\(result.msg) (Code: \(result.code))"
            if result.code == -1 { print("API Rate Limit Exceeded: \(msg)") }
            throw WeatherError.apiError(msg)
        }
    }
}

public enum WeatherError: Error, LocalizedError {
    case invalidURL
    case noData
    case apiError(String)
    
    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noData:
            return "No data received"
        case .apiError(let message):
            return "API Error: \(message)"
        }
    }
}