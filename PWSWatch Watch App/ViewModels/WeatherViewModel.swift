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
    
    @Published var weatherDataCache: [String: WeatherData] = [:]
    @Published var errorCache: [String: String] = [:]  // Track errors per location
    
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
    
    func weatherData(for location: Location) -> WeatherData? {
        // The cache key is the macAddress of the location
        return weatherDataCache[location.macAddress]
    }
    
    func error(for location: Location) -> String? {
        return errorCache[location.macAddress]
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
        
        // Also observe changes in the weather data cache from the connectivity manager
        WatchConnectivityManager.shared.$weatherDataCache
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newCache in
                print("WeatherViewModel: Weather data cache updated")
                self?.weatherDataCache = newCache
                // Refresh the view with the new data for the current location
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
    
    /// Fetch data for a specific location (used by individual station views)
    func fetchWeatherData(for location: Location) {
        print("WeatherViewModel: Fetching data for \(location.name)")
        
        // Clear previous error for this location
        errorCache[location.macAddress] = nil
        
        // Check if we have recent cached data to avoid rate limiting
        if let cachedData = weatherDataCache[location.macAddress] {
            let cacheAge = Date().timeIntervalSince(cachedData.timestamp)
            if cacheAge < 60 { // Less than 1 minute old
                print("WeatherViewModel: Using very recent cache for \(location.name) (age: \(Int(cacheAge))s)")
                return
            }
        }
        
        weatherService.fetchWeatherData(for: location) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let data):
                    print("✅ WeatherViewModel: Got weather data for \(location.name)")
                    print("   Temperature: \(data.temperature?.description ?? "nil")")
                    print("   Humidity: \(data.humidity?.description ?? "nil")")
                    
                    // Store in cache by location
                    self?.weatherDataCache[location.macAddress] = data
                    
                    // Clear error for this location
                    self?.errorCache[location.macAddress] = nil
                    
                    // If this is the current location, also update main weatherData
                    if location.macAddress == self?.currentLocation.macAddress {
                        self?.weatherData = data
                        self?.lastUpdateTime = Date()
                        self?.errorMessage = nil
                    }
                    
                case .failure(let error):
                    print("❌ WeatherViewModel: Error loading data for \(location.name): \(error.localizedDescription)")
                    
                    // Store error for this specific location
                    self?.errorCache[location.macAddress] = error.localizedDescription
                    
                    // Show the error to the user if this is the current location
                    if location.macAddress == self?.currentLocation.macAddress {
                        self?.errorMessage = "Failed to load data: \(error.localizedDescription)"
                        
                        // Don't clear existing data - keep showing stale data if available
                        if self?.weatherData == nil {
                            print("⚠️ WeatherViewModel: No cached data available, user will see error")
                        }
                    }
                }
            }
        }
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
        
        // Use the new method
        fetchWeatherData(for: location)
        
        // Set loading to false after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.isLoading = false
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