//
//  PWSWatchApp.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import SwiftUI
import ClockKit
import WatchKit

@main
struct PWSWatch_Watch_AppApp: App {
    @WKApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @StateObject private var weatherViewModel = WeatherViewModel()
    
    init() {
        print("App initializing...")
        
        // Initialize services in order
        _ = LocationManager.shared
        _ = WeatherService.shared
        _ = ComplicationController()
        _ = ComplicationDataProvider.shared
        _ = ComplicationUpdateManager.shared
        
        // _ = UpdateManager.shared
        
        print("App initialized")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(weatherViewModel)
        }
    }
}