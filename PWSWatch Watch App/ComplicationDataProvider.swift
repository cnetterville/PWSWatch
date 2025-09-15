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
    
    // Lazy reference to avoid circular dependency during initialization
    private lazy var updateManager = UpdateManager.shared
    
    private init() {
        // Delay setup to avoid circular dependency issues
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.setupUpdateObservers()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Update Integration
    
    private func setupUpdateObservers() {
        // Listen for weather data updates from UpdateManager
        NotificationCenter.default.addObserver(
            forName: Notification.Name("WeatherDataUpdated"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let weatherData = notification.object as? WeatherData {
                print("ComplicationDataProvider: Received weather data update, refreshing complications")
                self?.refreshComplications()
            }
        }
    }
    
    // MARK: - Complication Management
    
    /// Refresh all active complications - called by UpdateManager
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
    
    /// Force refresh complications - delegates to UpdateManager
    func forceRefreshWithCurrentLocation() {
        print("ComplicationDataProvider: Force refresh requested")
        updateManager.requestUpdate(force: true, reason: "Force refresh from complications")
    }
    
    /// Handle background refresh - delegates to UpdateManager
    func handleBackgroundRefresh() {
        print("ComplicationDataProvider: Background refresh delegated to UpdateManager")
        // UpdateManager handles this centrally now
    }
    
    /// Check if complications need updating - delegates to UpdateManager
    func shouldUpdateComplications(lastUpdate: Date?) -> Bool {
        return updateManager.needsUpdate
    }
}

// MARK: - Legacy Support (Deprecated)

extension ComplicationDataProvider {
    
    /// Legacy method - now delegates to UpdateManager
    @available(*, deprecated, message: "Use UpdateManager.shared.requestUpdate() instead")
    func scheduleComplicationRefresh() {
        updateManager.requestUpdate(force: false, reason: "Legacy schedule refresh")
    }
    
    /// Legacy method - now delegates to UpdateManager  
    @available(*, deprecated, message: "Use UpdateManager.shared.requestUpdate() instead")
    func refreshComplicationsIfNeeded() {
        updateManager.requestUpdate(force: false, reason: "Legacy refresh if needed")
    }
}