//
//  AppDelegate.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import WatchKit
import Foundation
import WidgetKit

class AppDelegate: NSObject, WKApplicationDelegate {
    
    func applicationDidFinishLaunching() {
        print("AppDelegate: Application did finish launching")
        
        // Schedule background refresh
        scheduleBackgroundRefresh()
        
        // Write location data to App Group for widget extension
        LocationManager.shared.writeCurrentLocationToAppGroupPublic()
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    func applicationDidBecomeActive() {
        print("AppDelegate: Application did become active")
        WidgetCenter.shared.reloadAllTimelines()
    }

    func applicationWillResignActive() {
        print("AppDelegate: Application will resign active")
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
        // Write current location to App Group so the widget extension can fetch fresh data
        LocationManager.shared.writeCurrentLocationToAppGroupPublic()
        WidgetCenter.shared.reloadAllTimelines()
        scheduleBackgroundRefresh()
        task.setTaskCompletedWithSnapshot(false)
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
    

}