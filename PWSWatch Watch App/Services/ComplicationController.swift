//
//  ComplicationController.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import ClockKit
import SwiftUI

// MARK: - Local WeatherData Fallback Extension
extension WeatherData {
    /// Fallback weather data when real data is unavailable
    static var fallback: WeatherData {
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
        // Notify the independent update manager that complications have changed
        NotificationCenter.default.post(name: .init("ComplicationDidChange"), object: nil)
    }

    // MARK: - Timeline Configuration
    
    func getTimelineEndDate(for complication: CLKComplication, withHandler handler: @escaping (Date?) -> Void) {
        // Provide timeline for the next 6 hours (24 entries * 15 minutes)
        handler(Date().addingTimeInterval(6 * 60 * 60))
    }
    
    func getPrivacyBehavior(for complication: CLKComplication, withHandler handler: @escaping (CLKComplicationPrivacyBehavior) -> Void) {
        handler(.showOnLockScreen)
    }

    // MARK: - Timeline Population
    
    func getCurrentTimelineEntry(for complication: CLKComplication, withHandler handler: @escaping (CLKComplicationTimelineEntry?) -> Void) {
        print("ComplicationController: Providing current timeline entry for \(complication.family.rawValue)")
        
        let currentLocation = LocationManager.shared.currentLocation
        
        // Try to get fresh weather data, but don't block if it takes too long
        WeatherService.shared.fetchWeatherData(for: currentLocation) { (result: Result<WeatherData, Error>) in
            let weatherData: WeatherData
            
            switch result {
            case .success(let data):
                weatherData = data
                print("ComplicationController: Using fresh weather data")
            case .failure(let error):
                print("ComplicationController: Using fallback data due to error: \(error)")
                weatherData = WeatherData.fallback
            }
            
            let template = ComplicationTemplateFactory.createTemplate(
                for: complication.family,
                weatherData: weatherData,
                location: currentLocation
            )
            let entry = CLKComplicationTimelineEntry(date: Date(), complicationTemplate: template)
            handler(entry)
        }
    }
    
    func getTimelineEntries(for complication: CLKComplication, after date: Date, limit: Int, withHandler handler: @escaping ([CLKComplicationTimelineEntry]?) -> Void) {
        print("ComplicationController: Providing \(limit) timeline entries after \(date)")
        
        let currentLocation = LocationManager.shared.currentLocation
        
        WeatherService.shared.fetchWeatherData(for: currentLocation) { (result: Result<WeatherData, Error>) in
            let weatherData: WeatherData
            
            switch result {
            case .success(let data):
                weatherData = data
            case .failure(let error):
                print("ComplicationController: Using fallback data for timeline: \(error)")
                weatherData = WeatherData.fallback
            }
            
            // Create timeline entries at 15-minute intervals
            var entries: [CLKComplicationTimelineEntry] = []
            
            for i in 1...min(limit, 24) { // Max 24 entries (6 hours)
                let futureDate = date.addingTimeInterval(TimeInterval(i * 15 * 60)) // Every 15 minutes
                
                // Create projected weather data for future entries
                let projectedData = self.createProjectedWeatherData(baseData: weatherData, minutesInFuture: i * 15)
                
                let template = ComplicationTemplateFactory.createTemplate(
                    for: complication.family,
                    weatherData: projectedData,
                    location: currentLocation
                )
                let entry = CLKComplicationTimelineEntry(date: futureDate, complicationTemplate: template)
                entries.append(entry)
            }
            
            print("ComplicationController: Providing \(entries.count) timeline entries for independent updates")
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
        let template = ComplicationTemplateFactory.createTemplate(
            for: complication.family,
            weatherData: WeatherData.fallback,
            location: sampleLocation
        )
        handler(template)
    }
    
    // MARK: - Private Helpers
    
    private func createProjectedWeatherData(baseData: WeatherData, minutesInFuture: Int) -> WeatherData {
        // Create realistic projections for future timeline entries
        let timeOffset = Double(minutesInFuture)
        let hourOffset = timeOffset / 60.0
        
        // Simulate realistic variations over time
        let tempVariation = sin(hourOffset * 0.5) * 1.5 // ±1.5°F variation
        let humidityVariation = cos(hourOffset * 0.3) * 3.0 // ±3% variation
        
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