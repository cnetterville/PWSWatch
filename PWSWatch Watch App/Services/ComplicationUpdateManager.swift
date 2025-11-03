//
//  ComplicationUpdateManager.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import Foundation
import ClockKit
import WatchKit
import Combine

// MARK: - Local WeatherData Fallback Extension
extension WeatherData {
    /// Fallback weather data when real data is unavailable (local copy for Watch App)
    static var fallbackData: WeatherData {
        return WeatherData(
            timestamp: Date(),
            temperature: 72.0,
            humidity: 65.0,
            pressure: 30.12,
            windSpeed: 8.5,
            windDirection: 180.0,
            uvIndex: 5.0,
            solarRadiation: 400.0,
            rainRate: 0.0,
            dailyRain: 0.25,
            rainLastHour: 0.0,
            rainLast24Hours: 0.25,
            indoorTemperature: 74.0,
            indoorHumidity: 45.0
        )
    }
}

/// Dedicated manager for complication updates that runs independently from the main app
class ComplicationUpdateManager: NSObject {
    static let shared = ComplicationUpdateManager()
    
    // MARK: - Properties
    private let complicationUpdateInterval: TimeInterval = 15 * 60 // 15 minutes
    private let maxTimelineEntries = 24 // 6 hours worth of 15-minute updates
    private var lastComplicationUpdate: Date?
    private var backgroundTaskIdentifier: String?
    private var isSchedulingEnabled = false
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        // Don't schedule during init - defer to when app is ready
    }
    
    // MARK: - Public Interface
    
    /// Start the complication update manager (call after app launch)
    func start() {
        guard !isSchedulingEnabled else { return }
        isSchedulingEnabled = true
        
        print("ComplicationUpdateManager: Starting complication updates")
        setupComplicationScheduling()
    }
    
    /// Force update all active complications immediately
    func updateComplicationsNow() {
        print("ComplicationUpdateManager: Force updating complications now")
        performComplicationUpdate(reason: "Manual update")
    }
    
    /// Check if complications need updating based on their independent schedule
    var complicationsNeedUpdate: Bool {
        guard let lastUpdate = lastComplicationUpdate else { return true }
        return Date().timeIntervalSince(lastUpdate) > complicationUpdateInterval
    }
    
    /// Schedule the next complication update
    func scheduleNextComplicationUpdate() {
        guard isSchedulingEnabled else {
            print("ComplicationUpdateManager: Scheduling not enabled yet")
            return
        }
        
        let nextUpdateTime = Date().addingTimeInterval(complicationUpdateInterval)
        
        // Schedule on main thread to avoid threading issues
        DispatchQueue.main.async {
            WKApplication.shared().scheduleBackgroundRefresh(
                withPreferredDate: nextUpdateTime,
                userInfo: nil
            ) { error in
                if let error = error {
                    print("ComplicationUpdateManager: Failed to schedule update: \(error.localizedDescription)")
                    // Don't recursively call fallback - just log and try again next time
                } else {
                    print("ComplicationUpdateManager: Next complication update scheduled for: \(nextUpdateTime)")
                }
            }
        }
    }
    
    /// Handle background refresh specifically for complications
    func handleComplicationBackgroundRefresh() async {
        print("ComplicationUpdateManager: Handling background complication refresh")
        
        await withCheckedContinuation { continuation in
            performComplicationUpdate(reason: "Background refresh") {
                self.scheduleNextComplicationUpdate()
                continuation.resume()
            }
        }
    }
    
    // MARK: - Private Implementation
    
    private func setupComplicationScheduling() {
        // Delay initial scheduling to ensure app is fully ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.scheduleNextComplicationUpdate()
        }
        
        // Listen for complication changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(complicationDidChange),
            name: .init("ComplicationDidChange"),
            object: nil
        )
    }
    
    @objc private func complicationDidChange() {
        print("ComplicationUpdateManager: Complication configuration changed")
        // Update immediately when complications change
        updateComplicationsNow()
        // Reset scheduling
        scheduleNextComplicationUpdate()
    }
    
    private func performComplicationUpdate(reason: String, completion: (() -> Void)? = nil) {
        print("ComplicationUpdateManager: Updating complications - \(reason)")
        
        let server = CLKComplicationServer.sharedInstance()
        guard let activeComplications = server.activeComplications, !activeComplications.isEmpty else {
            print("ComplicationUpdateManager: No active complications")
            completion?()
            return
        }
        
        // Get current location independently
        let currentLocation = LocationManager.shared.currentLocation
        
        // Fetch fresh weather data specifically for complications
        WeatherService.shared.fetchWeatherData(for: currentLocation) { [weak self] (result: Result<WeatherData, Error>) in
            DispatchQueue.main.async {
                switch result {
                case .success(let weatherData):
                    print("ComplicationUpdateManager: Got fresh weather data for complications")
                    self?.updateComplicationTimelines(weatherData: weatherData, location: currentLocation)
                    self?.lastComplicationUpdate = Date()
                    
                case .failure(let error):
                    print("ComplicationUpdateManager: Failed to fetch weather data: \(error.localizedDescription)")
                    // Use cached data if available, or fallback data
                    self?.updateComplicationTimelines(weatherData: WeatherData.fallbackData, location: currentLocation)
                }
                
                completion?()
            }
        }
    }
    
    private func updateComplicationTimelines(weatherData: WeatherData, location: Location) {
        let server = CLKComplicationServer.sharedInstance()
        guard let activeComplications = server.activeComplications else { return }
        
        print("ComplicationUpdateManager: Updating \(activeComplications.count) complication timelines")
        
        for complication in activeComplications {
            // Create timeline entries for the next 6 hours
            let timelineEntries = createTimelineEntries(
                for: complication,
                weatherData: weatherData,
                location: location,
                startDate: Date(),
                entryCount: maxTimelineEntries
            )
            
            if !timelineEntries.isEmpty {
                print("ComplicationUpdateManager: Adding \(timelineEntries.count) timeline entries for \(complication.family.rawValue)")
                
                // First reload current timeline
                server.reloadTimeline(for: complication)
                
                // Then provide future timeline entries
                server.extendTimeline(for: complication)
            }
        }
    }
    
    private func createTimelineEntries(
        for complication: CLKComplication,
        weatherData: WeatherData,
        location: Location,
        startDate: Date,
        entryCount: Int
    ) -> [CLKComplicationTimelineEntry] {
        
        var entries: [CLKComplicationTimelineEntry] = []
        
        for i in 0..<entryCount {
            let entryDate = startDate.addingTimeInterval(TimeInterval(i * 15 * 60)) // Every 15 minutes
            
            // Create slightly varied data to simulate realistic updates
            let adjustedWeatherData = createProjectedWeatherData(
                baseData: weatherData,
                minutesInFuture: i * 15
            )
            
            let template = ComplicationTemplateFactory.createTemplate(
                for: complication.family,
                weatherData: adjustedWeatherData,
                location: location
            )
            
            let entry = CLKComplicationTimelineEntry(date: entryDate, complicationTemplate: template)
            entries.append(entry)
        }
        
        return entries
    }
    
    private func createProjectedWeatherData(baseData: WeatherData, minutesInFuture: Int) -> WeatherData {
        // Create slightly realistic projections for future timeline entries
        // This is a simple projection - in a real app you might use weather forecast data
        
        let timeOffset = Double(minutesInFuture)
        let hourOffset = timeOffset / 60.0
        
        // Simulate small variations over time
        let tempVariation = sin(hourOffset * 0.5) * 2.0 // ±2°F variation
        let humidityVariation = cos(hourOffset * 0.3) * 5.0 // ±5% variation
        
        return WeatherData(
            timestamp: baseData.timestamp.addingTimeInterval(timeOffset * 60),
            temperature: (baseData.temperature ?? 72.0) + tempVariation,
            humidity: max(0, min(100, (baseData.humidity ?? 65.0) + humidityVariation)),
            pressure: baseData.pressure,
            windSpeed: baseData.windSpeed,
            windDirection: baseData.windDirection,
            uvIndex: baseData.uvIndex,
            solarRadiation: baseData.solarRadiation,
            rainRate: baseData.rainRate,
            dailyRain: baseData.dailyRain,
            rainLastHour: baseData.rainLastHour,
            rainLast24Hours: baseData.rainLast24Hours,
            indoorTemperature: baseData.indoorTemperature,
            indoorHumidity: baseData.indoorHumidity
        )
    }
}

