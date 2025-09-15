//
//  UpdateManager+Debug.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import Foundation

#if DEBUG
extension UpdateManager {
    
    /// Get detailed debug information about the update system
    func getDebugInfo() -> String {
        let info = [
            "=== UpdateManager Debug Info ===",
            "Last Update: \(lastUpdateTime?.description ?? "Never")",
            "Currently Updating: \(isUpdating)",
            "Needs Update: \(needsUpdate)",
            "Data is Stale: \(isDataStale)",
            "Time Since Last Update: \(timeSinceLastUpdate())",
            "Update Error: \(updateError?.localizedDescription ?? "None")",
            "==============================="
        ]
        return info.joined(separator: "\n")
    }
    
    /// Print debug information to console
    func printDebugInfo() {
        print(getDebugInfo())
    }
    
    /// Force a debug update (only available in debug builds)
    func debugForceUpdate() {
        requestUpdate(force: true, reason: "Debug force update")
    }
    
    /// Simulate background refresh for testing
    func debugSimulateBackgroundRefresh() {
        Task {
            await handleBackgroundRefresh()
        }
    }
}
#endif