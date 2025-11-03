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
    private let weatherService = WeatherService.shared
    private var cancellables = Set<AnyCancellable>()
    private var hasLoadedInitialData = false
    private var updateTimer: Timer?
    
    var currentLocation: Location {
        return locationManager.currentLocation
    }
    
    var locationCount: Int {
        return Location.allLocations.count
    }
    
    init() {
        print("WeatherViewModel: Initializing")
        setupLocationObserver()
    }
    
    deinit {
        updateTimer?.invalidate()
        cancellables.removeAll()
    }
    
    // MARK: - Setup
    
    private func setupLocationObserver() {
        // Only observe location changes
        locationManager.$selectedLocationIndex
            .dropFirst() // Skip initial value
            .removeDuplicates()
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                print("WeatherViewModel: Location changed, refreshing")
                self?.refreshData()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Interface
    
    /// Load weather data - call this once on view appear
    func loadWeatherData() {
        guard !hasLoadedInitialData else {
            print("WeatherViewModel: Already loaded")
            return
        }
        
        print("WeatherViewModel: Loading initial data")
        hasLoadedInitialData = true
        fetchWeatherData()
        startPeriodicUpdates()
    }
    
    /// Force refresh data
    func refreshData() {
        print("WeatherViewModel: Refreshing data")
        fetchWeatherData()
    }
    
    /// Navigate to next location
    func nextLocation() {
        locationManager.nextLocation()
    }
    
    /// Navigate to previous location
    func previousLocation() {
        locationManager.previousLocation()
    }
    
    // MARK: - Private Methods
    
    private func fetchWeatherData() {
        guard !isLoading else {
            print("WeatherViewModel: Already loading, skipping")
            return
        }
        
        isLoading = true
        errorMessage = nil
        let location = currentLocation
        
        weatherService.fetchWeatherData(for: location) { [weak self] result in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                switch result {
                case .success(let data):
                    print("WeatherViewModel: Got weather data for \(location.name)")
                    self?.weatherData = data
                    self?.lastUpdateTime = Date()
                    self?.errorMessage = nil
                    
                case .failure(let error):
                    print("WeatherViewModel: Error loading data: \(error.localizedDescription)")
                    self?.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    private func startPeriodicUpdates() {
        // Stop any existing timer first
        updateTimer?.invalidate()
        updateTimer = nil
        
        // Update every 5 minutes when app is active
        print("WeatherViewModel: Starting periodic updates (every 5 minutes)")
        updateTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            print("WeatherViewModel: Periodic update triggered")
            self?.fetchWeatherData()
        }
        
        // Make sure timer runs on main run loop
        if let timer = updateTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }
    
    // MARK: - Helper Methods
    
    /// Format the last update time for display
    func formattedLastUpdate() -> String {
        guard let lastUpdate = lastUpdateTime else { return "Never" }
        
        let timeSince = Date().timeIntervalSince(lastUpdate)
        let minutes = Int(timeSince / 60)
        
        if minutes < 1 {
            return "Just now"
        } else if minutes == 1 {
            return "1 minute ago"
        } else if minutes < 60 {
            return "\(minutes) minutes ago"
        } else {
            let hours = minutes / 60
            return "\(hours) hour\(hours == 1 ? "" : "s") ago"
        }
    }
}