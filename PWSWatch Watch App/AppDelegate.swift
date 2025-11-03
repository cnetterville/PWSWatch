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
        
        // Start the complication update system
        ComplicationUpdateManager.shared.start()
        
        // Schedule background refresh
        scheduleBackgroundRefresh()
        
        // Reload complications
        reloadActiveComplications()
    }
    
    func applicationDidBecomeActive() {
        print("AppDelegate: Application did become active")
        
        // Check if complications need update
        if ComplicationUpdateManager.shared.complicationsNeedUpdate {
            ComplicationUpdateManager.shared.updateComplicationsNow()
        }
    }
    
    func applicationWillResignActive() {
        print("AppDelegate: Application will resign active")
        
        // Schedule complication updates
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
        
        Task {
            // Handle complication updates in background
            await ComplicationUpdateManager.shared.handleComplicationBackgroundRefresh()
            
            DispatchQueue.main.async {
                print("AppDelegate: Background task completed")
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }
    
    private func handleSnapshotRefreshBackgroundTask(_ task: WKSnapshotRefreshBackgroundTask) {
        print("AppDelegate: Handling snapshot refresh background task")
        task.setTaskCompletedWithSnapshot(true)
    }
    
    private func handleConnectivityBackgroundTask(_ task: WKWatchConnectivityRefreshBackgroundTask) {
        print("AppDelegate: Handling connectivity background task")
        LocationManager.shared.handleBackgroundConnectivityUpdate()
        task.setTaskCompletedWithSnapshot(false)
    }
    
    private func handleURLSessionBackgroundTask(_ task: WKURLSessionRefreshBackgroundTask) {
        print("AppDelegate: Handling URL session background task")
        task.setTaskCompletedWithSnapshot(false)
    }
    
    // MARK: - Helper Methods
    
    private func scheduleBackgroundRefresh() {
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