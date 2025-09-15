//
//  LocationNavigationButtons.swift
//  PWSWatch Watch App
//
//  Created by Assistant
//

import SwiftUI
import WatchKit

struct LocationNavigationButtons: View {
    @EnvironmentObject var viewModel: WeatherViewModel
    @EnvironmentObject var locationManager: LocationManager
    
    var body: some View {
        if locationManager.availableLocations.count > 1 {
            HStack {
                // Previous location
                Button(action: {
                    viewModel.previousLocation()
                    WKInterfaceDevice.current().play(.directionUp)
                }) {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isLoading)
                
                Spacer()
                
                // Location indicator
                Text("\(locationManager.selectedLocationIndex + 1) of \(locationManager.availableLocations.count)")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.3))
                    .foregroundColor(.white)
                    .cornerRadius(12)
                
                Spacer()
                
                // Next location
                Button(action: {
                    viewModel.nextLocation()
                    WKInterfaceDevice.current().play(.directionDown)
                }) {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                        .background(Color.black.opacity(0.3))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isLoading)
            }
            .padding(.horizontal)
        }
    }
}