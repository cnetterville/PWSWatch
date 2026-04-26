//
//  WeatherViewModel.swift
//  PWSWatch Watch App
//
//  Created by Curtis Netterville on 8/28/25.
//

import Foundation
import SwiftUI
import Combine
import WatchKit

@MainActor
class WeatherViewModel: ObservableObject {
    @Published var weatherDataCache: [String: WeatherData] = [:]
    @Published var errorCache: [String: String] = [:]

    private let locationManager = LocationManager.shared
    private let weatherService = WeatherService.shared
    private var cancellables = Set<AnyCancellable>()
    private var hasLoadedInitialData = false
    private var periodicUpdateTask: Task<Void, Never>?

    var currentLocation: Location {
        locationManager.currentLocation
    }

    func weatherData(for location: Location) -> WeatherData? {
        weatherDataCache[location.macAddress]
    }

    func error(for location: Location) -> String? {
        errorCache[location.macAddress]
    }

    init() {
        setupObservers()
    }

    deinit {
        periodicUpdateTask?.cancel()
    }

    // MARK: - Setup

    private func setupObservers() {
        locationManager.$selectedLocationIndex
            .dropFirst()
            .removeDuplicates()
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { [weak self] in await self?.fetchWeatherData(for: self?.currentLocation) }
            }
            .store(in: &cancellables)

        WatchConnectivityManager.shared.$weatherDataCache
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newCache in
                self?.weatherDataCache = newCache
            }
            .store(in: &cancellables)
    }

    // MARK: - Public Interface

    func loadWeatherData() {
        guard !hasLoadedInitialData else { return }
        hasLoadedInitialData = true
        Task { await fetchWeatherData(for: currentLocation) }
        startPeriodicUpdates()
    }

    func fetchWeatherData(for location: Location) async {
        // Skip if data is less than 1 minute old
        if let cached = weatherDataCache[location.macAddress],
           Date().timeIntervalSince(cached.timestamp) < 60 {
            return
        }

        errorCache[location.macAddress] = nil

        do {
            let data = try await weatherService.fetchWeatherData(for: location)
            weatherDataCache[location.macAddress] = data
            errorCache[location.macAddress] = nil
            WKInterfaceDevice.current().play(.success)
            print("✅ WeatherViewModel: Got data for \(location.name) — \(data.temperature.map { "\($0)°" } ?? "no temp")")
        } catch {
            print("❌ WeatherViewModel: Error for \(location.name): \(error.localizedDescription)")
            errorCache[location.macAddress] = error.localizedDescription
        }
    }

    // MARK: - Private

    private func fetchWeatherData(for location: Location?) async {
        guard let location else { return }
        await fetchWeatherData(for: location)
    }

    private func startPeriodicUpdates() {
        periodicUpdateTask?.cancel()
        periodicUpdateTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(300))
                guard !Task.isCancelled else { break }
                await fetchWeatherData(for: currentLocation)
            }
        }
    }
}
