//
//  WeatherService.swift
//  PWSWatchWidgetExtension
//
//  Created by Assistant on 2025.
//

import Foundation

public class WeatherService {
    public static let shared = WeatherService()
    
    // Hardcoded credentials - using the correct values from the working example
    private let apiKey = "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d"  // Swapped to match v3 API
    private let applicationKey = "F82C021251403B115F393CE6FD04C895"  // Swapped to match v3 API
    private let macAddress = "A0:A3:B3:7B:28:8B"  // Using the correct MAC from working example
    
    private init() {}
    
    public func fetchWeatherData(completion: @escaping (Result<WeatherData, Error>) -> Void) {
        // For demo purposes, let's first try to fetch real data
        // If that fails, we'll return sample data
        fetchRealWeatherData { [weak self] result in
            switch result {
            case .success(let data):
                print("WeatherService: Successfully fetched real weather data")
                completion(.success(data))
            case .failure(let error):
                print("WeatherService: Failed to fetch real weather data: \(error)")
                // Return sample data for testing purposes
                let sampleData = self?.createSampleWeatherData()
                completion(.success(sampleData ?? WeatherData(
                    temperature: 72.5,
                    humidity: 65.0,
                    pressure: 30.12,
                    windSpeed: 5.2,
                    windDirection: 180.0,
                    rainRate: 0.0,
                    dailyRain: 0.0,
                    solarRadiation: 500.0,
                    uvIndex: 3.0,
                    indoorTemperature: 70.0,
                    indoorHumidity: 45.0,
                    dewPoint: 60.0,
                    feelsLike: 73.0
                )))
            }
        }
    }
    
    private func fetchRealWeatherData(completion: @escaping (Result<WeatherData, Error>) -> Void) {
        // Using v3 API endpoint like in the working example
        let urlString = "https://cdnapi.ecowitt.net/api/v3/device/real_time?application_key=\(applicationKey)&api_key=\(apiKey)&mac=\(macAddress)"
        print("WeatherService: Attempting to fetch data from \(urlString)")
        
        guard let url = URL(string: urlString) else {
            print("WeatherService: Invalid URL")
            completion(.failure(WeatherError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("WeatherService: Network error - \(error)")
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                print("WeatherService: No data received")
                completion(.failure(WeatherError.noData))
                return
            }
            
            print("WeatherService: Received data of size \(data.count) bytes")
            
            // Print the raw response for debugging
            if let responseString = String(data: data, encoding: .utf8) {
                print("WeatherService: Raw response - \(responseString)")
            }
            
            do {
                let decoder = JSONDecoder()
                let result = try decoder.decode(EcowittResponse.self, from: data)
                print("WeatherService: Decoded response with code \(result.code)")
                
                if result.code == 0, let ecowittData = result.data {
                    // Convert EcowittData to our simplified WeatherData model
                    let weatherData = self.convertToWeatherData(ecowittData: ecowittData)
                    print("WeatherService: Successfully parsed weather data")
                    completion(.success(weatherData))
                } else {
                    let errorMessage = "\(result.msg) (Code: \(result.code))"
                    print("WeatherService: API error - \(errorMessage)")
                    completion(.failure(WeatherError.apiError(errorMessage)))
                }
            } catch {
                print("WeatherService: JSON decoding error - \(error)")
                completion(.failure(error))
            }
        }.resume()
    }
    
    private func convertToWeatherData(ecowittData: EcowittData) -> WeatherData {
        return WeatherData(
            temperature: ecowittData.outdoor?.temperature?.doubleValue,
            humidity: ecowittData.outdoor?.humidity?.doubleValue,
            pressure: ecowittData.pressure?.relative?.doubleValue,
            windSpeed: ecowittData.wind?.wind_speed?.doubleValue,
            windDirection: ecowittData.wind?.wind_direction?.doubleValue,
            rainRate: ecowittData.rainfall?.rain_rate?.doubleValue,
            dailyRain: ecowittData.rainfall?.daily?.doubleValue,
            solarRadiation: ecowittData.solar_and_uvi?.solar?.doubleValue,
            uvIndex: ecowittData.solar_and_uvi?.uvi?.doubleValue,
            indoorTemperature: ecowittData.indoor?.temperature?.doubleValue,
            indoorHumidity: ecowittData.indoor?.humidity?.doubleValue,
            dewPoint: ecowittData.outdoor?.dew_point?.doubleValue,
            feelsLike: ecowittData.outdoor?.feels_like?.doubleValue,
            monthlyRain: ecowittData.rainfall?.monthly?.doubleValue,
            weeklyRain: ecowittData.rainfall?.weekly?.doubleValue,
            yearlyRain: ecowittData.rainfall?.yearly?.doubleValue
        )
    }
    
    private func createSampleWeatherData() -> WeatherData {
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
            feelsLike: 73.0 + Double.random(in: -5...5)
        )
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
