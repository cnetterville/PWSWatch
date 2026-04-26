import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: WeatherViewModel
    @State private var currentIndex: Int = 0

    var body: some View {
        GeometryReader { _ in
            TabView(selection: $currentIndex) {
                ForEach(LocationManager.shared.availableLocations.indices, id: \.self) { index in
                    WeatherStationView(index: index)
                        .tag(index)
                }
            }
            .tabViewStyle(.page)
        }
        .onChange(of: currentIndex) { oldValue, newValue in
            guard newValue != oldValue else { return }
            LocationManager.shared.selectedLocationIndex = newValue
        }
        .onAppear {
            currentIndex = LocationManager.shared.selectedLocationIndex
            viewModel.loadWeatherData()
        }
    }
}

// MARK: - Weather Station View

struct WeatherStationView: View {
    let index: Int
    @EnvironmentObject private var viewModel: WeatherViewModel
    @State private var localWeatherData: WeatherData?
    @State private var isLoadingLocal = false
    @State private var localError: String?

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
        }
        .onAppear {
            localWeatherData = viewModel.weatherData(for: location)
            localError = viewModel.error(for: location)

            if localWeatherData == nil || shouldRefreshData() {
                isLoadingLocal = true
                Task { await viewModel.fetchWeatherData(for: location) }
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
        await viewModel.fetchWeatherData(for: location)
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
                Task { await viewModel.fetchWeatherData(for: location) }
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
