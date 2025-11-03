//
//  ComplicationDataProvider.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import ClockKit
import Foundation
import Combine
import WatchKit

class ComplicationDataProvider: ObservableObject {
    static let shared = ComplicationDataProvider()
    
    private var cancellables = Set<AnyCancellable>()
    private let locationManager = LocationManager.shared
    
    private init() {
        print("ComplicationDataProvider: Initialized")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Complication Management
    
    /// Refresh all active complications
    func refreshComplications() {
        let server = CLKComplicationServer.sharedInstance()
        
        guard let activeComplications = server.activeComplications else { 
            print("ComplicationDataProvider: No active complications to refresh")
            return 
        }
        
        print("ComplicationDataProvider: Refreshing \(activeComplications.count) active complications")
        for complication in activeComplications {
            server.reloadTimeline(for: complication)
        }
    }
    
    /// Extend the timeline for all active complications
    func extendComplicationTimelines() {
        let server = CLKComplicationServer.sharedInstance()
        
        guard let activeComplications = server.activeComplications else { return }
        
        print("ComplicationDataProvider: Extending timeline for \(activeComplications.count) complications")
        for complication in activeComplications {
            server.extendTimeline(for: complication)
        }
    }
    
    /// Get the latest weather data for complications using current synced location
    func getCurrentWeatherData(completion: @escaping (WeatherData?) -> Void) {
        let currentLocation = locationManager.currentLocation
        
        print("ComplicationDataProvider: Fetching weather for current location: \(currentLocation.name)")
        
        WeatherService.shared.fetchWeatherData(for: currentLocation) { (result: Result<WeatherData, Error>) in
            switch result {
            case .success(let weatherData):
                print("ComplicationDataProvider: Successfully fetched weather data for \(currentLocation.name)")
                completion(weatherData)
            case .failure(let error):
                print("ComplicationDataProvider: Failed to fetch weather data for \(currentLocation.name): \(error)")
                completion(nil)
            }
        }
    }
    
    /// Force refresh complications - triggers ComplicationUpdateManager
    func forceRefreshWithCurrentLocation() {
        print("ComplicationDataProvider: Force refresh requested")
        ComplicationUpdateManager.shared.updateComplicationsNow()
    }
}