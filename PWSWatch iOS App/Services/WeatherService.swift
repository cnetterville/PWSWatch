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
    
    public func fetchWeatherData(for location: Location, completion: @escaping (Result<WeatherData, Error>) -> Void) {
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
                let decoder = JSONDecoder()
                let result = try decoder.decode(EcowittResponse.self, from: data)
                
                // Check the response code
                if result.code == 0, let ecowittData = result.data {
                    // Convert EcowittData to our simplified WeatherData model using the extension
                    let weatherData = ecowittData.toWeatherData()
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
                completion(.failure(error))
            }
        }.resume()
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