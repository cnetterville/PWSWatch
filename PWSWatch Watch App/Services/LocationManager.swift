//
//  LocationManager.swift
//  PWSWatch Watch App
//
//  Created by Assistant on 2025.
//

import Foundation
import Combine
import WatchKit
import WatchConnectivity
import WidgetKit

class LocationManager: ObservableObject {
    static let shared = LocationManager()
    
    private let userDefaults = UserDefaults.standard
    private let selectedLocationIndexKey = "SelectedLocationIndex"
    private let cachedLocationsKey = "CachedLocations"
    private let watchConnectivity = WatchConnectivityManager.shared
    
    @Published var selectedLocationIndex: Int = 0 {
        didSet {
            userDefaults.set(selectedLocationIndex, forKey: selectedLocationIndexKey)
            debounceSelectedLocationSync()
            requestComplicationRefresh()
        }
    }
    
    @Published var availableLocations: [Location] = []
    @Published var isSyncingWithiOS: Bool = false
    @Published var isCellularMode: Bool = false
    @Published var lastSuccessfulSync: Date?
    
    private var cancellables = Set<AnyCancellable>()
    private var selectedLocationDebounceTimer: Timer?
    
    private init() {
        selectedLocationIndex = userDefaults.integer(forKey: selectedLocationIndexKey)
        lastSuccessfulSync = userDefaults.object(forKey: "LastSuccessfulSync") as? Date
        loadCachedLocations()
        setupWatchConnectivityObserver()
        
        // Single initial sync attempt when app launches
        requestInitialSyncIfNeeded()
    }
    
    deinit {
        selectedLocationDebounceTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Initial Setup
    
    private func requestInitialSyncIfNeeded() {
        // Only try initial sync if we have no cached locations
        guard availableLocations.isEmpty else {
            print("LocationManager: Using cached locations, no initial sync needed")
            return
        }
        
        print("LocationManager: No cached locations, requesting initial sync")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.requestSingleSync()
        }
    }
    
    // MARK: - Manual Sync (Triggered by User or iOS App)
    
