//
//  PWSWatchApp.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import SwiftUI
import ClockKit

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
    
    private func handleBackgroundRefresh() async {
        await withCheckedContinuation { continuation in
            weatherViewModel.handleBackgroundRefresh()
            ComplicationDataProvider.shared.handleBackgroundRefresh()
            continuation.resume()
        }
    }
}