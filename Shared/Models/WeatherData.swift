//
//  WeatherData.swift
//  PWSWatch Shared
//
//  Created by Assistant
//

import Foundation

// MARK: - Main WeatherData Model (Used throughout the app)
public struct WeatherData: Identifiable, Codable {
    public let id = UUID()
    public let timestamp: Date
    
    public let temperature: Double?
    public let humidity: Double?
    public let pressure: Double?
    public let windSpeed: Double?
    public let windDirection: Double?
    public let windGust: Double?
    public let uvIndex: Double?
    public let solarRadiation: Double?
    public let rainRate: Double?
    public let dailyRain: Double?
    public let rainLastHour: Double?
    public let rainLast24Hours: Double?
    
    public let indoorTemperature: Double?
    public let indoorHumidity: Double?
    
    // Additional fields from Ecowitt v3 API
    public let dewPoint: Double?
    public let feelsLike: Double?
    public let heatIndex: Double?
    public let windChill: Double?
    public let monthlyRain: Double?
    public let weeklyRain: Double?
    public let yearlyRain: Double?
    
    public init(
        timestamp: Date = Date(),
        temperature: Double? = nil,
        humidity: Double? = nil,
        pressure: Double? = nil,
        windSpeed: Double? = nil,
        windDirection: Double? = nil,
        windGust: Double? = nil,
        uvIndex: Double? = nil,
        solarRadiation: Double? = nil,
        rainRate: Double? = nil,
        dailyRain: Double? = nil,
        rainLastHour: Double? = nil,
        rainLast24Hours: Double? = nil,
        indoorTemperature: Double? = nil,
        indoorHumidity: Double? = nil,
        dewPoint: Double? = nil,
        feelsLike: Double? = nil,
        heatIndex: Double? = nil,
        windChill: Double? = nil,
        monthlyRain: Double? = nil,
        weeklyRain: Double? = nil,
        yearlyRain: Double? = nil
    ) {
        self.timestamp = timestamp
        self.temperature = temperature
        self.humidity = humidity
        self.pressure = pressure
        self.windSpeed = windSpeed
        self.windDirection = windDirection
        self.windGust = windGust
        self.uvIndex = uvIndex
        self.solarRadiation = solarRadiation
        self.rainRate = rainRate
        self.dailyRain = dailyRain
        self.rainLastHour = rainLastHour
        self.rainLast24Hours = rainLast24Hours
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
    
    enum CodingKeys: String, CodingKey {
        case timestamp
        case temperature
        case humidity
        case pressure
        case windSpeed
        case windDirection
        case windGust
        case uvIndex
        case solarRadiation
        case rainRate
        case dailyRain
        case rainLastHour
        case rainLast24Hours
        case indoorTemperature
        case indoorHumidity
        case dewPoint
        case feelsLike
        case heatIndex
        case windChill
        case monthlyRain
        case weeklyRain
        case yearlyRain
        // Note: 'id' is intentionally excluded from CodingKeys
    }
}

// MARK: - Ecowitt API Response Models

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
    
    // Custom decoding to handle both dictionary and array for data field
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.code = try container.decode(Int.self, forKey: .code)
        self.msg = try container.decode(String.self, forKey: .msg)
        self.time = try container.decode(String.self, forKey: .time)
        
        // Try to decode data as EcowittData, if that fails, it might be an array (error case)
        do {
            self.data = try container.decode(EcowittData?.self, forKey: .data)
        } catch {
            // If data is an array (like in error responses), set data to nil
            // This will consume the array and allow decoding to continue
            _ = try? container.decode([String].self, forKey: .data)
            self.data = nil
        }
    }
}

// Main data structure for v3 API
public struct EcowittData: Codable {
    public let outdoor: OutdoorData?
    public let indoor: IndoorData?
    public let solar_and_uvi: SolarAndUVIData?
    public let rainfall: RainfallData?
    public let rainfall_piezo: RainfallData?  // Add support for piezo rain sensors
    public let wind: WindData?
    public let pressure: PressureData?
    
    public init(outdoor: OutdoorData?, indoor: IndoorData?, solar_and_uvi: SolarAndUVIData?, rainfall: RainfallData?, rainfall_piezo: RainfallData?, wind: WindData?, pressure: PressureData?) {
        self.outdoor = outdoor
        self.indoor = indoor
        self.solar_and_uvi = solar_and_uvi
        self.rainfall = rainfall
        self.rainfall_piezo = rainfall_piezo
        self.wind = wind
        self.pressure = pressure
    }
    
    enum CodingKeys: String, CodingKey {
        case outdoor
        case indoor
        case solar_and_uvi
        case rainfall
        case rainfall_piezo
        case wind
        case pressure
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
    public let hourly: ValueData?  // For piezo sensors
    public let event: ValueData?   // For piezo sensors
    public let state: ValueData?   // For piezo sensors
    
    enum CodingKeys: String, CodingKey {
        case rain_rate
        case daily
        case weekly
        case monthly
        case yearly
        case hourly
        case event
        case state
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

// MARK: - Extension to convert EcowittData to WeatherData

extension EcowittData {
    public func toWeatherData() -> WeatherData {
        // Use rainfall_piezo data if available, otherwise fall back to rainfall
        let rainfallSource = rainfall_piezo ?? rainfall
        
        return WeatherData(
            timestamp: Date(),
            temperature: outdoor?.temperature?.doubleValue,
            humidity: outdoor?.humidity?.doubleValue,
            pressure: pressure?.relative?.doubleValue,
            windSpeed: wind?.wind_speed?.doubleValue,
            windDirection: wind?.wind_direction?.doubleValue,
            windGust: wind?.wind_gust?.doubleValue,
            uvIndex: solar_and_uvi?.uvi?.doubleValue,
            solarRadiation: solar_and_uvi?.solar?.doubleValue,
            rainRate: rainfallSource?.rain_rate?.doubleValue,
            dailyRain: rainfallSource?.daily?.doubleValue,
            rainLastHour: rainfallSource?.hourly?.doubleValue, // Now available from piezo data
            rainLast24Hours: nil, // Still not available in v3 API
            indoorTemperature: indoor?.temperature?.doubleValue,
            indoorHumidity: indoor?.humidity?.doubleValue,
            dewPoint: outdoor?.dew_point?.doubleValue,
            feelsLike: outdoor?.feels_like?.doubleValue,
            heatIndex: nil, // Would need to be calculated
            windChill: nil, // Would need to be calculated
            monthlyRain: rainfallSource?.monthly?.doubleValue,
            weeklyRain: rainfallSource?.weekly?.doubleValue,
            yearlyRain: rainfallSource?.yearly?.doubleValue
        )
    }
}

// MARK: - Fallback Data Extension

extension WeatherData {
    /// Fallback weather data when real data is unavailable
    public static var fallback: WeatherData {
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