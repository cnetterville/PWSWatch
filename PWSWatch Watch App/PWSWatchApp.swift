//
//  PWSWatchApp.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import SwiftUI
import WatchKit

@main
struct PWSWatch_Watch_AppApp: App {
    @WKApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @StateObject private var weatherViewModel = WeatherViewModel()

    init() {
        print("App initializing...")
        _ = LocationManager.shared
        _ = WeatherService.shared
        print("App initialized")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(weatherViewModel)
        }
    }
}