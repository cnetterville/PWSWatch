//
//  AddLocationView.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import SwiftUI

struct AddLocationView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var apiKey = ""
    @State private var applicationKey = ""
    @State private var macAddress = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Location Details") {
                    TextField("Location Name", text: $name)
                    TextField("MAC Address", text: $macAddress)
                        .autocapitalization(.allCharacters)
                        .disableAutocorrection(true)
                }
                
                Section("API Configuration") {
                    TextField("API Key", text: $apiKey)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    TextField("Application Key", text: $applicationKey)
                        .autocapitalization(.allCharacters)
                        .disableAutocorrection(true)
                }
                
                Section("Instructions") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. Get your API keys from the Ecowitt app or website")
                        Text("2. Find your weather station's MAC address")
                        Text("3. Enter a friendly name for this location")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Add Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveLocation()
                    }
                    .disabled(!isFormValid)
                }
            }
        }
    }
    
    private var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !applicationKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !macAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func saveLocation() {
        let location = ConfigurableLocation(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
            applicationKey: applicationKey.trimmingCharacters(in: .whitespacesAndNewlines),
            macAddress: macAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        configManager.addLocation(location)
        dismiss()
    }
}

#Preview {
    AddLocationView()
}