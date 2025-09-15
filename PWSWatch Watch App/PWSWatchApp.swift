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
        
        // Finally initialize the UpdateManager (which coordinates everything)
        _ = UpdateManager.shared
        
        print("App initialized with centralized update management")
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(weatherViewModel)
                .onAppear {
                    handleAppLaunch()
                }
                .onReceive(NotificationCenter.default.publisher(for: WKApplication.didBecomeActiveNotification)) { _ in
                    UpdateManager.shared.handleAppBecameActive()
                }
                .onReceive(NotificationCenter.default.publisher(for: WKApplication.willResignActiveNotification)) { _ in
                    UpdateManager.shared.handleAppWillResignActive()
                }
        }
        .backgroundTask(.appRefresh("weather-update")) {
            await UpdateManager.shared.handleBackgroundRefresh()
        }
    }
    
    private func handleAppLaunch() {
        print("App launched - setting up initial state")
        
        // Brief delay to ensure all systems are ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // Force complication registration
            self.ensureComplicationsRegistered()
            
            // Trigger initial update if needed
            UpdateManager.shared.requestUpdate(force: false, reason: "App launch")
        }
    }
    
    private func ensureComplicationsRegistered() {
        let server = CLKComplicationServer.sharedInstance()
        
        guard let activeComplications = server.activeComplications else {
            print("No active complications found")
            return
        }
        
        print("Ensuring \(activeComplications.count) complications are properly registered")
        for complication in activeComplications {
            server.reloadTimeline(for: complication)
            server.extendTimeline(for: complication)
        }
    }
}

// MARK: - App Lifecycle Notifications

extension PWSWatch_Watch_AppApp {
    
    /// Post custom notifications for app lifecycle events
    private func postAppLifecycleNotification(_ name: String) {
        NotificationCenter.default.post(name: Notification.Name(name), object: nil)
    }
}