//
//  UpdateManager.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import Foundation
import Combine
import WatchKit
import ClockKit

/// Central manager for coordinating all weather data and complication updates
class UpdateManager: ObservableObject {
    static let shared = UpdateManager()
    
    // MARK: - Published Properties
    @Published var lastUpdateTime: Date?
    @Published var isUpdating = false
    @Published var updateError: Error?
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private var foregroundTimer: Timer?
    private var lastBackgroundRefresh: Date?
    
    // Update intervals based on context
    private let minimumUpdateInterval: TimeInterval = 5 * 60      // 5 minutes minimum between updates
    private let foregroundUpdateInterval: TimeInterval = 20 * 60  // 20 minutes when app is active
    private let backgroundUpdateInterval: TimeInterval = 45 * 60  // 45 minutes for background refresh
    private let staleDataThreshold: TimeInterval = 15 * 60        // Data considered stale after 15 minutes
    
    // Dependencies - using lazy to avoid circular references
    private lazy var weatherService = WeatherService.shared
    private lazy var locationManager = LocationManager.shared
    
    // MARK: - Initialization
    
    private init() {
        setupLocationObservers()
        setupAppLifecycleObservers()
        
        // Initial data load - delay to ensure all systems are ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.performUpdateIfNeeded(force: true, reason: "Initial load")
        }
    }
    
    deinit {
        foregroundTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Interface
    
    /// Request an update with automatic freshness checking
    func requestUpdate(force: Bool = false, reason: String = "Manual request") {
        performUpdateIfNeeded(force: force, reason: reason)
    }
    
    /// Check if data needs updating based on age and context
    var needsUpdate: Bool {
        guard let lastUpdate = lastUpdateTime else { return true }
        
        let timeSinceUpdate = Date().timeIntervalSince(lastUpdate)
        return timeSinceUpdate > minimumUpdateInterval
    }
    
    /// Check if data is considered stale
    var isDataStale: Bool {
        guard let lastUpdate = lastUpdateTime else { return true }
        
        let timeSinceUpdate = Date().timeIntervalSince(lastUpdate)
        return timeSinceUpdate > staleDataThreshold
    }
    
    /// Get formatted time since last update
    func timeSinceLastUpdate() -> String {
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
    
    // MARK: - App Lifecycle Management
    
    func handleAppBecameActive() {
        print("UpdateManager: App became active")
        startForegroundUpdates()
        
        // Check if we need an immediate update
        if isDataStale {
            performUpdateIfNeeded(force: false, reason: "App became active with stale data")
        }
    }
    
    func handleAppWillResignActive() {
        print("UpdateManager: App will resign active")
        stopForegroundUpdates()
        scheduleBackgroundRefresh()
    }
    
    func handleBackgroundRefresh() async {
        print("UpdateManager: Handling background refresh")
        
        // Check if we've had a background refresh recently to avoid excessive updates
        if let lastBgRefresh = lastBackgroundRefresh,
           Date().timeIntervalSince(lastBgRefresh) < 30 * 60 { // Less than 30 minutes ago
            print("UpdateManager: Skipping background refresh - too recent")
            scheduleNextBackgroundRefresh()
            return
        }
        
        lastBackgroundRefresh = Date()
        
        await withCheckedContinuation { continuation in
            performUpdateIfNeeded(force: false, reason: "Background refresh") {
                self.scheduleNextBackgroundRefresh()
                continuation.resume()
            }
        }
    }
    
    // MARK: - Private Implementation
    
    private func setupLocationObservers() {
        // Delay the setup to ensure LocationManager is fully initialized
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            // Update when locations change
            self.locationManager.$availableLocations
                .dropFirst()
                .removeDuplicates()
                .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
                .sink { [weak self] _ in
                    print("UpdateManager: Locations changed")
                    self?.performUpdateIfNeeded(force: true, reason: "Locations changed")
                }
                .store(in: &self.cancellables)
            
            // Update when selected location changes
            self.locationManager.$selectedLocationIndex
                .dropFirst()
                .removeDuplicates()
                .debounce(for: .milliseconds(500), scheduler: DispatchQueue.main)
                .sink { [weak self] _ in
                    print("UpdateManager: Selected location changed")
                    self?.performUpdateIfNeeded(force: true, reason: "Selected location changed")
                }
                .store(in: &self.cancellables)
            
            // Listen for Watch Connectivity location updates
            NotificationCenter.default.addObserver(
                forName: Notification.Name("LocationsUpdatedFromiOS"),
                object: nil,
                queue: .main
            ) { [weak self] _ in
                print("UpdateManager: Received location update from iOS")
                // Delay slightly to ensure LocationManager has processed the update
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self?.performUpdateIfNeeded(force: true, reason: "iOS location sync")
                }
            }
        }
    }
    
    private func setupAppLifecycleObservers() {
        NotificationCenter.default.addObserver(
            forName: .init("AppDidBecomeActive"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleAppBecameActive()
        }
        
        NotificationCenter.default.addObserver(
            forName: .init("AppWillResignActive"), 
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleAppWillResignActive()
        }
    }
    
    private func startForegroundUpdates() {
        stopForegroundUpdates() // Ensure no duplicate timers
        
        print("UpdateManager: Starting foreground updates (every \(Int(foregroundUpdateInterval / 60)) minutes)")
        foregroundTimer = Timer.scheduledTimer(withTimeInterval: foregroundUpdateInterval, repeats: true) { [weak self] _ in
            self?.performUpdateIfNeeded(force: false, reason: "Foreground timer")
        }
    }
    
    private func stopForegroundUpdates() {
        foregroundTimer?.invalidate()
        foregroundTimer = nil
        print("UpdateManager: Stopped foreground updates")
    }
    
    private func performUpdateIfNeeded(force: Bool = false, reason: String, completion: (() -> Void)? = nil) {
        // Prevent concurrent updates
        guard !isUpdating else {
            print("UpdateManager: Skipping update - already in progress (\(reason))")
            completion?()
            return
        }
        
        // Check if update is needed (unless forced)
        if !force && !needsUpdate {
            print("UpdateManager: Skipping update - data is still fresh (\(reason))")
            completion?()
            return
        }
        
        print("UpdateManager: Performing update - \(reason)")
        isUpdating = true
        updateError = nil
        
        let currentLocation = locationManager.currentLocation
        
        weatherService.fetchWeatherData(for: currentLocation) { [weak self] (result: Result<WeatherData, Error>) in
            DispatchQueue.main.async {
                guard let self = self else { return }
                
                self.isUpdating = false
                
                switch result {
                case .success(let weatherData):
                    print("UpdateManager: Successfully updated weather data for \(currentLocation.name)")
                    self.lastUpdateTime = Date()
                    self.updateError = nil
                    
                    // Update complications with new data and future timeline
                    self.updateComplicationsWithTimeline(weatherData: weatherData, location: currentLocation)
                    
                    // Notify observers - POST ONLY ONCE
                    print("UpdateManager: Posting WeatherDataUpdated notification")
                    NotificationCenter.default.post(
                        name: Notification.Name("WeatherDataUpdated"),
                        object: weatherData
                    )
                    
                case .failure(let error):
                    print("UpdateManager: Failed to update weather data: \(error)")
                    self.updateError = error
                }
                
                completion?()
            }
        }
    }
    
    private func updateComplicationsWithTimeline(weatherData: WeatherData, location: Location) {
        let server = CLKComplicationServer.sharedInstance()
        
        guard let activeComplications = server.activeComplications else {
            print("UpdateManager: No active complications to update")
            return
        }
        
        print("UpdateManager: Updating \(activeComplications.count) complications with timeline data")
        
        for complication in activeComplications {
            // First reload the timeline with current data
            server.reloadTimeline(for: complication)
            
            // Then extend the timeline for future updates
            server.extendTimeline(for: complication)
        }
        
        // Schedule next complication update
        scheduleNextComplicationUpdate()
    }
    
    private func scheduleNextComplicationUpdate() {
        // Schedule a more frequent update specifically for complications
        let refreshDate = Date().addingTimeInterval(15 * 60) // 15 minutes for complications
        
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: refreshDate,
            userInfo: nil
        ) { error in
            if let error = error {
                print("UpdateManager: Failed to schedule complication update: \(error)")
            } else {
                print("UpdateManager: Scheduled next complication update for: \(refreshDate)")
            }
        }
    }
    
    private func scheduleBackgroundRefresh() {
        scheduleNextBackgroundRefresh()
    }
    
    private func scheduleNextBackgroundRefresh() {
        let refreshDate = Date().addingTimeInterval(backgroundUpdateInterval)
        
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: refreshDate,
            userInfo: nil
        ) { error in
            if let error = error {
                print("UpdateManager: Failed to schedule background refresh: \(error)")
            } else {
                print("UpdateManager: Scheduled next background refresh for: \(refreshDate)")
            }
        }
    }
}

// MARK: - Smart Update Logic Extensions

extension UpdateManager {
    
    /// Get the appropriate update interval based on current context
    private func getContextualUpdateInterval() -> TimeInterval {
        // Check if complications are active - they need more frequent updates
        let server = CLKComplicationServer.sharedInstance()
        let hasActiveComplications = (server.activeComplications?.count ?? 0) > 0
        
        if hasActiveComplications {
            return foregroundUpdateInterval * 0.75 // 15 minutes instead of 20
        } else {
            return foregroundUpdateInterval
        }
    }
    
    /// Determine if an update should be prioritized based on context
    private func shouldPrioritizeUpdate() -> Bool {
        // Prioritize if data is very stale
        if let lastUpdate = lastUpdateTime {
            let timeSince = Date().timeIntervalSince(lastUpdate)
            return timeSince > (staleDataThreshold * 2) // 30 minutes
        }
        
        return true // No previous update, should prioritize
    }
    
    /// Calculate smart delay before next update attempt on failure
    func getRetryDelay(attemptCount: Int) -> TimeInterval {
        // Exponential backoff: 2^attempt * 30 seconds, max 10 minutes
        let delay = min(pow(2.0, Double(attemptCount)) * 30.0, 10 * 60)
        return delay
    }
}