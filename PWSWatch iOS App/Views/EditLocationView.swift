//
//  EditLocationView.swift
//  PWSWatch iOS App
//
//  Created by Assistant
//

import SwiftUI

struct EditLocationView: View {
    @StateObject private var configManager = ConfigurationManager.shared
    @Environment(\.dismiss) private var dismiss
    
    let location: ConfigurableLocation
    
    @State private var name: String
    @State private var apiKey: String
    @State private var applicationKey: String
    @State private var macAddress: String
    
    init(location: ConfigurableLocation) {
        self.location = location
        self._name = State(initialValue: location.name)
        self._apiKey = State(initialValue: location.apiKey)
        self._applicationKey = State(initialValue: location.applicationKey)
        self._macAddress = State(initialValue: location.macAddress)
    }
    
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
            }
            .navigationTitle("Edit Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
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
    
    private func saveChanges() {
        let updatedLocation = ConfigurableLocation(
            id: location.id,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
            applicationKey: applicationKey.trimmingCharacters(in: .whitespacesAndNewlines),
            macAddress: macAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        configManager.updateLocation(updatedLocation)
        dismiss()
    }
}

#Preview {
    EditLocationView(location: ConfigurableLocation(
        name: "Test Location",
        apiKey: "test-api-key",
        applicationKey: "test-app-key",
        macAddress: "AA:BB:CC:DD:EE:FF"
    ))
}