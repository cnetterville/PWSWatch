//
//  TemperatureConverter.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation

// MARK: - Unit System

enum UnitSystem: String {
    case imperial, metric
    static let storageKey = "unitSystem"
}

// MARK: - Unit Converter

struct UnitConverter {
    /// Returns (numericString, unitLabel) e.g. ("22", "°C") or ("72", "°F")
    static func temperature(_ fahrenheit: Double, system: UnitSystem) -> (value: String, unit: String) {
        switch system {
        case .metric:  return ("\(Int(((fahrenheit - 32) * 5 / 9).rounded()))", "°C")
        case .imperial: return ("\(Int(fahrenheit.rounded()))", "°F")
        }
    }

    static func windSpeed(_ mph: Double, system: UnitSystem) -> (value: String, unit: String) {
        switch system {
        case .metric:  return ("\(Int((mph * 1.60934).rounded()))", "km/h")
        case .imperial: return ("\(Int(mph.rounded()))", "mph")
        }
    }

    static func pressure(_ inHg: Double, system: UnitSystem) -> (value: String, unit: String) {
        switch system {
        case .metric:  return (String(format: "%.0f", inHg * 33.8639), "hPa")
        case .imperial: return (String(format: "%.2f", inHg), "in")
        }
    }

    static func rain(_ inches: Double, system: UnitSystem) -> (value: String, unit: String) {
        switch system {
        case .metric:  return (String(format: "%.1f", inches * 25.4), "mm")
        case .imperial: return (String(format: "%.2f", inches), "in")
        }
    }

    static func rainRate(_ inchesPerHour: Double, system: UnitSystem) -> (value: String, unit: String) {
        switch system {
        case .metric:  return (String(format: "%.1f", inchesPerHour * 25.4), "mm/hr")
        case .imperial: return (String(format: "%.2f", inchesPerHour), "in/hr")
        }
    }
}

// MARK: - Legacy (kept for backward compatibility)

struct TemperatureConverter {
    static func fahrenheitToCelsius(_ fahrenheit: Double) -> Double {
        (fahrenheit - 32) * 5 / 9
    }

    static func celsiusToFahrenheit(_ celsius: Double) -> Double {
        (celsius * 9 / 5) + 32
    }

    static func formatTemperature(_ temperature: Double?, inCelsius: Bool = false) -> String {
        guard let temperature else { return "--" }
        if inCelsius {
            return String(format: "%.1f°C", fahrenheitToCelsius(temperature))
        }
        return String(format: "%.1f°F", temperature)
    }
}
