//
//  ConfigurationManager.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import Foundation
import Combine

public class ConfigurationManager: ObservableObject {
    public static let shared = ConfigurationManager()
    
    @Published public private(set) var locations: [ConfigurableLocation] = []
    
    private let userDefaults: UserDefaults
    private let locationsKey = "configured_locations"
    private let watchConnectivity = WatchConnectivityManager.shared
    
    // Use standard UserDefaults for iOS app
    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadLocations()
    }
    
    // MARK: - Location Management
    
    public func addLocation(_ location: ConfigurableLocation) {
        locations.append(location)
        saveLocations()
        // Sync with Watch
        watchConnectivity.sendLocationsToWatch(locations)
    }
    
    public func removeLocations(at offsets: IndexSet) {
        let indices = Array(offsets).sorted(by: >)
        for index in indices {
            if index < locations.count {
                locations.remove(at: index)
            }
        }
        saveLocations()
        // Sync with Watch
        watchConnectivity.sendLocationsToWatch(locations)
    }
    
    public func updateLocation(_ location: ConfigurableLocation) {
        if let index = locations.firstIndex(where: { $0.id == location.id }) {
            locations[index] = location
            saveLocations()
            // Sync with Watch
            watchConnectivity.sendLocationsToWatch(locations)
        }
    }
    
    public func moveLocations(from source: IndexSet, to destination: Int) {
        let sourceIndices = Array(source).sorted()
        let elementsToMove = sourceIndices.map { locations[$0] }
        
        // Remove elements (in reverse order to maintain indices)
        for index in sourceIndices.reversed() {
            locations.remove(at: index)
        }
        
        // Calculate adjusted destination
        let adjustedDestination = destination - sourceIndices.filter { $0 < destination }.count
        
        // Insert elements at new position
        for (offset, element) in elementsToMove.enumerated() {
            locations.insert(element, at: adjustedDestination + offset)
        }
        
        saveLocations()
        // Sync with Watch
        watchConnectivity.sendLocationsToWatch(locations)
    }
    
    // MARK: - Legacy Compatibility
    
    public func getLegacyLocations() -> [Location] {
        return locations.map { $0.toLegacyLocation() }
    }
    
    public func getSelectedLocationIndex() -> Int {
        return userDefaults.integer(forKey: "SelectedLocationIndex")
    }
    
    public func setSelectedLocationIndex(_ index: Int) {
        userDefaults.set(index, forKey: "SelectedLocationIndex")
        // Sync with Watch
        watchConnectivity.sendSelectedLocationIndex(index)
    }
    
    // MARK: - Persistence
    
    private func loadLocations() {
        if let data = userDefaults.data(forKey: locationsKey),
           let decodedLocations = try? JSONDecoder().decode([ConfigurableLocation].self, from: data) {
            locations = decodedLocations
            // Sync with Watch after loading
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.watchConnectivity.sendLocationsToWatch(self.locations)
            }
        } else {
            // If no saved locations, create default ones
            createDefaultLocations()
        }
    }
    
    private func saveLocations() {
        if let data = try? JSONEncoder().encode(locations) {
            userDefaults.set(data, forKey: locationsKey)
        }
    }
    
    private func createDefaultLocations() {
        let defaultLocations = [
            ConfigurableLocation(
                name: "Houston",
                apiKey: "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d",
                applicationKey: "F82C021251403B115F393CE6FD04C895",
                macAddress: "A0:A3:B3:7B:28:8B"
            ),
            ConfigurableLocation(
                name: "Valle Dorado",
                apiKey: "b1b9a2c8-4b80-4808-9e54-50d0ebe6871d",
                applicationKey: "F82C021251403B115F393CE6FD04C895",
                macAddress: "DC:DA:0C:F6:05:3C"
            )
        ]
        
        locations = defaultLocations
        saveLocations()
        
        // Sync with Watch
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.watchConnectivity.sendLocationsToWatch(self.locations)
        }
    }
}