//
//  Location.swift
//  PWSWatch Watch App
//
//  Created by Assistant on 2025.
//

import Foundation
// TODO: Re-enable after making framework watchOS compatible: import PWSWatchShared

public struct Location: Identifiable, Equatable {
    public let id = UUID()
    public let name: String
    public let apiKey: String
    public let applicationKey: String
    public let macAddress: String
    
    public init(name: String, apiKey: String, applicationKey: String, macAddress: String) {
        self.name = name
        self.apiKey = apiKey
        self.applicationKey = applicationKey
        self.macAddress = macAddress
    }
    
    // Legacy compatibility - now uses Watch Connectivity instead of shared UserDefaults
    public static var allLocations: [Location] {
        // Check if we have locations from Watch Connectivity
        let connectivityManager = WatchConnectivityManager.shared
        if !connectivityManager.receivedLocations.isEmpty {
            let legacyLocations = connectivityManager.receivedLocations.map { $0.toLegacyLocation() }
            print("DEBUG Location.allLocations: Using \(legacyLocations.count) locations from Watch Connectivity")
            return legacyLocations
        }
        
        print("DEBUG Location.allLocations: No Watch Connectivity data, using defaults")
        return defaultLocations
    }
    
    // Default locations for fallback (if no configuration exists)
    private static let defaultLocations: [Location] = [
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
    
    // Backward compatibility properties (deprecated, but kept for compatibility)
    public static let houston = defaultLocations[0]
    public static let valleDorado = defaultLocations[1]
}