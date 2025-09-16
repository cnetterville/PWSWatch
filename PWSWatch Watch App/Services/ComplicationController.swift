//
//  ComplicationController.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import ClockKit
import SwiftUI

@available(watchOS 6.0, *)
class ComplicationController: NSObject, CLKComplicationDataSource {
    
    // MARK: - Complication Configuration
    
    func getComplicationDescriptors(handler: @escaping ([CLKComplicationDescriptor]) -> Void) {
        let descriptors = [
            CLKComplicationDescriptor(
                identifier: "weather-complication",
                displayName: "Weather",
                supportedFamilies: [
                    .modularSmall,
                    .modularLarge,
                    .utilitarianSmall,
                    .utilitarianSmallFlat,
                    .utilitarianLarge,
                    .circularSmall,
                    .extraLarge,
                    .graphicCorner,
                    .graphicBezel,
                    .graphicCircular,
                    .graphicRectangular,
                    .graphicExtraLarge
                ]
            )
        ]
        
        handler(descriptors)
    }
    
    func handleSharedComplicationDescriptors(_ complicationDescriptors: [CLKComplicationDescriptor]) {
        // Handle shared complication descriptors if needed
    }

    // MARK: - Timeline Configuration
    
    func getTimelineEndDate(for complication: CLKComplication, withHandler handler: @escaping (Date?) -> Void) {
        handler(Date().addingTimeInterval(24 * 60 * 60))
    }
    
    func getPrivacyBehavior(for complication: CLKComplication, withHandler handler: @escaping (CLKComplicationPrivacyBehavior) -> Void) {
        handler(.showOnLockScreen)
    }

    // MARK: - Timeline Population
    
    func getCurrentTimelineEntry(for complication: CLKComplication, withHandler handler: @escaping (CLKComplicationTimelineEntry?) -> Void) {
        let currentLocation = LocationManager.shared.currentLocation
        
        WeatherService.shared.fetchWeatherData(for: currentLocation) { (result: Result<WeatherData, Error>) in
            let weatherData: WeatherData
            
            switch result {
            case .success(let data):
                weatherData = data
            case .failure(_):
                weatherData = self.createFallbackWeatherData()
            }
            
            let template = self.createComplicationTemplate(for: complication.family, with: weatherData, location: currentLocation)
            let entry = CLKComplicationTimelineEntry(date: Date(), complicationTemplate: template)
            handler(entry)
        }
    }
    
    func getTimelineEntries(for complication: CLKComplication, after date: Date, limit: Int, withHandler handler: @escaping ([CLKComplicationTimelineEntry]?) -> Void) {
        let currentLocation = LocationManager.shared.currentLocation
        
        WeatherService.shared.fetchWeatherData(for: currentLocation) { (result: Result<WeatherData, Error>) in
            let weatherData: WeatherData
            
            switch result {
            case .success(let data):
                weatherData = data
            case .failure(_):
                weatherData = self.createFallbackWeatherData()
            }
            
            // Create timeline entries for the next several hours
            var entries: [CLKComplicationTimelineEntry] = []
            
            // Create entries at 15-minute intervals for the next 4 hours
            for i in 1..<16 { // 15 entries = 4 hours of 15-minute intervals
                let futureDate = date.addingTimeInterval(TimeInterval(i * 15 * 60)) // Every 15 minutes
                let template = self.createComplicationTemplate(for: complication.family, with: weatherData, location: currentLocation)
                let entry = CLKComplicationTimelineEntry(date: futureDate, complicationTemplate: template)
                entries.append(entry)
                
                if entries.count >= limit {
                    break
                }
            }
            
            print("ComplicationController: Providing \(entries.count) timeline entries for automatic updates")
            handler(entries)
        }
    }

    // MARK: - Sample Templates
    
    func getLocalizableSampleTemplate(for complication: CLKComplication, withHandler handler: @escaping (CLKComplicationTemplate?) -> Void) {
        let sampleLocation = Location(
            name: "Weather",
            apiKey: "sample",
            applicationKey: "sample", 
            macAddress: "sample"
        )
        let template = createComplicationTemplate(for: complication.family, with: createFallbackWeatherData(), location: sampleLocation)
        handler(template)
    }
    
    // MARK: - Template Creation
    
