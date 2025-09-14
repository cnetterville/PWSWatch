//
//  TemperatureConverter.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation

struct TemperatureConverter {
    static func fahrenheitToCelsius(_ fahrenheit: Double) -> Double {
        return (fahrenheit - 32) * 5/9
    }
    
    static func celsiusToFahrenheit(_ celsius: Double) -> Double {
        return (celsius * 9/5) + 32
    }
    
    static func formatTemperature(_ temperature: Double?, inCelsius: Bool = false) -> String {
        guard let temperature = temperature else { return "--" }
        
        if inCelsius {
            let celsius = fahrenheitToCelsius(temperature)
            return String(format: "%.1f°C", celsius)
        } else {
            return String(format: "%.1f°F", temperature)
        }
    }
}