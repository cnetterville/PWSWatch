//
//  AppDelegate.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import WatchKit
import ClockKit
import Foundation

class AppDelegate: NSObject, WKApplicationDelegate {
    
    func applicationDidFinishLaunching() {
        print("AppDelegate: Application did finish launching")
        
        // Initialize the independent complication update system
        _ = ComplicationUpdateManager.shared
        
        // Schedule initial background refresh
        scheduleBackgroundRefresh()
        
        // Request complication timeline reload
        reloadActiveComplications()
    }
    
    func applicationDidBecomeActive() {
        print("AppDelegate: Application did become active")
        
        // Post notification for UpdateManager
        NotificationCenter.default.post(name: Notification.Name("AppDidBecomeActive"), object: nil)
        
        // Handle main app updates
        UpdateManager.shared.handleAppBecameActive()
        
        // Check if complications need independent update
        if ComplicationUpdateManager.shared.complicationsNeedUpdate {
            ComplicationUpdateManager.shared.updateComplicationsNow()
        }
    }
    
    func applicationWillResignActive() {
        print("AppDelegate: Application will resign active")
        
        // Post notification for UpdateManager
        NotificationCenter.default.post(name: Notification.Name("AppWillResignActive"), object: nil)
        
        // Handle app going to background
        UpdateManager.shared.handleAppWillResignActive()
        
        // Schedule independent complication updates
        ComplicationUpdateManager.shared.scheduleNextComplicationUpdate()
        
        // Schedule next background refresh
        scheduleBackgroundRefresh()
    }
    
    // MARK: - Background Refresh
    
    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        print("AppDelegate: Handling \(backgroundTasks.count) background tasks")
        
        for task in backgroundTasks {
            switch task {
            case let appRefreshTask as WKApplicationRefreshBackgroundTask:
                handleAppRefreshBackgroundTask(appRefreshTask)
                
            case let snapshotTask as WKSnapshotRefreshBackgroundTask:
                handleSnapshotRefreshBackgroundTask(snapshotTask)
                
            case let connectivityTask as WKWatchConnectivityRefreshBackgroundTask:
                handleConnectivityBackgroundTask(connectivityTask)
                
            case let urlSessionTask as WKURLSessionRefreshBackgroundTask:
                handleURLSessionBackgroundTask(urlSessionTask)
                
            default:
                print("AppDelegate: Unknown background task: \(task)")
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }
    
    private func handleAppRefreshBackgroundTask(_ task: WKApplicationRefreshBackgroundTask) {
        print("AppDelegate: Handling app refresh background task")
        
        // For now, handle both complication and general app updates
        // In the future, we could add logic to distinguish between them
        Task {
            // Handle complication updates first (they're more frequent)
            await ComplicationUpdateManager.shared.handleComplicationBackgroundRefresh()
            
            // Then handle general app updates
            await UpdateManager.shared.handleBackgroundRefresh()
            
            DispatchQueue.main.async {
                print("AppDelegate: Background task completed")
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }
    
    private func handleSnapshotRefreshBackgroundTask(_ task: WKSnapshotRefreshBackgroundTask) {
        print("AppDelegate: Handling snapshot refresh background task")
        
        // Update UI for snapshot
        DispatchQueue.main.async {
            task.setTaskCompletedWithSnapshot(true)
        }
    }
    
    private func handleConnectivityBackgroundTask(_ task: WKWatchConnectivityRefreshBackgroundTask) {
        print("AppDelegate: Handling connectivity background task")
        
        // Handle Watch Connectivity updates
        LocationManager.shared.handleBackgroundConnectivityUpdate()
        
        DispatchQueue.main.async {
            task.setTaskCompletedWithSnapshot(false)
        }
    }
    
    private func handleURLSessionBackgroundTask(_ task: WKURLSessionRefreshBackgroundTask) {
        print("AppDelegate: Handling URL session background task")
        
        // Handle any background URL session completions
        DispatchQueue.main.async {
            task.setTaskCompletedWithSnapshot(false)
        }
    }
    
    // MARK: - Helper Methods
    
    private func scheduleBackgroundRefresh() {
        // Schedule background refresh for weather updates
        let refreshDate = Date().addingTimeInterval(20 * 60) // 20 minutes
        
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: refreshDate,
            userInfo: nil
        ) { error in
            if let error = error {
                print("AppDelegate: Failed to schedule background refresh: \(error)")
            } else {
                print("AppDelegate: Scheduled background refresh for: \(refreshDate)")
            }
        }
    }
    
    private func reloadActiveComplications() {
        let server = CLKComplicationServer.sharedInstance()
        
        guard let activeComplications = server.activeComplications else {
            print("AppDelegate: No active complications to reload")
            return
        }
        
        print("AppDelegate: Reloading \(activeComplications.count) active complications")
        for complication in activeComplications {
            server.reloadTimeline(for: complication)
        }
    }
}