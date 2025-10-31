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
        
        // Initialize components in the correct order to avoid circular dependencies
        // First initialize the basic services
        _ = LocationManager.shared
        _ = WeatherService.shared
        
        // Then initialize the data providers
        _ = ComplicationDataProvider.shared
        _ = ComplicationController()
        
        // Initialize independent complication update system
        _ = ComplicationUpdateManager.shared
        
        // Finally initialize the UpdateManager (which coordinates main app updates)
        _ = UpdateManager.shared
        
        print("App initialized with independent complication update system")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(weatherViewModel)
                .onAppear {
                    handleAppLaunch()
                }
        }
    }
    
    private func handleAppLaunch() {
        print("App launched - setting up initial state")
        
        // Brief delay to ensure all systems are ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // Force complication registration and timeline reload
            self.ensureComplicationsRegistered()
            
            // Trigger initial updates for both main app and complications
            UpdateManager.shared.requestUpdate(force: false, reason: "App launch")
            ComplicationUpdateManager.shared.updateComplicationsNow()
        }
    }
    
    private func ensureComplicationsRegistered() {
        let server = CLKComplicationServer.sharedInstance()
        
        guard let activeComplications = server.activeComplications else {
            print("No active complications found")
            return
        }
        
        print("Ensuring \(activeComplications.count) complications are properly registered for independent updates")
        for complication in activeComplications {
            server.reloadTimeline(for: complication)
            server.extendTimeline(for: complication)
        }
        
        // Schedule independent complication updates
        ComplicationUpdateManager.shared.scheduleNextComplicationUpdate()
    }
}