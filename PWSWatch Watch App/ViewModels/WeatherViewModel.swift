//
//  WeatherViewModel.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation
import SwiftUI

class WeatherViewModel: ObservableObject {
    @Published var weatherData: WeatherData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var lastUpdateTime: Date?
    
    private let weatherService = WeatherService.shared
    private let locationManager = LocationManager.shared
    private let complicationDataProvider = ComplicationDataProvider.shared
    
    var currentLocation: Location {
        return locationManager.currentLocation
    }
    
    var locationCount: Int {
        return Location.allLocations.count
    }
    
    init() {
        // Load initial data
        loadWeatherData()
    }
    
    func loadWeatherData() {
        isLoading = true
        errorMessage = nil
        
        weatherService.fetchWeatherData(for: currentLocation) { [weak self] (result: Result<WeatherData, Error>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                switch result {
                case .success(let data):
                    self?.weatherData = data
                    self?.lastUpdateTime = Date()
                    
                    // Refresh complications with new data
                    self?.complicationDataProvider.refreshComplications()
                    
                case .failure(let error):
                    self?.errorMessage = error.localizedDescription
                    print("Error fetching weather data: \(error)")
                }
            }
        }
    }
    
    // Format the last update time for display
    func formattedLastUpdate() -> String {
        guard let lastUpdate = lastUpdateTime else { return "Never" }
        
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: lastUpdate)
    }
    
    // Navigate to next location
    func nextLocation() {
        locationManager.nextLocation()
        loadWeatherData()
    }
    
    // Navigate to previous location
    func previousLocation() {
        locationManager.previousLocation()
        loadWeatherData()
    }
    
    // Refresh data and complications
    func refreshData() {
        loadWeatherData()
    }
    
    // Handle background refresh for complications
    func handleBackgroundRefresh() {
        complicationDataProvider.handleBackgroundRefresh()
    }
}