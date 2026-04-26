import SwiftUI
import WidgetKit

struct ContentView: View {
    @EnvironmentObject private var viewModel: WeatherViewModel
    @ObservedObject private var locationManager = LocationManager.shared
    @State private var currentIndex: Int = 0

    var body: some View {
        if locationManager.availableLocations.isEmpty {
            emptyStateView
        } else {
            GeometryReader { _ in
                TabView(selection: $currentIndex) {
                    ForEach(locationManager.availableLocations.indices, id: \.self) { index in
                        WeatherStationView(index: index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page)
            }
            .onChange(of: currentIndex) { oldValue, newValue in
                guard newValue != oldValue else { return }
                locationManager.selectedLocationIndex = newValue
            }
            .onAppear {
                currentIndex = locationManager.selectedLocationIndex
                viewModel.loadWeatherData()
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            if locationManager.isSyncingWithiOS {
                ProgressView()
                    .scaleEffect(1.2)
                Text("Syncing with iPhone...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "location.slash")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text("No Locations")
                    .font(.headline)
                Text("Open the iPhone app to add a weather station.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
    }
}

// MARK: - Weather Station View

struct WeatherStationView: View {
    let index: Int
    @EnvironmentObject private var viewModel: WeatherViewModel
    @State private var localWeatherData: WeatherData?
    @State private var isLoadingLocal = false
    @State private var localError: String?
    @State private var showSettings = false
    @AppStorage(UnitSystem.storageKey) private var unitSystemRaw: String = UnitSystem.imperial.rawValue

    private var unitSystem: UnitSystem { UnitSystem(rawValue: unitSystemRaw) ?? .imperial }

    private var location: Location {
        LocationManager.shared.availableLocations[safe: index] ?? Location(
            name: "Default",
            apiKey: "",
            applicationKey: "",
            macAddress: ""
        )
    }

    var body: some View {
        NavigationView {
            VStack {
                if isLoadingLocal && localWeatherData == nil {
                    loadingView
                } else if let weatherData = localWeatherData {
                    WeatherView(
                        weatherData: weatherData,
                        unitSystem: unitSystem,
                        isCellularMode: LocationManager.shared.isCellularMode,
                        onRefresh: { Task { await refreshData() } }
                    )
                    .refreshable { await refreshData() }
                } else {
                    noDataView
                }

                if let errorMessage = localError, localWeatherData != nil {
                    errorBanner(errorMessage)
                }
            }
            .navigationTitle(location.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack { SettingsSheet() }
            }
        }
        .onAppear {
            localWeatherData = viewModel.weatherData(for: location)
            localError = viewModel.error(for: location)

            if localWeatherData == nil || shouldRefreshData() {
                isLoadingLocal = true
                viewModel.fetchWeatherData(for: location)

                DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
                    isLoadingLocal = false
                }
            }
        }
        .onReceive(viewModel.$weatherDataCache) { cache in
            if let newData = cache[location.macAddress] {
                localWeatherData = newData
                isLoadingLocal = false
            }
        }
        .onReceive(viewModel.$errorCache) { errorCache in
            localError = errorCache[location.macAddress]
            if localError != nil {
                isLoadingLocal = false
            }
        }
    }

    private func shouldRefreshData() -> Bool {
        guard let data = localWeatherData else { return true }
        return Date().timeIntervalSince(data.timestamp) > 300
    }

    private func refreshData() async {
        isLoadingLocal = true
        localError = nil
        viewModel.fetchWeatherData(for: location)
        try? await Task.sleep(for: .seconds(8))
        isLoadingLocal = false
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading Weather")
                .font(.headline)
            Text(location.name)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }

    private var noDataView: some View {
        VStack(spacing: 16) {
            Image(systemName: "cloud.bolt")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No Weather Data")
                .font(.headline)
            if let errorMessage = localError {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            Button("Retry") {
                isLoadingLocal = true
                localError = nil
                viewModel.fetchWeatherData(for: location)
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.caption)
            Text(message)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(8)
        .background(Color.orange.opacity(0.2))
        .cornerRadius(8)
        .padding(.horizontal)
    }
}

// MARK: - Settings Sheet

struct SettingsSheet: View {
    @AppStorage(UnitSystem.storageKey) private var unitSystemRaw: String = UnitSystem.imperial.rawValue
    @AppStorage("complicationRefreshMinutes") private var refreshMinutes: Int = 15

    var body: some View {
        List {
            Section("Units") {
                Picker("Unit System", selection: $unitSystemRaw) {
                    Text("Imperial").tag(UnitSystem.imperial.rawValue)
                    Text("Metric").tag(UnitSystem.metric.rawValue)
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section("Complication Refresh") {
                Picker("Interval", selection: $refreshMinutes) {
                    Text("5 min").tag(5)
                    Text("10 min").tag(10)
                    Text("15 min").tag(15)
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
        .navigationTitle("Settings")
        .onChange(of: unitSystemRaw) { _, newValue in
            let groupDefaults = UserDefaults(suiteName: "group.com.nettervile.pwsview")
            groupDefaults?.set(newValue, forKey: UnitSystem.storageKey)
            groupDefaults?.synchronize()
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: refreshMinutes) { _, newValue in
            let groupDefaults = UserDefaults(suiteName: "group.com.nettervile.pwsview")
            groupDefaults?.set(newValue, forKey: "complicationRefreshMinutes")
            groupDefaults?.synchronize()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

// MARK: - Extensions

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    ContentView()
        .environmentObject(WeatherViewModel())
}
