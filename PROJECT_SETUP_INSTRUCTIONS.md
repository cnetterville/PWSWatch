# Project Setup Instructions

This document provides step-by-step instructions for setting up the iOS companion app and shared framework in your existing PWSWatch project.

## Step 1: Add iOS App Target

1. **In Xcode:**
   - Right-click your project in the navigator
   - Select "Add Target..."
   - Choose "iOS" → "App"
   - Configure:
     - Product Name: `PWSWatch iOS App`
     - Interface: SwiftUI
     - Language: Swift
     - Bundle Identifier: `com.yourcompany.pwswatch.ios` (replace with your actual domain)

2. **Copy iOS App Files:**
   - Copy all files from the `PWSWatch iOS App/` folder into your new target
   - Make sure to add them to the iOS app target (not the Watch app target)

## Step 2: Create Shared Framework

1. **Add Framework Target:**
   - Right-click your project in the navigator  
   - Select "Add Target..."
   - Choose "iOS" → "Framework"
   - Configure:
     - Product Name: `PWSWatchShared`
     - Language: Swift

2. **Add Shared Files:**
   - Copy all files from the `Shared/` folder into your shared framework target
   - Make sure these files are added to the PWSWatchShared framework target

## Step 3: Configure Target Dependencies

1. **Link iOS App to Shared Framework:**
   - Select your iOS app target
   - Go to "Build Phases" → "Link Binary With Libraries"
   - Add `PWSWatchShared.framework`

2. **Link Watch App to Shared Framework:**
   - Select your Watch app target
   - Go to "Build Phases" → "Link Binary With Libraries"  
   - Add `PWSWatchShared.framework`

## Step 4: Configure App Groups

1. **Enable App Groups Capability:**
   - Select your iOS app target
   - Go to "Signing & Capabilities"
   - Click "+" and add "App Groups"
   - Create/enable: `group.com.yourcompany.pwswatch`

2. **Add App Groups to Watch App:**
   - Select your Watch app target
   - Go to "Signing & Capabilities"
   - Click "+" and add "App Groups"
   - Enable the same App Group: `group.com.yourcompany.pwswatch`

## Step 5: Update Import Statements

Add these imports to files that need the shared framework: