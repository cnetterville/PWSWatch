# PWSWatch - Ecowitt Personal Weather Station Watch App

A native Apple Watch application for displaying real-time weather data from Ecowitt Personal Weather Stations (PWS).

## Features

- Real-time weather data display from Ecowitt PWS
- Temperature, humidity, pressure, wind, rain, UV index, and solar radiation monitoring
- Toggle between Fahrenheit and Celsius temperature units
- Refresh capability to get latest weather data
- Sample data mode for testing when device is not available

## Setup

1. **Prerequisites**: You need an Ecowitt Personal Weather Station with a compatible gateway (GW1000, GW2000, etc.)

2. **Configuration**: The app is currently hardcoded with the following credentials:
   - API Key: `F82C021251403B115F393CE6FD04C895`
   - Application Key: `b1b9a2c8-4b80-4808-9e54-50d0ebe6871d`
   - MAC Address: `3C:8A:1F:B1:78:B3`

3. **To use with your own device**:
   - Replace the credentials in `WeatherService.swift` with your own
   - Ensure your Ecowitt device is properly set up and connected to the internet
   - Make sure your Ecowitt device is registered with the Ecowitt Cloud service

## How It Works

The app communicates with the Ecowitt Cloud API to fetch real-time weather data from your connected weather station. If there's an issue connecting to the API or retrieving data, the app will display sample data for demonstration purposes.

## Supported Metrics

- Outdoor Temperature (°F/°C)
- Outdoor Humidity (%)
- Barometric Pressure (inHg)
- Wind Speed (mph)
- Daily Rainfall (in)
- UV Index
- Solar Radiation (W/m²)
- Indoor Temperature (°F/°C)
- Indoor Humidity (%)
- Dew Point (°F/°C)
- Feels Like Temperature (°F/°C)
- Heat Index (°F/°C)
- Wind Chill (°F/°C)
- Monthly Rainfall (in)
- Weekly Rainfall (in)
- Yearly Rainfall (in)

## Adding Widget/Complication Support

This project now includes files for widget/complication support with real data fetching capabilities. To add widget support to this app:

### Step 1: Create the Widget Extension Target in Xcode

1. In Xcode, select your project in the Project Navigator
2. Go to **File** → **New** → **Target**
3. In the template chooser, select **Widget Extension** under watchOS
4. Click **Next**
5. Set the **Product Name** to `PWSWatchWidgetExtension`
6. Make sure the **Embed in Application** is set to your watch app
7. Click **Finish**
8. When prompted, choose **Activate**

### Step 2: Add Files to the Widget Extension

1. Add the model files:
   - Drag and drop `PWSWatchWidgetExtension/Models/WeatherData.swift` into the widget extension target
   - When adding, make sure to check "Add to target" for `PWSWatchWidgetExtension`

2. Add the service files:
   - Drag and drop `PWSWatchWidgetExtension/Services/WeatherService.swift` into the widget extension target
   - When adding, make sure to check "Add to target" for `PWSWatchWidgetExtension`

3. Add the main widget files:
   - Drag and drop `PWSWatchWidgetExtension/PWSWatchWidgetBundle.swift` into the widget extension target
   - Drag and drop `PWSWatchWidgetExtension/PWSWatchWidget.swift` into the widget extension target
   - When adding, make sure to check "Add to target" for `PWSWatchWidgetExtension`

4. Add the Info.plist with network permissions:
   - Drag and drop `PWSWatchWidgetExtension/Resources/Info.plist` into the widget extension target
   - When adding, make sure to check "Add to target" for `PWSWatchWidgetExtension`

### Step 3: Configure Network Permissions

The `Info.plist` file in the widget extension already includes the necessary network permissions: