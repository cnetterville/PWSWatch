//
//  ComplicationPreview.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import SwiftUI
import ClockKit

struct ComplicationPreview: View {
    let complicationFamily: CLKComplicationFamily
    
    var body: some View {
        VStack {
            Text("Complication Preview")
                .font(.headline)
            
            Text("Family: \(familyName)")
                .font(.caption)
                .foregroundColor(.secondary)
            
            // Preview content based on family
            switch complicationFamily {
            case .modularSmall:
                Text("72°")
                    .font(.title2)
                    .bold()
            case .modularLarge:
                VStack(alignment: .leading) {
                    Text("72°F")
                        .font(.headline)
                    Text("💧 65% 💨 8 mph")
                        .font(.caption)
                }
            case .circularSmall:
                Text("72")
                    .font(.title3)
                    .bold()
            case .graphicCircular:
                Image(systemName: "sun.max.fill")
                    .font(.title)
                    .foregroundColor(.yellow)
            case .graphicRectangular:
                VStack(alignment: .leading) {
                    Text("72°F Weather")
                        .font(.headline)
                    Text("Humidity: 65%")
                        .font(.caption)
                    Text("Wind: 8 mph")
                        .font(.caption)
                }
            default:
                Text("Weather")
                    .font(.caption)
            }
        }
        .padding()
        .background(Color.black)
        .cornerRadius(8)
    }
    
    private var familyName: String {
        switch complicationFamily {
        case .modularSmall: return "Modular Small"
        case .modularLarge: return "Modular Large"
        case .utilitarianSmall: return "Utilitarian Small"
        case .utilitarianSmallFlat: return "Utilitarian Small Flat"
        case .utilitarianLarge: return "Utilitarian Large"
        case .circularSmall: return "Circular Small"
        case .extraLarge: return "Extra Large"
        case .graphicCorner: return "Graphic Corner"
        case .graphicBezel: return "Graphic Bezel"
        case .graphicCircular: return "Graphic Circular"
        case .graphicRectangular: return "Graphic Rectangular"
        case .graphicExtraLarge: return "Graphic Extra Large"
        @unknown default: return "Unknown"
        }
    }
}

#Preview("Modular Small") {
    ComplicationPreview(complicationFamily: .modularSmall)
}

#Preview("Modular Large") {
    ComplicationPreview(complicationFamily: .modularLarge)
}

#Preview("Graphic Circular") {
    ComplicationPreview(complicationFamily: .graphicCircular)
}

#Preview("Graphic Rectangular") {
    ComplicationPreview(complicationFamily: .graphicRectangular)
}