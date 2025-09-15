//
//  WeatherViewModel.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation
import SwiftUI
import Combine

class WeatherViewModel: ObservableObject {
    @Published var weatherData: WeatherData?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var lastUpdateTime: Date?
    
    private let locationManager = LocationManager.shared
    private let updateManager = UpdateManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    var currentLocation: Location {
        return locationManager.currentLocation
    }
    
    var locationCount: Int {
        return Location.allLocations.count
    }
    
    init() {
        setupUpdateObservers()
        
        // Request initial data load through UpdateManager
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.updateManager.requestUpdate(force: true, reason: "ViewModel initialization")
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Update Integration
    
    private func setupUpdateObservers() {
        // Subscribe to UpdateManager's loading state
        updateManager.$isUpdating
            .receive(on: DispatchQueue.main)
            .assign(to: \.isLoading, on: self)
            .store(in: &cancellables)
        
        // Subscribe to UpdateManager's last update time
        updateManager.$lastUpdateTime
            .receive(on: DispatchQueue.main)
            .assign(to: \.lastUpdateTime, on: self)
            .store(in: &cancellables)
        
        // Subscribe to UpdateManager's errors
        updateManager.$updateError
            .receive(on: DispatchQueue.main)
            .map { $0?.localizedDescription }
            .assign(to: \.errorMessage, on: self)
            .store(in: &cancellables)
        
        // Listen for weather data updates
        NotificationCenter.default.addObserver(
            forName: Notification.Name("WeatherDataUpdated"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let weatherData = notification.object as? WeatherData {
                self?.weatherData = weatherData
                self?.errorMessage = nil
            }
        }
    }
    
    // MARK: - Public Interface
    
    /// Load weather data through UpdateManager
    func loadWeatherData() {
        updateManager.requestUpdate(force: false, reason: "Manual load request")
    }
    
    /// Force refresh data
    func refreshData() {
        updateManager.requestUpdate(force: true, reason: "Manual refresh")
    }
    
    /// Navigate to next location
    func nextLocation() {
        locationManager.nextLocation()
        // UpdateManager will automatically trigger update due to location change
    }
    
    /// Navigate to previous location
    func previousLocation() {
        locationManager.previousLocation()
        // UpdateManager will automatically trigger update due to location change
    }
    
    /// Handle background refresh - delegates to UpdateManager
    func handleBackgroundRefresh() {
        // UpdateManager handles this centrally now
        print("WeatherViewModel: Background refresh delegated to UpdateManager")
    }
    
    // MARK: - Helper Methods
    
    /// Format the last update time for display
    func formattedLastUpdate() -> String {
        return updateManager.timeSinceLastUpdate()
    }
    
    /// Check if data needs updating
    var needsUpdate: Bool {
        return updateManager.needsUpdate
    }
    
    /// Check if data is stale
    var isDataStale: Bool {
        return updateManager.isDataStale
    }
    
    /// Get detailed update status for debugging
    func getUpdateStatus() -> String {
        let status = [
            "Last update: \(formattedLastUpdate())",
            "Needs update: \(needsUpdate)",
            "Is stale: \(isDataStale)",
            "Currently updating: \(isLoading)"
        ]
        return status.joined(separator: "\n")
    }
}

// MARK: - Legacy Support

extension WeatherViewModel {
    
    /// Legacy timer-based refresh - now uses UpdateManager
    @available(*, deprecated, message: "UpdateManager handles periodic refreshes automatically")
    private func setupPeriodicRefresh() {
        // No longer needed - UpdateManager handles this
    }
}