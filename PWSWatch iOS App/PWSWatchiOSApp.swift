//
//  PWSWatchiOSApp.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import SwiftUI

@main
struct PWSWatchiOSApp: App {
    // Initialize ConfigurationManager early to ensure data is written to shared UserDefaults
    @StateObject private var configurationManager = ConfigurationManager.shared
    
    init() {
        // Force initialization of ConfigurationManager on app startup
        // This ensures default locations are created and saved if none exist
        _ = ConfigurationManager.shared
        
        print("DEBUG: iOS app initialized, ConfigurationManager ready")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(configurationManager)
        }
    }
}