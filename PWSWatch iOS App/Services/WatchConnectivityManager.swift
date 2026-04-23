//
//  WatchConnectivityManager.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import Foundation
import WatchConnectivity
import Combine

class WatchConnectivityManager: NSObject, ObservableObject {
    static let shared = WatchConnectivityManager()
    
    @Published var isConnected: Bool = false
    @Published var isPaired: Bool = false
    @Published var isReachable: Bool = false
    
    private override init() {
        super.init()
        
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
            print("DEBUG iOS: WatchConnectivity session activated")
            updateConnectionStatus()
        } else {
            print("DEBUG iOS: WatchConnectivity not supported")
        }
    }
    
    private func updateConnectionStatus() {
        DispatchQueue.main.async {
            let session = WCSession.default
            self.isPaired = session.isPaired
            self.isReachable = session.isReachable
            self.isConnected = session.isPaired && session.isWatchAppInstalled
        }
    }
    
    // MARK: - Send Data to Watch
    
    func sendLocationsToWatch(_ locations: [ConfigurableLocation]) {
        guard WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else {
            print("DEBUG iOS: Watch not paired or app not installed")
            return
        }
        
        do {
            let encoder = JSONEncoder()
            let locationsData = try encoder.encode(locations)
            
            let message = [
                "locations": locationsData,
                "timestamp": Date().timeIntervalSince1970
            ] as [String: Any]
            
            print("DEBUG iOS: Sending \(locations.count) locations to Watch...")
            
            if WCSession.default.isReachable {
                // Watch is reachable - send immediately with higher priority
                WCSession.default.sendMessage(message, replyHandler: { reply in
                    print("DEBUG iOS: Watch replied: \(reply)")
                }, errorHandler: { error in
                    print("DEBUG iOS: Error sending message: \(error)")
                    // Fallback to context update if message fails
                    self.updateWatchContext(with: locations)
                })
            } else {
                // Watch not reachable - use context update (persistent)
                print("DEBUG iOS: Watch not reachable, using context update")
                updateWatchContext(with: locations)
            }
            
        } catch {
            print("DEBUG iOS: Error encoding locations: \(error)")
        }
    }
    
    func sendWeatherDataToWatch(_ weatherData: WeatherData, for location: ConfigurableLocation) {
        guard WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else {
            return
        }
        
        do {
            let encoder = JSONEncoder()
            let weatherData = try encoder.encode(weatherData)
            
            let message = [
                "weatherData": weatherData,
                "locationIdentifier": location.macAddress,
                "timestamp": Date().timeIntervalSince1970
            ] as [String: Any]
            
            if WCSession.default.isReachable {
                WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: { error in
                    print("DEBUG iOS: Error sending weather data: \(error)")
                })
            }
        } catch {
            print("DEBUG iOS: Error encoding weather data: \(error)")
        }
    }
    
    func sendSelectedLocationIndex(_ index: Int) {
        guard WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else {
            return
        }
        
        let message = [
            "selectedLocationIndex": index,
            "timestamp": Date().timeIntervalSince1970
        ] as [String: Any]
        
        print("DEBUG iOS: Sending selected location index \(index) to Watch...")
        
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: { error in
                print("DEBUG iOS: Error sending selected index: \(error)")
            })
        }
        
        // Also update in context for persistence
        do {
            try WCSession.default.updateApplicationContext([
                "selectedLocationIndex": index,
                "timestamp": Date().timeIntervalSince1970
            ])
            print("DEBUG iOS: Updated context with selected index")
        } catch {
            print("DEBUG iOS: Error updating context with selected index: \(error)")
        }
    }
    
    private func updateWatchContext(with locations: [ConfigurableLocation]) {
        do {
            let encoder = JSONEncoder()
            let locationsData = try encoder.encode(locations)
            
            let context = [
                "locations": locationsData,
                "timestamp": Date().timeIntervalSince1970
            ] as [String: Any]
            
            try WCSession.default.updateApplicationContext(context)
            print("DEBUG iOS: Updated Watch context with \(locations.count) locations")
            
        } catch {
            print("DEBUG iOS: Error updating Watch context: \(error)")
        }
    }
    
    // MARK: - Manual Sync
    
    func performManualSync() {
        print("DEBUG iOS: Performing manual sync to Watch")
        let locations = ConfigurationManager.shared.locations
        let selectedIndex = ConfigurationManager.shared.getSelectedLocationIndex()
        
        sendLocationsToWatch(locations)
        sendSelectedLocationIndex(selectedIndex)
        
        // Also fetch and send weather data for each location
        for location in locations {
            WeatherService.shared.fetchWeatherData(for: location.toLegacyLocation()) { [weak self] result in
                switch result {
                case .success(let weatherData):
                    self?.sendWeatherDataToWatch(weatherData, for: location)
                case .failure(let error):
                    print("DEBUG iOS: Error fetching weather data for manual sync: \(error)")
                }
            }
        }
        
        // Also force context update for persistence
        updateWatchContext(with: locations)
    }
}

