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
        // Initialize key components
        _ = ComplicationDataProvider.shared
        _ = ComplicationController()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(weatherViewModel)
                .onAppear {
                    // Force complication registration after app appears
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        forceComplicationRegistration()
                        scheduleBackgroundRefresh()
                    }
                }
        }
        .backgroundTask(.appRefresh("weather-update")) {
            await handleBackgroundRefresh()
        }
    }
    
    private func forceComplicationRegistration() {
        let server = CLKComplicationServer.sharedInstance()
        
        if let activeComplications = server.activeComplications {
            for complication in activeComplications {
                server.reloadTimeline(for: complication)
                server.extendTimeline(for: complication)
            }
        }
    }
    
    private func scheduleBackgroundRefresh() {
        // Schedule background refresh every 30 minutes for complication updates
        let refreshDate = Date().addingTimeInterval(30 * 60) // 30 minutes from now
        
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: refreshDate,
            userInfo: nil
        ) { error in
            if let error = error {
                print("Failed to schedule background refresh: \(error)")
            } else {
                print("Successfully scheduled background refresh for: \(refreshDate)")
            }
        }
    }
    
    private func handleBackgroundRefresh() async {
        print("Background refresh triggered")
        
        await withCheckedContinuation { continuation in
            weatherViewModel.handleBackgroundRefresh()
            ComplicationDataProvider.shared.handleBackgroundRefresh()
            
            // Schedule the next refresh after handling this one
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                self.scheduleBackgroundRefresh()
            }
            
            continuation.resume()
        }
    }
}