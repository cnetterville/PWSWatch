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
    private var lastUpdateTime: Date?
    
    private init() {
        setupLocationObservers()
        setupPeriodicRefresh()
    }
    
    // MARK: - Location Sync Integration
    
    private func setupLocationObservers() {
        // Refresh complications when locations change
        locationManager.$availableLocations
            .removeDuplicates()
            .sink { [weak self] _ in
                print("DEBUG Complications: Locations changed, refreshing complications")
                self?.refreshComplications()
            }
            .store(in: &cancellables)
        
        // Refresh complications when selected location changes
        locationManager.$selectedLocationIndex
            .removeDuplicates()
            .sink { [weak self] _ in
                print("DEBUG Complications: Selected location changed, refreshing complications")
                self?.refreshComplications()
            }
            .store(in: &cancellables)
        
        // Listen for Watch Connectivity location updates
        NotificationCenter.default.addObserver(
            forName: Notification.Name("LocationsUpdatedFromiOS"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            print("DEBUG Complications: Received location update from iOS, refreshing complications")
            // Delay refresh slightly to ensure LocationManager has processed the update
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self?.refreshComplications()
            }
        }
    }
    
    // MARK: - Periodic Refresh Setup
    
    private func setupPeriodicRefresh() {
        // Set up a timer to refresh complications periodically when app is active
        Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { [weak self] _ in
            print("DEBUG Complications: Periodic timer refresh")
            self?.refreshComplicationsIfNeeded()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Complication Refresh
    
    /// Refresh all active complications with new weather data
    func refreshComplications() {
        let server = CLKComplicationServer.sharedInstance()
        
        // Reload all active complications - handle optional array
        guard let activeComplications = server.activeComplications else { 
            print("DEBUG Complications: No active complications to refresh")
            return 
        }
        
        print("DEBUG Complications: Refreshing \(activeComplications.count) active complications")
        for complication in activeComplications {
            server.reloadTimeline(for: complication)
        }
        
        lastUpdateTime = Date()
        scheduleNextBackgroundRefresh()
    }
    
    /// Refresh complications only if they need updating
    private func refreshComplicationsIfNeeded() {
        if shouldUpdateComplications(lastUpdate: lastUpdateTime) {
            print("DEBUG Complications: Complications need updating, refreshing now")
            refreshComplications()
        } else {
            print("DEBUG Complications: Complications are still fresh, skipping refresh")
        }
    }
    
    /// Extend the timeline for all active complications
    func extendComplicationTimelines() {
        let server = CLKComplicationServer.sharedInstance()
        
        // Extend timeline for all active complications - handle optional array
        guard let activeComplications = server.activeComplications else { return }
        
        print("DEBUG Complications: Extending timeline for \(activeComplications.count) complications")
        for complication in activeComplications {
            server.extendTimeline(for: complication)
        }
    }
    
    /// Get the latest weather data for complications using current synced location
    func getCurrentWeatherData(completion: @escaping (WeatherData?) -> Void) {
        // Use the current selected location from LocationManager (which gets data from iOS via Watch Connectivity)
        let currentLocation = locationManager.currentLocation
        
        print("DEBUG Complications: Fetching weather for current location: \(currentLocation.name)")
        
        WeatherService.shared.fetchWeatherData(for: currentLocation) { (result: Result<WeatherData, Error>) in
            switch result {
            case .success(let weatherData):
                print("DEBUG Complications: Successfully fetched weather data for \(currentLocation.name)")
                completion(weatherData)
            case .failure(let error):
                print("DEBUG Complications: Failed to fetch weather data for \(currentLocation.name): \(error)")
                completion(nil)
            }
        }
    }
    
    /// Schedule automatic complication updates
    func scheduleComplicationRefresh() {
        let server = CLKComplicationServer.sharedInstance()
        
        // Simply refresh the complications when called
        guard let activeComplications = server.activeComplications else { return }
        
        print("DEBUG Complications: Scheduling refresh for \(activeComplications.count) complications")
        for complication in activeComplications {
            server.reloadTimeline(for: complication)
        }
        
        lastUpdateTime = Date()
        scheduleNextBackgroundRefresh()
    }
    
    /// Schedule the next background refresh task
    private func scheduleNextBackgroundRefresh() {
        // Schedule background refresh for 30 minutes from now
        let refreshDate = Date().addingTimeInterval(30 * 60)
        
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: refreshDate,
            userInfo: nil
        ) { error in
            if let error = error {
                print("DEBUG Complications: Failed to schedule background refresh: \(error)")
            } else {
                print("DEBUG Complications: Scheduled next background refresh for: \(refreshDate)")
            }
        }
    }
    
    /// Force refresh complications with current location data
    func forceRefreshWithCurrentLocation() {
        print("DEBUG Complications: Force refreshing with current location: \(locationManager.currentLocation.name)")
        refreshComplications()
    }
}

// MARK: - Background Refresh Support

extension ComplicationDataProvider {
    
    /// Handle background refresh for complications
    func handleBackgroundRefresh() {
        print("DEBUG Complications: Handling background refresh")
        getCurrentWeatherData { [weak self] weatherData in
            if weatherData != nil {
                print("DEBUG Complications: Background refresh successful, updating complications")
                self?.refreshComplications()
            } else {
                print("DEBUG Complications: Background refresh failed, no weather data")
                // Still schedule next refresh even if this one failed
                self?.scheduleNextBackgroundRefresh()
            }
        }
    }
    
    /// Check if complications need updating based on data age
    func shouldUpdateComplications(lastUpdate: Date?) -> Bool {
        guard let lastUpdate = lastUpdate else { 
            print("DEBUG Complications: No last update time, should update")
            return true 
        }
        
        // Update if data is older than 10 minutes
        let updateInterval: TimeInterval = 10 * 60
        let shouldUpdate = Date().timeIntervalSince(lastUpdate) > updateInterval
        
        print("DEBUG Complications: Last update was \(Int(Date().timeIntervalSince(lastUpdate) / 60)) minutes ago, should update: \(shouldUpdate)")
        return shouldUpdate
    }
}