// MARK: - WCSessionDelegate

extension WatchConnectivityManager: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            if let error = error {
                print("DEBUG iOS: WatchConnectivity activation failed: \(error)")
            } else {
                print("DEBUG iOS: WatchConnectivity activated with state: \(activationState.rawValue)")
                self.updateConnectionStatus()
                
                // Send current locations when connection is established
                let locations = ConfigurationManager.shared.locations
                if !locations.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        self.sendLocationsToWatch(locations)
                    }
                }
            }
        }
    }
    
    func sessionDidBecomeInactive(_ session: WCSession) {
        print("DEBUG iOS: WatchConnectivity session became inactive")
        DispatchQueue.main.async {
            self.updateConnectionStatus()
        }
    }
    
    func sessionDidDeactivate(_ session: WCSession) {
        print("DEBUG iOS: WatchConnectivity session deactivated")
        DispatchQueue.main.async {
            self.updateConnectionStatus()
        }
        // Reactivate the session
        session.activate()
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any], replyHandler: @escaping ([String : Any]) -> Void) {
        print("DEBUG iOS: Received message from Watch: \(message)")
        
        DispatchQueue.main.async {
            self.updateConnectionStatus()
        }
        
        // Handle requests from Watch
        if message["request"] as? String == "locations" {
            print("DEBUG iOS: Watch requested locations")
            let locations = ConfigurationManager.shared.locations
            self.sendLocationsToWatch(locations)
            
            let selectedIndex = ConfigurationManager.shared.getSelectedLocationIndex()
            self.sendSelectedLocationIndex(selectedIndex)
            
            // Also fetch and send weather data for each location
            for location in locations {
                WeatherService.shared.fetchWeatherData(for: location.toLegacyLocation()) { [weak self] result in
                    switch result {
                    case .success(let weatherData):
                        self?.sendWeatherDataToWatch(weatherData, for: location)
                    case .failure(let error):
                        print("DEBUG iOS: Error fetching weather data for watch request: \(error)")
                    }
                }
            }
        }
        
        // Handle selected location index updates from Watch
        if let selectedIndex = message["selectedLocationIndex"] as? Int {
            print("DEBUG iOS: Watch updated selected location index to \(selectedIndex)")
            ConfigurationManager.shared.setSelectedLocationIndex(selectedIndex)
        }
        
        // Reply with current data
        let locations = ConfigurationManager.shared.locations
        let selectedIndex = ConfigurationManager.shared.getSelectedLocationIndex()
        
        replyHandler([
            "locationsCount": locations.count,
            "selectedLocationIndex": selectedIndex,
            "status": "success"
        ])
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        // Handle messages without reply handler
        DispatchQueue.main.async {
            self.updateConnectionStatus()
        }
        
        if let selectedIndex = message["selectedLocationIndex"] as? Int {
            print("DEBUG iOS: Watch updated selected location index to \(selectedIndex)")
            ConfigurationManager.shared.setSelectedLocationIndex(selectedIndex)
        }
    }
    
    func sessionReachabilityDidChange(_ session: WCSession) {
        print("DEBUG iOS: Watch reachability changed to: \(session.isReachable)")
        DispatchQueue.main.async {
            self.updateConnectionStatus()
        }
    }
}