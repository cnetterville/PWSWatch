# iOS Companion App Setup

The iOS companion app allows you to easily configure weather station locations for your Apple Watch. This app provides a user-friendly interface to manage API keys, application keys, location names, and MAC addresses for multiple weather stations.

## Features

- **Location Management**: Add, edit, and remove weather station locations
- **API Configuration**: Input and manage Ecowitt API keys and application keys
- **MAC Address Management**: Configure MAC addresses for multiple weather stations  
- **Live Weather Preview**: Test your configurations and see real-time weather data
- **Sync to Watch**: All configurations automatically sync to your Apple Watch

## Setup Instructions

### 1. Adding the iOS App to Your Xcode Project

1. In Xcode, right-click on your project in the navigator
2. Select "Add Target..."
3. Choose "iOS" → "App" 
4. Name it "PWSWatch iOS App"
5. Set the same Team and Bundle ID prefix as your Watch app
6. Make sure to set the Bundle Identifier to something like `com.yourcompany.pwswatch.ios`

### 2. Add Shared Framework

1. Create a new framework target called "PWSWatchShared"
2. Add the shared models and services to this framework
3. Link both iOS and Watch app targets to this shared framework

### 3. Configure App Groups (Important for Data Syncing)

1. In your Developer Account, enable App Groups capability
2. Create an App Group ID like `group.com.yourcompany.pwswatch`
3. Add this App Group to both iOS and Watch app targets in Xcode
4. Update the UserDefaults initialization in ConfigurationManager to use the shared container

### 4. App Structure

The iOS companion app includes:

- **Location Configuration View**: Manage your weather station locations
- **Add/Edit Location Forms**: Input API keys, application keys, and MAC addresses
- **Weather Preview**: Test configurations and view live weather data
- **Automatic Sync**: Changes sync to Apple Watch automatically

## Configuration Steps

### 1. Get Your Ecowitt API Credentials

1. Open the Ecowitt app on your phone
2. Go to Account → API Management
3. Create a new API key if you don't have one
4. Note down your:
   - API Key (UUID format)
   - Application Key (hexadecimal string)

### 2. Find Your Weather Station MAC Address

1. In the Ecowitt app, go to Device List
2. Select your weather station
3. The MAC address is displayed in the device information
4. Format: XX:XX:XX:XX:XX:XX (e.g., A0:A3:B3:7B:28:8B)

### 3. Configure Locations in iOS App

1. Open the PWSWatch iOS app
2. Go to the "Locations" tab
3. Tap "Add Location"
4. Enter:
   - Location Name (e.g., "Houston", "Valle Dorado")
   - API Key
   - Application Key  
   - MAC Address
5. Tap "Save"

### 4. Test Configuration

1. Go to the "Preview" tab
2. Select your location from the picker
3. Tap "Load Weather Data"
4. Verify the weather data displays correctly

## App Group Configuration

To enable data syncing between iOS and Watch apps, configure App Groups:

1. **In Apple Developer Portal:**
   - Go to Certificates, IDs & Profiles
   - Create an App Group with ID: `group.com.yourcompany.pwswatch`

2. **In Xcode:**
   - Select your iOS app target
   - Go to Signing & Capabilities
   - Add "App Groups" capability
   - Enable your App Group
   - Repeat for Watch App target

3. **Update ConfigurationManager:**