    private func requestSingleSync() {
        guard !isSyncingWithiOS else { return }
        
        let session = WCSession.default
        guard WCSession.isSupported() && session.isReachable else {
            print("LocationManager: iPhone not reachable, entering cellular mode")
            enterCellularMode()
            return
        }
        
        print("LocationManager: Requesting manual sync from iOS")
        isSyncingWithiOS = true
        
        watchConnectivity.requestLocationsFromiOS()
        
        // 10 second timeout for manual sync
        DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
            if self.isSyncingWithiOS {
                print("LocationManager: Manual sync timeout")
                self.isSyncingWithiOS = false
            }
        }
    }
    
    // MARK: - Cellular Mode Management
    
    private func enterCellularMode() {
        guard !isCellularMode else { return }
        
        print("LocationManager: Entering cellular mode - using cached/default locations")
        isCellularMode = true
        isSyncingWithiOS = false
        
        // Ensure we have locations to work with
        if availableLocations.isEmpty {
            availableLocations = getDefaultLocations()
            validateSelectedIndex()
            requestComplicationRefresh()
        }
        
        WKInterfaceDevice.current().play(.notification)
    }
    
    private func exitCellularMode() {
        guard isCellularMode else { return }
        
        print("LocationManager: Exiting cellular mode - iPhone reconnected")
        isCellularMode = false
        WKInterfaceDevice.current().play(.success)
    }
    
    // MARK: - Caching
    
    private func loadCachedLocations() {
        if let data = userDefaults.data(forKey: cachedLocationsKey),
           let cached = try? JSONDecoder().decode([SharedConfigurableLocation].self, from: data) {
            let cachedLegacyLocations = cached.map { $0.toLegacyLocation() }
            if !cachedLegacyLocations.isEmpty {
                availableLocations = cachedLegacyLocations
                print("LocationManager: Loaded \(availableLocations.count) cached locations")
                requestComplicationRefresh()
            }
        }
        
        if availableLocations.isEmpty {
            print("LocationManager: No cached locations, using defaults")
            availableLocations = getDefaultLocations()
        }
        
        // Check if we should show cellular mode based on cache age
        if let lastSync = lastSuccessfulSync {
            let cacheAge = Date().timeIntervalSince(lastSync)
            if cacheAge > 86400 { // 24 hours
                print("LocationManager: Cache is \(Int(cacheAge/3600)) hours old")
            }
        }
    }
    
    private func cacheLocations(_ locations: [SharedConfigurableLocation]) {
        if let data = try? JSONEncoder().encode(locations) {
            userDefaults.set(data, forKey: cachedLocationsKey)
            userDefaults.set(Date(), forKey: "LastSuccessfulSync")
            lastSuccessfulSync = Date()
            print("LocationManager: Cached \(locations.count) locations")
        }
    }
    
    private func debounceSelectedLocationSync() {
        selectedLocationDebounceTimer?.invalidate()
        selectedLocationDebounceTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            
            // Only send selected location back to iOS if connected
            if !self.isCellularMode {
                self.watchConnectivity.sendSelectedLocationIndex(self.selectedLocationIndex)
            }
        }
    }
    
    private func setupWatchConnectivityObserver() {
        watchConnectivity.objectWillChange
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] in
                self?.updateLocationsFromWatchConnectivity()
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.addObserver(
            forName: Notification.Name("LocationsUpdatedFromiOS"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let locations = notification.object as? [SharedConfigurableLocation] {
                self?.updateLocationsFromiOS(locations)
            }
        }
    }
    
    private func updateLocationsFromWatchConnectivity() {
        let receivedLocations = watchConnectivity.receivedLocations
        guard !receivedLocations.isEmpty else { return }
        
        let newLocations = receivedLocations.map { $0.toLegacyLocation() }
        guard newLocations != availableLocations else { return }
        
        print("LocationManager: Received \(newLocations.count) locations from connectivity")
        availableLocations = newLocations
        cacheLocations(receivedLocations)
        
        let receivedIndex = watchConnectivity.selectedLocationIndex
        if receivedIndex != selectedLocationIndex && receivedIndex < availableLocations.count {
            selectedLocationIndex = receivedIndex
        }
        
        validateSelectedIndex()
        isSyncingWithiOS = false
        exitCellularMode() // Successfully received data, exit cellular mode
        requestComplicationRefresh()
    }
    
    private func updateLocationsFromiOS(_ configurableLocations: [SharedConfigurableLocation]) {
        let newLocations = configurableLocations.map { $0.toLegacyLocation() }
        guard newLocations != availableLocations else { return }
        
        print("LocationManager: Updated \(newLocations.count) locations from iOS")
        availableLocations = newLocations
        cacheLocations(configurableLocations)
        validateSelectedIndex()
        isSyncingWithiOS = false
        exitCellularMode() // Successfully received data, exit cellular mode
        requestComplicationRefresh()
    }
    
    private func getDefaultLocations() -> [Location] {
        return [
            Location(
                name: "Houston",
                apiKey: "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d",
                applicationKey: "F82C021251403B115F393CE6FD04C895",
                macAddress: "A0:A3:B3:7B:28:8B"
            ),
            Location(
                name: "Valle Dorado",
                apiKey: "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d",
                applicationKey: "F82C021251403B115F393CE6FD04C895",
                macAddress: "DC:DA:0C:F6:05:3C"
            )
        ]
    }
    
    // MARK: - Location Navigation
    
    var currentLocation: Location {
        guard !availableLocations.isEmpty else {
            return getDefaultLocation()
        }
        
        let safeIndex = min(selectedLocationIndex, availableLocations.count - 1)
        return availableLocations[safeIndex]
    }
    
    private func getDefaultLocation() -> Location {
        return Location(
            name: "Default",
            apiKey: "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d",
            applicationKey: "F82C021251403B115F393CE6FD04C895",
            macAddress: "A0:A3:B3:7B:28:8B"
        )
    }
    
    func nextLocation() {
        guard !availableLocations.isEmpty else { return }
        selectedLocationIndex = (selectedLocationIndex + 1) % availableLocations.count
        WKInterfaceDevice.current().play(.click)
    }
    
    func previousLocation() {
        guard !availableLocations.isEmpty else { return }
        selectedLocationIndex = (selectedLocationIndex - 1 + availableLocations.count) % availableLocations.count
        WKInterfaceDevice.current().play(.click)
    }
    
    // MARK: - Utility
    
    private func validateSelectedIndex() {
        if availableLocations.isEmpty {
            selectedLocationIndex = 0
        } else if selectedLocationIndex >= availableLocations.count {
            selectedLocationIndex = 0
        }
    }
    
    private func requestComplicationRefresh() {
        writeCurrentLocationToAppGroup()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func writeCurrentLocationToAppGroupPublic() {
        writeCurrentLocationToAppGroup()
    }

    private func writeCurrentLocationToAppGroup() {
        let loc = currentLocation
        let defaults = UserDefaults(suiteName: "group.com.nettervile.pwsview")
        defaults?.set(loc.name, forKey: "complication.locationName")
        defaults?.set(loc.apiKey, forKey: "complication.apiKey")
        defaults?.set(loc.applicationKey, forKey: "complication.applicationKey")
        defaults?.set(loc.macAddress, forKey: "complication.macAddress")
    }
    
    // MARK: - Manual User Actions
    
    func forceSyncWithiOS() {
        print("LocationManager: User requested manual sync")
        requestSingleSync()
    }
    
    /// Handle background connectivity updates from WKWatchConnectivityRefreshBackgroundTask
    func handleBackgroundConnectivityUpdate() {
        print("LocationManager: Handling background connectivity update")
        
        // Check if we received any new data during background connectivity
        let receivedLocations = watchConnectivity.receivedLocations
        if !receivedLocations.isEmpty {
            updateLocationsFromWatchConnectivity()
        }
        
        // Post notification that locations might have been updated
        NotificationCenter.default.post(
            name: Notification.Name("LocationsUpdatedFromiOS"), 
            object: receivedLocations
        )
    }
    
    // MARK: - Status Helpers
    
    var connectivityStatus: String {
        if isCellularMode {
            return "Cellular Mode"
        } else if isSyncingWithiOS {
            return "Syncing..."
        } else if WCSession.isSupported() && WCSession.default.isReachable {
            return "Connected"
        } else {
            return "Disconnected"
        }
    }
    
    var shouldShowCellularIndicator: Bool {
        return isCellularMode
    }
    
    var cacheAge: String? {
        guard let lastSync = lastSuccessfulSync else { return nil }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastSync, relativeTo: Date())
    }
}