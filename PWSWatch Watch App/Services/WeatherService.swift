//
//  WeatherService.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation
import WatchKit
// TODO: Re-enable after making framework watchOS compatible: import PWSWatchShared

class WeatherService {
    static let shared = WeatherService()
    
    // Cache for storing recently fetched weather data
    private var weatherCache: [String: CachedWeatherData] = [:]
    private let cacheExpiryInterval: TimeInterval = 300 // 5 minutes cache
    
    private init() {}
    
    func fetchWeatherData(for location: Location, completion: @escaping (Result<WeatherData, Error>) -> Void) {
        // Check if we have valid cached data
        if let cachedData = getCachedData(for: location), 
           Date().timeIntervalSince(cachedData.timestamp) < cacheExpiryInterval {
            print("Using cached weather data for \(location.name)")
            completion(.success(cachedData.weatherData))
            return
        }
        
        // Try to fetch real data
        fetchRealWeatherData(for: location) { [weak self] result in
            switch result {
            case .success(let data):
                // Cache the successful result
                self?.cacheWeatherData(data, for: location)
                completion(.success(data))
            case .failure(let error):
                print("Failed to fetch real data: \(error). Using sample data.")
                // Return sample data for testing purposes
                let sampleData = self?.createSampleWeatherData(for: location)
                completion(.success(sampleData ?? WeatherData(
                    timestamp: Date(),
                    temperature: 72.5,
                    humidity: 65.0,
                    pressure: 30.12,
                    windSpeed: 5.2,
                    windDirection: 180.0,
                    uvIndex: 3.0,
                    solarRadiation: 500.0,
                    rainRate: 0.0,
                    dailyRain: 0.0,
                    rainLastHour: 0.0,
                    rainLast24Hours: 0.0,
                    indoorTemperature: 70.0,
                    indoorHumidity: 45.0
                )))
            }
        }
    }
    
    private func fetchRealWeatherData(for location: Location, completion: @escaping (Result<WeatherData, Error>) -> Void) {
        // Skip if no API credentials
        guard !location.apiKey.isEmpty && !location.applicationKey.isEmpty else {
            completion(.failure(WeatherError.apiError("Missing API credentials")))
            return
        }
        
        // Using v3 API endpoint with call_back=all parameter to get complete data
        guard let url = URL(string: "https://cdnapi.ecowitt.net/api/v3/device/real_time?application_key=\(location.applicationKey)&api_key=\(location.apiKey)&mac=\(location.macAddress)&call_back=all") else {
            completion(.failure(WeatherError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(WeatherError.noData))
                return
            }
            
            do {
                // Try to decode the actual API response
                let decoder = JSONDecoder()
                let result = try decoder.decode(EcowittResponse.self, from: data)
                
                // Check the response code
                if result.code == 0, let ecowittData = result.data {
                    // Convert EcowittData to our simplified WeatherData model using the extension
                    let weatherData = ecowittData.toWeatherData()
                    print("Successfully parsed API response for \(location.name)")
                    completion(.success(weatherData))
                } else if result.code == -1 {
                    // Handle rate limiting specially
                    let errorMessage = "\(result.msg) (Code: \(result.code))"
                    print("API Rate Limit Exceeded: \(errorMessage)")
                    completion(.failure(WeatherError.apiError(errorMessage)))
                } else {
                    let errorMessage = "\(result.msg) (Code: \(result.code))"
                    completion(.failure(WeatherError.apiError(errorMessage)))
                }
            } catch {
                print("JSON Decoding error: \(error)")
                // Let's also print the raw data to see what we're getting
                if let dataString = String(data: data, encoding: .utf8) {
                    print("Raw API response: \(dataString)")
                }
                
                // Fallback to sample data for now while we debug API issues
                print("Using sample data for \(location.name) due to parsing error")
                let weatherData = self.createSampleWeatherData(for: location)
                completion(.success(weatherData))
            }
            
        }.resume()
    }
    
    private func createSampleWeatherData(for location: Location) -> WeatherData {
        // Create location-specific sample data with some variation
        let baseTemp = location.name.contains("Houston") ? 75.0 : 68.0
        
        return WeatherData(
            timestamp: Date(),
            temperature: baseTemp + Double.random(in: -5...5),
            humidity: 65.0 + Double.random(in: -10...10),
            pressure: 30.12 + Double.random(in: -0.2...0.2),
            windSpeed: 5.2 + Double.random(in: -3...3),
            windDirection: Double.random(in: 0...360),
            uvIndex: 3.0 + Double.random(in: -2...2),
            solarRadiation: 500.0 + Double.random(in: -200...200),
            rainRate: 0.0,
            dailyRain: 0.0,
            rainLastHour: 0.0,
            rainLast24Hours: 0.0,
            indoorTemperature: baseTemp - 2.0 + Double.random(in: -3...3),
            indoorHumidity: 45.0 + Double.random(in: -10...10)
        )
    }
    
    // MARK: - Caching Methods
    
    private func cacheWeatherData(_ weatherData: WeatherData, for location: Location) {
        let cacheKey = location.macAddress
        weatherCache[cacheKey] = CachedWeatherData(weatherData: weatherData, timestamp: Date())
        print("Cached weather data for \(location.name)")
    }
    
    private func getCachedData(for location: Location) -> CachedWeatherData? {
        return weatherCache[location.macAddress]
    }
}

// MARK: - Supporting Types

private struct CachedWeatherData {
    let weatherData: WeatherData
    let timestamp: Date
}

enum WeatherError: Error, LocalizedError {
    case invalidURL
    case noData
    case apiError(String)
    
    var errorDescription: String? {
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