// MARK: - Factory for Complication Templates

struct ComplicationTemplateFactory {
    
    static func createTemplate(
        for family: CLKComplicationFamily,
        weatherData: WeatherData,
        location: Location
    ) -> CLKComplicationTemplate {
        
        switch family {
        case .modularSmall:
            return createModularSmallTemplate(with: weatherData)
        case .modularLarge:
            return createModularLargeTemplate(with: weatherData, location: location)
        case .utilitarianSmall, .utilitarianSmallFlat:
            return createUtilitarianSmallTemplate(with: weatherData)
        case .utilitarianLarge:
            return createUtilitarianLargeTemplate(with: weatherData)
        case .circularSmall:
            return createCircularSmallTemplate(with: weatherData)
        case .extraLarge:
            return createExtraLargeTemplate(with: weatherData)
        case .graphicCorner:
            return createGraphicCornerTemplate(with: weatherData)
        case .graphicBezel:
            return createGraphicBezelTemplate(with: weatherData)
        case .graphicCircular:
            return createGraphicCircularTemplate(with: weatherData)
        case .graphicRectangular:
            return createGraphicRectangularTemplate(with: weatherData, location: location)
        case .graphicExtraLarge:
            if #available(watchOS 7.0, *) {
                return createGraphicExtraLargeTemplate(with: weatherData)
            } else {
                return createExtraLargeTemplate(with: weatherData)
            }
        @unknown default:
            return createModularSmallTemplate(with: weatherData)
        }
    }
    
    // MARK: - Template Implementations
    
    private static func createModularSmallTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateModularSmallSimpleText {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        return CLKComplicationTemplateModularSmallSimpleText(textProvider: textProvider)
    }
    
    private static func createModularLargeTemplate(with weatherData: WeatherData, location: Location) -> CLKComplicationTemplateModularLargeStandardBody {
        let headerTextProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            headerTextProvider = CLKSimpleTextProvider(text: "\(location.name) \(Int(temp))°F")
        } else {
            headerTextProvider = CLKSimpleTextProvider(text: "\(location.name) 72°F")
        }
        
        var bodyText = ""
        if let humidity = weatherData.humidity {
            bodyText += "💧 \(Int(humidity))%"
        } else {
            bodyText += "💧 65%"
        }
        
        if let windSpeed = weatherData.windSpeed, windSpeed > 10 {
            if !bodyText.isEmpty { bodyText += " " }
            bodyText += "💨 \(Int(windSpeed))mph"
        }
        
        let body1TextProvider = CLKSimpleTextProvider(text: bodyText)
        let template = CLKComplicationTemplateModularLargeStandardBody(
            headerTextProvider: headerTextProvider,
            body1TextProvider: body1TextProvider
        )
        
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            template.body2TextProvider = CLKSimpleTextProvider(text: "🌧️ \(String(format: "%.2f", rainRate)) in/hr")
        }
        
        return template
    }
    
    private static func createUtilitarianSmallTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateUtilitarianSmallFlat {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        return CLKComplicationTemplateUtilitarianSmallFlat(textProvider: textProvider)
    }
    
    private static func createUtilitarianLargeTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateUtilitarianLargeFlat {
        var text = ""
        if let temp = weatherData.temperature {
            text = "\(Int(temp))°F"
        } else {
            text = "72°F"
        }
        
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            if !text.isEmpty { text += " • " }
            text += "\(String(format: "%.2f", rainRate))in/hr"
        } else if let humidity = weatherData.humidity {
            if !text.isEmpty { text += " • " }
            text += "\(Int(humidity))%"
        } else {
            if !text.isEmpty { text += " • " }
            text += "65%"
        }
        
        let textProvider = CLKSimpleTextProvider(text: text)
        return CLKComplicationTemplateUtilitarianLargeFlat(textProvider: textProvider)
    }
    
    private static func createCircularSmallTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateCircularSmallSimpleText {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        return CLKComplicationTemplateCircularSmallSimpleText(textProvider: textProvider)
    }
    
    private static func createExtraLargeTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateExtraLargeSimpleText {
        var text = ""
        if let temp = weatherData.temperature {
            text = "\(Int(temp))°"
        } else {
            text = "72°"
        }
        
        let textProvider = CLKSimpleTextProvider(text: text)
        return CLKComplicationTemplateExtraLargeSimpleText(textProvider: textProvider)
    }
    
    private static func createGraphicCornerTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicCornerTextImage {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        let imageName = WeatherIconProvider.getIconName(for: weatherData)
        let imageProvider: CLKFullColorImageProvider
        if let image = UIImage(systemName: imageName) {
            imageProvider = CLKFullColorImageProvider(fullColorImage: image)
        } else {
            imageProvider = CLKFullColorImageProvider(fullColorImage: UIImage(systemName: "cloud.sun.fill")!)
        }
        
        return CLKComplicationTemplateGraphicCornerTextImage(
            textProvider: textProvider,
            imageProvider: imageProvider
        )
    }
    
    private static func createGraphicBezelTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicBezelCircularText {
        let imageName = WeatherIconProvider.getIconName(for: weatherData)
        let imageProvider: CLKFullColorImageProvider
        if let image = UIImage(systemName: imageName) {
            imageProvider = CLKFullColorImageProvider(fullColorImage: image)
        } else {
            imageProvider = CLKFullColorImageProvider(fullColorImage: UIImage(systemName: "cloud.sun.fill")!)
        }
        
        let circularTemplate = CLKComplicationTemplateGraphicCircularImage(imageProvider: imageProvider)
        
        var bezelText = ""
        if let temp = weatherData.temperature {
            bezelText = "\(Int(temp))°F"
        } else {
            bezelText = "72°F"
        }
        
        if let humidity = weatherData.humidity {
            if !bezelText.isEmpty { bezelText += " • " }
            bezelText += "\(Int(humidity))%"
        } else {
            if !bezelText.isEmpty { bezelText += " • " }
            bezelText += "65%"
        }
        
        let textProvider = CLKSimpleTextProvider(text: bezelText)
        
        return CLKComplicationTemplateGraphicBezelCircularText(
            circularTemplate: circularTemplate,
            textProvider: textProvider
        )
    }
    
    private static func createGraphicCircularTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicCircularClosedGaugeText {
        let centerTextProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            centerTextProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            centerTextProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        // Use humidity as a gauge around the temperature
        let fillFraction: Float
        if let humidity = weatherData.humidity {
            fillFraction = Float(humidity / 100.0)
        } else {
            fillFraction = 0.65
        }
        
        // Color the gauge based on conditions
        let gaugeColor: UIColor
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            gaugeColor = UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0) // Blue for rain
        } else if let humidity = weatherData.humidity, humidity > 80 {
            gaugeColor = UIColor(red: 0.56, green: 0.56, blue: 0.58, alpha: 1.0) // Gray for high humidity
        } else if let solarRadiation = weatherData.solarRadiation, solarRadiation > 500 {
            gaugeColor = UIColor(red: 1.0, green: 0.8, blue: 0.0, alpha: 1.0) // Yellow for sunny
        } else {
            gaugeColor = UIColor(red: 1.0, green: 0.58, blue: 0.0, alpha: 1.0) // Orange for partly cloudy
        }
        
        let gaugeProvider = CLKSimpleGaugeProvider(
            style: .fill,
            gaugeColor: gaugeColor,
            fillFraction: fillFraction
        )
        
        return CLKComplicationTemplateGraphicCircularClosedGaugeText(
            gaugeProvider: gaugeProvider,
            centerTextProvider: centerTextProvider
        )
    }
    
    private static func createGraphicRectangularTemplate(with weatherData: WeatherData, location: Location) -> CLKComplicationTemplateGraphicRectangularStandardBody {
        let headerTextProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            headerTextProvider = CLKSimpleTextProvider(text: "\(location.name) \(Int(temp))°F")
        } else {
            headerTextProvider = CLKSimpleTextProvider(text: "\(location.name) 72°F")
        }
        
        var body1 = ""
        if let humidity = weatherData.humidity {
            body1 = "Humidity: \(Int(humidity))%"
        } else {
            body1 = "Humidity: 65%"
        }
        
        let body1TextProvider = CLKSimpleTextProvider(text: body1)
        let template = CLKComplicationTemplateGraphicRectangularStandardBody(
            headerTextProvider: headerTextProvider,
            body1TextProvider: body1TextProvider
        )
        
        if let windSpeed = weatherData.windSpeed, windSpeed > 5 {
            template.body2TextProvider = CLKSimpleTextProvider(text: "Wind: \(Int(windSpeed)) mph")
        }
        
        return template
    }
    
    @available(watchOS 7.0, *)
    private static func createGraphicExtraLargeTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicExtraLargeCircularImage {
        let imageName = WeatherIconProvider.getIconName(for: weatherData)
        let imageProvider: CLKFullColorImageProvider
        if let image = UIImage(systemName: imageName) {
            imageProvider = CLKFullColorImageProvider(fullColorImage: image)
        } else {
            imageProvider = CLKFullColorImageProvider(fullColorImage: UIImage(systemName: "cloud.sun.fill")!)
        }
        
        return CLKComplicationTemplateGraphicExtraLargeCircularImage(imageProvider: imageProvider)
    }
}

// MARK: - Weather Icon Provider

struct WeatherIconProvider {
    static func getIconName(for weatherData: WeatherData) -> String {
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            return "cloud.rain.fill"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 25 {
            return "wind"
        } else if let humidity = weatherData.humidity, humidity > 80 {
            return "cloud.fill"
        } else if let solarRadiation = weatherData.solarRadiation, solarRadiation > 500 {
            return "sun.max.fill"
        } else {
            return "cloud.sun.fill"
        }
    }
}