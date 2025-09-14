//
//  ConfigurableLocation.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import Foundation

public struct ConfigurableLocation: Identifiable, Codable, Hashable {
    public let id: UUID
    public let name: String
    public let apiKey: String
    public let applicationKey: String
    public let macAddress: String
    
    public init(
        id: UUID = UUID(),
        name: String,
        apiKey: String,
        applicationKey: String,
        macAddress: String
    ) {
        self.id = id
        self.name = name
        self.apiKey = apiKey
        self.applicationKey = applicationKey
        self.macAddress = macAddress
    }
}

// Extension to convert to Legacy Location model for compatibility
extension ConfigurableLocation {
    public func toLegacyLocation() -> Location {
        return Location(
            name: name,
            apiKey: apiKey,
            applicationKey: applicationKey,
            macAddress: macAddress
        )
    }
}

// Legacy Location struct for backward compatibility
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
}