# Xcode Project Configuration Guide

Follow these steps **exactly** to add the iOS companion app and shared framework to your existing PWSWatch project.

## Step 1: Add Shared Framework Target

1. **Open your PWSWatch project in Xcode**
2. **In the Project Navigator, right-click on your project name (PWSWatch)**
3. **Select "Add Target..."**
4. **Choose "iOS" tab at the top**
5. **Select "Framework" and click Next**
6. **Configure the framework:**
   - Product Name: `PWSWatchShared`
   - Language: Swift
   - Bundle Identifier: `com.yourcompany.pwswatch.shared` (use your actual bundle ID prefix)
7. **Click Finish**

## Step 2: Add iOS App Target

1. **Right-click on your project name again**
2. **Select "Add Target..."**
3. **Choose "iOS" tab**
4. **Select "App" and click Next**
5. **Configure the app:**
   - Product Name: `PWSWatch iOS App`
   - Interface: SwiftUI
   - Language: Swift
   - Bundle Identifier: `com.yourcompany.pwswatch.ios` (use your actual bundle ID prefix)
   - Use Core Data: NO
   - Include Tests: NO (optional)
6. **Click Finish**

## Step 3: Move Files to Correct Targets

### 3.1 Move Shared Files to Framework

1. **Select all files in the `Shared/` folder**
2. **In the File Inspector (right sidebar), under "Target Membership":**
   - ✅ Check `PWSWatchShared`
   - ❌ Uncheck everything else

### 3.2 Move iOS App Files to iOS Target

1. **Select all files in the `PWSWatch iOS App/` folder**
2. **In the File Inspector, under "Target Membership":**
   - ✅ Check `PWSWatch iOS App`
   - ❌ Uncheck everything else

## Step 4: Configure Framework Dependencies

### 4.1 Link Shared Framework to iOS App

1. **Select your project in navigator**
2. **Select the `PWSWatch iOS App` target**
3. **Go to "Build Phases" tab**
4. **Expand "Link Binary With Libraries"**
5. **Click the "+" button**
6. **Select `PWSWatchShared.framework`**
7. **Click Add**

### 4.2 Link Shared Framework to Watch App

1. **Select the `PWSWatch Watch App` target**
2. **Go to "Build Phases" tab**
3. **Expand "Link Binary With Libraries"**
4. **Click the "+" button**
5. **Select `PWSWatchShared.framework`**
6. **Click Add**

## Step 5: Configure App Groups (Required for Data Syncing)

### 5.1 Enable App Groups for iOS App

1. **Select `PWSWatch iOS App` target**
2. **Go to "Signing & Capabilities" tab**
3. **Click "+ Capability" button**
4. **Add "App Groups"**
5. **Click "+" to add a new container**
6. **Enter: `group.com.yourcompany.pwswatch` (replace with your bundle ID)**
7. **Make sure it's checked ✅**

### 5.2 Enable App Groups for Watch App

1. **Select `PWSWatch Watch App` target**
2. **Go to "Signing & Capabilities" tab**
3. **Click "+ Capability" button**
4. **Add "App Groups"**
5. **Check the SAME App Group: `group.com.yourcompany.pwswatch` ✅**

## Step 6: Update Code with Imports

### 6.1 Update Watch App Location.swift

Replace the TODO comment with the actual ConfigurationManager code: