//
//  WeatherService.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation
import WatchKit
import Network
// TODO: Re-enable after making framework watchOS compatible: import PWSWatchShared

class WeatherService {
    static let shared = WeatherService()
    
    // Cache for storing recently fetched weather data
    private var weatherCache: [String: CachedWeatherData] = [:]
    private let cacheExpiryInterval: TimeInterval = 300 // 5 minutes cache
    
    // Network monitoring
    private let networkMonitor = NWPathMonitor()
    private var isNetworkAvailable = true
    
    // Retry configuration
    private let maxRetryAttempts = 3
    private let retryDelay: TimeInterval = 2.0
    private let networkTimeout: TimeInterval = 30.0
    
    private init() {
        setupNetworkMonitoring()
    }
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isNetworkAvailable = path.status == .satisfied
                print("WeatherService: Network status - \(path.status)")
            }
        }
        
        let queue = DispatchQueue(label: "NetworkMonitor")
        networkMonitor.start(queue: queue)
    }
    
    func fetchWeatherData(for location: Location, completion: @escaping (Result<WeatherData, Error>) -> Void) {
        // Check if we have valid cached data first (even if offline)
        if let cachedData = getCachedData(for: location) {
            let cacheAge = Date().timeIntervalSince(cachedData.timestamp)
            
            // If cache is fresh, use it
            if cacheAge < cacheExpiryInterval {
                print("Using cached weather data for \(location.name)")
                completion(.success(cachedData.weatherData))
                return
            }
            
            // If offline and have old cache, use it anyway
            if !isNetworkAvailable {
                print("Using stale cached weather data for \(location.name) (offline mode)")
                completion(.success(cachedData.weatherData))
                return
            }
        }
        
        // Check network availability
        guard isNetworkAvailable else {
            print("WeatherService: No network and no cache available")
            // Return sample data as last resort
            let sampleData = createSampleWeatherData(for: location)
            completion(.success(sampleData))
            return
        }
        
        // Try to fetch real data with retry logic
        fetchRealWeatherDataWithRetry(for: location, attempt: 1, completion: completion)
    }
    
    private func fetchRealWeatherDataWithRetry(for location: Location, attempt: Int, completion: @escaping (Result<WeatherData, Error>) -> Void) {
        fetchRealWeatherData(for: location) { [weak self] result in
            switch result {
            case .success(let data):
                // Cache the successful result
                self?.cacheWeatherData(data, for: location)
                completion(.success(data))
                
            case .failure(let error):
                print("WeatherService: Attempt \(attempt) failed: \(error)")
                
                // Check if we should retry
                if attempt < self?.maxRetryAttempts ?? 3 && self?.shouldRetry(error: error) == true {
                    print("WeatherService: Retrying in \(self?.retryDelay ?? 2.0) seconds...")
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + (self?.retryDelay ?? 2.0)) {
                        self?.fetchRealWeatherDataWithRetry(for: location, attempt: attempt + 1, completion: completion)
                    }
                } else {
                    print("WeatherService: Max retries reached or non-retryable error. Using sample data.")
                    // Return sample data as fallback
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
    }
    
    private func shouldRetry(error: Error) -> Bool {
        // Don't retry for certain types of errors
        if let weatherError = error as? WeatherError {
            switch weatherError {
            case .apiError(let message):
                // Don't retry rate limiting or authentication errors
                return !message.contains("rate limit") && !message.contains("authentication") && !message.contains("unauthorized")
            case .invalidURL:
                return false // URL won't fix itself
            case .noData, .noConnection:
                return true // These might be temporary
            }
        }
        
        // Retry network errors
        if let urlError = error as? URLError {
            switch urlError.code {
            case .timedOut, .cannotConnectToHost, .networkConnectionLost, .notConnectedToInternet:
                return true
            case .badURL, .unsupportedURL:
                return false
            default:
                return true
            }
        }
        
        return true // Default to retrying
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
        request.timeoutInterval = networkTimeout // Add timeout
        
        print("WeatherService: Making API request to \(url.absoluteString)")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("WeatherService: Network error - \(error.localizedDescription)")
                completion(.failure(error))
                return
            }
            
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(WeatherError.noData))
                return
            }
            
            print("WeatherService: HTTP Status Code: \(httpResponse.statusCode)")
            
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
    case noConnection
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noData:
            return "No data received"
        case .noConnection:
            return "No internet connection"
        case .apiError(let message):
            return "API Error: \(message)"
        }
    }
}