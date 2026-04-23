//
//  WatchConnectivityManager.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import Foundation
import WatchConnectivity
import Combine

// Shared location structure for Watch Connectivity
struct SharedConfigurableLocation: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
    let apiKey: String
    let applicationKey: String
    let macAddress: String
    
    init(name: String, apiKey: String, applicationKey: String, macAddress: String) {
        self.id = UUID()
        self.name = name
        self.apiKey = apiKey
        self.applicationKey = applicationKey
        self.macAddress = macAddress
    }
    
    func toLegacyLocation() -> Location {
        return Location(
            name: name,
            apiKey: apiKey,
            applicationKey: applicationKey,
            macAddress: macAddress
        )
    }
}

class WatchConnectivityManager: NSObject, ObservableObject {
    static let shared = WatchConnectivityManager()
    
    @Published var receivedLocations: [SharedConfigurableLocation] = []
    @Published var selectedLocationIndex: Int = 0
    @Published var weatherDataCache: [String: WeatherData] = [:]
    
    private var lastRequestTime: Date = .distantPast
    
    private override init() {
        super.init()
        
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }
    
    // MARK: - Request Data from iOS
    
    func requestLocationsFromiOS() {
        // Rate limit requests to avoid spam
        let timeSinceLastRequest = Date().timeIntervalSince(lastRequestTime)
        guard timeSinceLastRequest > 10.0 else { return }
        
        guard WCSession.default.isReachable else { return }
        
        lastRequestTime = Date()
        
        let message = [
            "request": "locations",
            "timestamp": Date().timeIntervalSince1970
        ] as [String: Any]
        
        WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
    }
    
    func sendSelectedLocationIndex(_ index: Int) {
        let message = [
            "selectedLocationIndex": index,
            "timestamp": Date().timeIntervalSince1970
        ] as [String: Any]
        
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
        }
    }
}

// MARK: - WCSessionDelegate

extension WatchConnectivityManager: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            if activationState == .activated {
                // Request current locations when connection is established
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.requestLocationsFromiOS()
                }
            }
        }
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        DispatchQueue.main.async {
            self.processMessage(message)
        }
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any], replyHandler: @escaping ([String : Any]) -> Void) {
        DispatchQueue.main.async {
            self.processMessage(message)
        }
        
        // Reply with acknowledgment
        replyHandler([
            "status": "received",
            "locationsCount": receivedLocations.count
        ])
    }
    
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        DispatchQueue.main.async {
            self.processMessage(applicationContext)
        }
    }
    
    private func processMessage(_ message: [String: Any]) {
        var shouldNotify = false
        
        if let locationsData = message["locations"] as? Data {
            if processReceivedLocations(locationsData) {
                shouldNotify = true
            }
        }
        
        if let weatherData = message["weatherData"] as? Data,
           let locationIdentifier = message["locationIdentifier"] as? String {
            do {
                let decoder = JSONDecoder()
                let weather = try decoder.decode(WeatherData.self, from: weatherData)
                
                // Use locationIdentifier (now macAddress) as the key
                self.weatherDataCache[locationIdentifier] = weather
                shouldNotify = true
                
            } catch {
                print("WatchConnectivityManager: Error decoding weather data")
            }
        }
        
        if let selectedIndex = message["selectedLocationIndex"] as? Int {
            if selectedIndex != self.selectedLocationIndex {
                self.selectedLocationIndex = selectedIndex
                shouldNotify = true
            }
        }
        
        // Only notify if something actually changed
        if shouldNotify {
            self.objectWillChange.send()
        }
    }
    
    private func processReceivedLocations(_ data: Data) -> Bool {
        do {
            let decoder = JSONDecoder()
            let locations = try decoder.decode([SharedConfigurableLocation].self, from: data)
            
            // Only update if different
            guard locations != self.receivedLocations else {
                return false
            }
            
            self.receivedLocations = locations
            
            // Notify LocationManager about the update
            NotificationCenter.default.post(
                name: Notification.Name("LocationsUpdatedFromiOS"),
                object: locations
            )
            
            return true
            
        } catch {
            return false
        }
    }
}