    private func createComplicationTemplate(for family: CLKComplicationFamily, with weatherData: WeatherData, location: Location) -> CLKComplicationTemplate {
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
    
    private func createFallbackWeatherData() -> WeatherData {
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

// MARK: - Template Implementations

extension ComplicationController {
    
    private func createModularSmallTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateModularSmallSimpleText {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        return CLKComplicationTemplateModularSmallSimpleText(textProvider: textProvider)
    }
    
    private func createModularLargeTemplate(with weatherData: WeatherData, location: Location) -> CLKComplicationTemplateModularLargeStandardBody {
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
        
        // Add wind emoji if wind speed is significant
        if let windSpeed = weatherData.windSpeed, windSpeed > 10 {
            if !bodyText.isEmpty { bodyText += " " }
            bodyText += "💨 \(Int(windSpeed))mph"
        }
        
        if let dailyRain = weatherData.dailyRain, dailyRain > 0 {
            if !bodyText.isEmpty { bodyText += " " }
            bodyText += "🌧️ \(String(format: "%.2f", dailyRain))\" today"
        }
        
        let body1TextProvider = CLKSimpleTextProvider(text: bodyText)
        let template = CLKComplicationTemplateModularLargeStandardBody(
            headerTextProvider: headerTextProvider,
            body1TextProvider: body1TextProvider
        )
        
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            template.body2TextProvider = CLKSimpleTextProvider(text: "🌧️ \(String(format: "%.2f", rainRate)) in/hr now")
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 20 {
            // Show high wind warning on second line
            template.body2TextProvider = CLKSimpleTextProvider(text: "💨 High wind: \(Int(windSpeed)) mph")
        }
        
        return template
    }
    
    private func createUtilitarianSmallTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateUtilitarianSmallFlat {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        return CLKComplicationTemplateUtilitarianSmallFlat(textProvider: textProvider)
    }
    
    private func createUtilitarianLargeTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateUtilitarianLargeFlat {
        var text = ""
        if let temp = weatherData.temperature {
            text = "\(Int(temp))°F"
        } else {
            text = "72°F"
        }
        
        // Prioritize active conditions
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            if !text.isEmpty { text += " • " }
            text += "🌧️ \(String(format: "%.2f", rainRate))in/hr"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 15 {
            if !text.isEmpty { text += " • " }
            text += "💨 \(Int(windSpeed))mph"
        } else if let humidity = weatherData.humidity {
            if !text.isEmpty { text += " • " }
            text += "\(Int(humidity))% RH"
        } else {
            if !text.isEmpty { text += " • " }
            text += "65% RH"
        }
        
        let textProvider = CLKSimpleTextProvider(text: text)
        return CLKComplicationTemplateUtilitarianLargeFlat(textProvider: textProvider)
    }
    
    private func createCircularSmallTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateCircularSmallSimpleText {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72")
        }
        
        return CLKComplicationTemplateCircularSmallSimpleText(textProvider: textProvider)
    }
    
    private func createExtraLargeTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateExtraLargeSimpleText {
        var text = ""
        
        // Show temperature first
        if let temp = weatherData.temperature {
            text = "\(Int(temp))°"
        } else {
            text = "72°"
        }
        
        // Add condition emoji for the most important current condition
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            text += " 🌧️"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 15 {
            text += " 💨"
        } else if let humidity = weatherData.humidity, humidity > 75 {
            text += " 💧"
        }
        
        let textProvider = CLKSimpleTextProvider(text: text)
        return CLKComplicationTemplateExtraLargeSimpleText(textProvider: textProvider)
    }
    
    private func createGraphicCornerTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicCornerTextImage {
        let textProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            textProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            textProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        let imageName = getWeatherIconName(for: weatherData)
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
    
    private func createGraphicBezelTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicBezelCircularText {
        let imageName = getWeatherIconName(for: weatherData)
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
        
        // Prioritize active conditions for the bezel text
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            if !bezelText.isEmpty { bezelText += " • " }
            bezelText += "🌧️ \(String(format: "%.2f", rainRate))in/hr"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 15 {
            if !bezelText.isEmpty { bezelText += " • " }
            bezelText += "💨 \(Int(windSpeed))mph"
        } else if let humidity = weatherData.humidity {
            if !bezelText.isEmpty { bezelText += " • " }
            bezelText += "💧 \(Int(humidity))%"
        } else {
            if !bezelText.isEmpty { bezelText += " • " }
            bezelText += "💧 65%"
        }
        
        let textProvider = CLKSimpleTextProvider(text: bezelText)
        
        return CLKComplicationTemplateGraphicBezelCircularText(
            circularTemplate: circularTemplate,
            textProvider: textProvider
        )
    }
    
    private func createGraphicCircularTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicCircularStackText {
        let line1TextProvider: CLKTextProvider
        let line2TextProvider: CLKTextProvider
        
        if let temp = weatherData.temperature {
            line1TextProvider = CLKSimpleTextProvider(text: "\(Int(temp))°")
        } else {
            line1TextProvider = CLKSimpleTextProvider(text: "72°")
        }
        
        // Prioritize active conditions on line 2
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            line2TextProvider = CLKSimpleTextProvider(text: "🌧️")
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 15 {
            line2TextProvider = CLKSimpleTextProvider(text: "💨 \(Int(windSpeed))")
        } else if let humidity = weatherData.humidity {
            line2TextProvider = CLKSimpleTextProvider(text: "💧 \(Int(humidity))%")
        } else {
            line2TextProvider = CLKSimpleTextProvider(text: "💧 65%")
        }
        
        return CLKComplicationTemplateGraphicCircularStackText(
            line1TextProvider: line1TextProvider,
            line2TextProvider: line2TextProvider
        )
    }
    
    private func createGraphicRectangularTemplate(with weatherData: WeatherData, location: Location) -> CLKComplicationTemplateGraphicRectangularStandardBody {
        let headerTextProvider: CLKTextProvider
        if let temp = weatherData.temperature {
            headerTextProvider = CLKSimpleTextProvider(text: "\(location.name) \(Int(temp))°F")
        } else {
            headerTextProvider = CLKSimpleTextProvider(text: "\(location.name) 72°F")
        }
        
        var body1 = ""
        var body2 = ""
        
        // Prioritize most important current conditions
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            body1 = "🌧️ Rain: \(String(format: "%.2f", rainRate)) in/hr"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 15 {
            body1 = "💨 Wind: \(Int(windSpeed)) mph"
        } else if let humidity = weatherData.humidity {
            body1 = "Humidity: \(Int(humidity))%"
        } else {
            body1 = "Humidity: 65%"
        }
        
        // Secondary information
        if let dailyRain = weatherData.dailyRain, dailyRain > 0 {
            body2 = "🌧️ Daily: \(String(format: "%.2f", dailyRain))\" total"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 5, body1.contains("Humidity") {
            // Only show wind on line 2 if it wasn't already shown on line 1
            body2 = "💨 Wind: \(Int(windSpeed)) mph"
        } else if let humidity = weatherData.humidity, body1.contains("Wind") {
            // Show humidity on line 2 if wind was shown on line 1
            body2 = "💧 Humidity: \(Int(humidity))%"
        } else {
            body2 = "🌧️ Rain: 0.00\" today"
        }
        
        let body1TextProvider = CLKSimpleTextProvider(text: body1)
        let template = CLKComplicationTemplateGraphicRectangularStandardBody(
            headerTextProvider: headerTextProvider,
            body1TextProvider: body1TextProvider
        )
        
        if !body2.isEmpty {
            template.body2TextProvider = CLKSimpleTextProvider(text: body2)
        }
        
        return template
    }
    
    @available(watchOS 7.0, *)
    private func createGraphicExtraLargeTemplate(with weatherData: WeatherData) -> CLKComplicationTemplateGraphicExtraLargeCircularImage {
        let imageName = getWeatherIconName(for: weatherData)
        let imageProvider: CLKFullColorImageProvider
        if let image = UIImage(systemName: imageName) {
            imageProvider = CLKFullColorImageProvider(fullColorImage: image)
        } else {
            imageProvider = CLKFullColorImageProvider(fullColorImage: UIImage(systemName: "cloud.sun.fill")!)
        }
        
        return CLKComplicationTemplateGraphicExtraLargeCircularImage(imageProvider: imageProvider)
    }
    
    private func getWeatherIconName(for weatherData: WeatherData) -> String {
        // Prioritize active weather conditions
        if let rainRate = weatherData.rainRate, rainRate > 0 {
            return "cloud.rain.fill"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 25 {
            // Very high wind (25+ mph) - show wind icon
            return "wind"
        } else if let windSpeed = weatherData.windSpeed, windSpeed > 15 {
            // High wind (15-25 mph) - show cloudy with wind
            return "cloud.heavyrain.fill"
        } else if let humidity = weatherData.humidity, humidity > 80 {
            return "cloud.fill"
        } else if let solarRadiation = weatherData.solarRadiation, solarRadiation > 500 {
            return "sun.max.fill"
        } else if let uvIndex = weatherData.uvIndex, uvIndex > 7 {
            return "sun.max.fill"
        } else {
            return "cloud.sun.fill"
        }
    }
}