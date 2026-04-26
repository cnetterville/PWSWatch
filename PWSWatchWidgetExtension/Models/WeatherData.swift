//
//  WeatherData.swift
//  PWSWatchWidgetExtension
//
//  Created by Assistant on 2025.
//

import Foundation

// Ecowitt API v3 response wrapper
public struct EcowittResponse: Codable {
    public let code: Int
    public let msg: String
    public let time: String  // v3 API uses string for time
    public let data: EcowittData?
    
    public init(code: Int, msg: String, time: String, data: EcowittData?) {
        self.code = code
        self.msg = msg
        self.time = time
        self.data = data
    }
    
    enum CodingKeys: String, CodingKey {
        case code
        case msg
        case time
        case data
    }
}

// Main data structure for v3 API
public struct EcowittData: Codable {
    public let outdoor: OutdoorData?
    public let indoor: IndoorData?
    public let solar_and_uvi: SolarAndUVIData?
    public let rainfall: RainfallData?
    public let wind: WindData?
    public let pressure: PressureData?
    
    public init(outdoor: OutdoorData?, indoor: IndoorData?, solar_and_uvi: SolarAndUVIData?, rainfall: RainfallData?, wind: WindData?, pressure: PressureData?) {
        self.outdoor = outdoor
        self.indoor = indoor
        self.solar_and_uvi = solar_and_uvi
        self.rainfall = rainfall
        self.wind = wind
        self.pressure = pressure
    }
    
    enum CodingKeys: String, CodingKey {
        case outdoor
        case indoor
        case solar_and_uvi
        case rainfall
        case wind
        case pressure
    }
}

// Simplified weather data model for our app
public struct WeatherData: Codable {
    public let temperature: Double?
    public let humidity: Double?
    public let pressure: Double?
    public let windSpeed: Double?
    public let windDirection: Double?
    public let rainRate: Double?
    public let dailyRain: Double?
    public let solarRadiation: Double?
    public let uvIndex: Double?
    public let indoorTemperature: Double?
    public let indoorHumidity: Double?
    public let dewPoint: Double?
    public let feelsLike: Double?
    
    // These might not be available in all responses
    public let heatIndex: Double?
    public let windChill: Double?
    public let monthlyRain: Double?
    public let weeklyRain: Double?
    public let yearlyRain: Double?
    
    public init(
        temperature: Double?,
        humidity: Double?,
        pressure: Double?,
        windSpeed: Double?,
        windDirection: Double?,
        rainRate: Double?,
        dailyRain: Double?,
        solarRadiation: Double?,
        uvIndex: Double?,
        indoorTemperature: Double?,
        indoorHumidity: Double?,
        dewPoint: Double?,
        feelsLike: Double?,
        heatIndex: Double? = nil,
        windChill: Double? = nil,
        monthlyRain: Double? = nil,
        weeklyRain: Double? = nil,
        yearlyRain: Double? = nil
    ) {
        self.temperature = temperature
        self.humidity = humidity
        self.pressure = pressure
        self.windSpeed = windSpeed
        self.windDirection = windDirection
        self.rainRate = rainRate
        self.dailyRain = dailyRain
        self.solarRadiation = solarRadiation
        self.uvIndex = uvIndex
        self.indoorTemperature = indoorTemperature
        self.indoorHumidity = indoorHumidity
        self.dewPoint = dewPoint
        self.feelsLike = feelsLike
        self.heatIndex = heatIndex
        self.windChill = windChill
        self.monthlyRain = monthlyRain
        self.weeklyRain = weeklyRain
        self.yearlyRain = yearlyRain
    }
}

// MARK: - V3 API Data Structures

public struct OutdoorData: Codable {
    public let temperature: ValueData?
    public let humidity: ValueData?
    public let feels_like: ValueData?
    public let dew_point: ValueData?
    
    enum CodingKeys: String, CodingKey {
        case temperature
        case humidity
        case feels_like
        case dew_point
    }
}

public struct IndoorData: Codable {
    public let temperature: ValueData?
    public let humidity: ValueData?
}

public struct SolarAndUVIData: Codable {
    public let solar: ValueData?
    public let uvi: ValueData?
}

public struct RainfallData: Codable {
    public let rain_rate: ValueData?
    public let daily: ValueData?
    public let weekly: ValueData?
    public let monthly: ValueData?
    public let yearly: ValueData?
    
    enum CodingKeys: String, CodingKey {
        case rain_rate
        case daily
        case weekly
        case monthly
        case yearly
    }
}

public struct WindData: Codable {
    public let wind_speed: ValueData?
    public let wind_direction: ValueData?
    public let wind_gust: ValueData?

    enum CodingKeys: String, CodingKey {
        case wind_speed
        case wind_direction
        case wind_gust
    }
}

public struct PressureData: Codable {
    public let relative: ValueData?  // This is the barometric pressure we want
    
    enum CodingKeys: String, CodingKey {
        case relative
    }
}

public struct ValueData: Codable {
    public let time: String
    public let unit: String
    public let value: String
    
    enum CodingKeys: String, CodingKey {
        case time
        case unit
        case value
    }
    
    // Helper to convert value to Double
    public var doubleValue: Double? {
        return Double(value)
    }
}
