//
//  ConfigurationManager.swift
//  PWSWatchShared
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
    
    // Use App Group for syncing between iOS and Watch apps
    public init(userDefaults: UserDefaults = UserDefaults(suiteName: "group.com.curtisnetterville.pwswatch") ?? .standard) {
        self.userDefaults = userDefaults
        
        // Test App Group functionality
        testAppGroupAccess()
        
        loadLocations()
    }
    
    private func testAppGroupAccess() {
        // Write a test value
        let testKey = "shared_config_test"
        let testValue = "Shared ConfigurationManager can write: \(Date())"
        userDefaults.set(testValue, forKey: testKey)
        
        // Try to read it back
        if let readValue = userDefaults.string(forKey: testKey) {
            print("DEBUG Shared: App Group test PASSED - wrote and read: \(readValue)")
        } else {
            print("DEBUG Shared: App Group test FAILED - could not read back test value")
        }
    }
    
    // MARK: - Location Management
    
    public func addLocation(_ location: ConfigurableLocation) {
        locations.append(location)
        saveLocations()
    }
    
    public func removeLocations(at offsets: IndexSet) {
        // Convert IndexSet to array of indices in reverse order to avoid index shifting
        let indices = Array(offsets).sorted(by: >)
        for index in indices {
            if index < locations.count {
                locations.remove(at: index)
            }
        }
        saveLocations()
    }
    
    public func updateLocation(_ location: ConfigurableLocation) {
        if let index = locations.firstIndex(where: { $0.id == location.id }) {
            locations[index] = location
            saveLocations()
        }
    }
    
    public func moveLocations(from source: IndexSet, to destination: Int) {
        // Simple implementation of moving elements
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
    }
    
    // MARK: - Legacy Compatibility
    
    /// Returns locations converted to the legacy Location format for compatibility with existing code
    public func getLegacyLocations() -> [Location] {
        return locations.map { $0.toLegacyLocation() }
    }
    
    /// Gets the currently selected location index (for compatibility with existing LocationManager)
    public func getSelectedLocationIndex() -> Int {
        return userDefaults.integer(forKey: "SelectedLocationIndex")
    }
    
    /// Sets the selected location index (for compatibility with existing LocationManager)
    public func setSelectedLocationIndex(_ index: Int) {
        userDefaults.set(index, forKey: "SelectedLocationIndex")
    }
    
    // MARK: - Persistence
    
    private func loadLocations() {
        if let data = userDefaults.data(forKey: locationsKey),
           let decodedLocations = try? JSONDecoder().decode([ConfigurableLocation].self, from: data) {
            locations = decodedLocations
            print("DEBUG Shared: Loaded \(locations.count) locations from UserDefaults")
        } else {
            // If no saved locations, create default ones for backward compatibility
            print("DEBUG Shared: No saved locations found, creating defaults")
            createDefaultLocations()
        }
    }
    
    private func saveLocations() {
        if let data = try? JSONEncoder().encode(locations) {
            userDefaults.set(data, forKey: locationsKey)
            print("DEBUG Shared: Saved \(locations.count) locations to shared UserDefaults")
            print("DEBUG Shared: Data size: \(data.count) bytes")
            for (index, location) in locations.enumerated() {
                print("DEBUG Shared: Location \(index): \(location.name)")
            }
            
            // Verify the save by reading it back
            if let verifyData = userDefaults.data(forKey: locationsKey),
               let verifyLocations = try? JSONDecoder().decode([ConfigurableLocation].self, from: verifyData) {
                print("DEBUG Shared: Verification successful, can read back \(verifyLocations.count) locations")
            } else {
                print("DEBUG Shared: ERROR - Could not read back saved data!")
            }
        } else {
            print("DEBUG Shared: ERROR - Failed to encode locations to JSON")
        }
    }
    
    private func createDefaultLocations() {
        // Create default locations based on the existing hardcoded ones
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
    }
}