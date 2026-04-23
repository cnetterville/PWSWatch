//
//  WeatherService.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation

class WeatherService {
    static let shared = WeatherService()
    
    private let connectivityManager = WatchConnectivityManager.shared
    
    private init() {}
    
    func fetchWeatherData(for location: Location, completion: @escaping (Result<WeatherData, Error>) -> Void) {
        // Always fetch fresh data directly from the API
        fetchFromAPI(for: location, completion: completion)
    }
    
    private func fetchFromAPI(for location: Location, completion: @escaping (Result<WeatherData, Error>) -> Void) {
        guard let url = URL(string: "https://cdnapi.ecowitt.net/api/v3/device/real_time?application_key=\(location.applicationKey)&api_key=\(location.apiKey)&mac=\(location.macAddress)&call_back=all") else {
            completion(.failure(WeatherError.noData))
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
                
                if result.code == 0, let ecowittData = result.data {
                    let weatherData = ecowittData.toWeatherData()
                    completion(.success(weatherData))
                } else {
                    let errorMessage = "\(result.msg) (Code: \(result.code))"
                    print("WeatherService: API error - \(errorMessage)")
                    completion(.failure(WeatherError.noData))
                }
            } catch {
                print("WeatherService: JSON decoding error - \(error)")
                completion(.failure(error))
            }
        }.resume()
    }
}

enum WeatherError: Error, LocalizedError {
    case noData
    
    var errorDescription: String? {
        switch self {
        case .noData:
            return "No weather data available. Sync with the iOS app."
        }
    }
}
