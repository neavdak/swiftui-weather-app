import SwiftUI

struct ContentView: View {
    private let service = WeatherService()

    // `@AppStorage` saves lightweight preferences automatically in UserDefaults.
    @AppStorage("temperatureUnit") private var unit: TemperatureUnit = .celsius

    @State private var quickCities = City.samples
    @State private var selectedCity = City.samples[0]
    @State private var forecast: WeatherForecast?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isShowingSearch = false

    private var skyColors: [Color] {
        forecast?.current.condition.skyColors
            ?? [Color(red: 0.14, green: 0.36, blue: 0.68), Color(red: 0.28, green: 0.54, blue: 0.82)]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Dynamic sky gradient that morphs smoothly with the weather & time of day
                LinearGradient(
                    colors: skyColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.6), value: skyColors)

                ScrollView {
                    VStack(spacing: 20) {
                        cityPillBar

                        if isLoading && forecast == nil {
                            ProgressView("Fetching live weather...")
                                .padding(.top, 80)
                        } else if let errorMessage {
                            ContentUnavailableView {
                                Label("Unable to Load Weather", systemImage: "wifi.exclamationmark")
                            } description: {
                                Text(errorMessage)
                            } actions: {
                                Button("Try Again") {
                                    Task { await loadWeather() }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            .padding(.top, 40)
                        } else if let forecast {
                            currentWeatherHero(for: forecast.current)
                            statsRow(for: forecast.current)
                            sevenDayForecastCard(for: forecast.daily)
                        }
                    }
                    .padding(.vertical)
                }
            }
            .preferredColorScheme(.dark)
            .navigationTitle("Weather")
            .toolbar {
                ToolbarItem {
                    Button(unit.rawValue) {
                        withAnimation {
                            unit = (unit == .celsius) ? .fahrenheit : .celsius
                        }
                    }
                    .help("Switch between Celsius and Fahrenheit")
                }

                ToolbarItem {
                    Button("Search City", systemImage: "magnifyingglass") {
                        isShowingSearch = true
                    }
                }

                ToolbarItem {
                    Button("Refresh", systemImage: "arrow.clockwise") {
                        Task { await loadWeather() }
                    }
                    .disabled(isLoading)
                }
            }
            .sheet(isPresented: $isShowingSearch) {
                CitySearchView { chosenCity in
                    selectCity(chosenCity)
                }
            }
            .task(id: selectedCity) {
                await loadWeather()
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 620)
        #endif
    }

    private var cityPillBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(quickCities) { city in
                    Button(city.name) {
                        selectedCity = city
                    }
                    .buttonStyle(.plain)
                    .font(.subheadline.weight(city == selectedCity ? .semibold : .regular))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        city == selectedCity ? .white : .white.opacity(0.18),
                        in: Capsule()
                    )
                    .foregroundStyle(city == selectedCity ? .black : .white)
                }
            }
            .padding(.horizontal)
        }
    }

    private func currentWeatherHero(for current: CurrentWeather) -> some View {
        VStack(spacing: 10) {
            Text(selectedCity.name)
                .font(.largeTitle.bold())

            if !selectedCity.subtitle.isEmpty {
                Text(selectedCity.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
            }

            Image(systemName: current.condition.symbolName)
                .font(.system(size: 68))
                .foregroundStyle(current.condition.tintColor)
                .symbolRenderingMode(.hierarchical)
                .padding(.top, 6)

            Text(unit.formatted(current.temperature, decimals: 1))
                .font(.system(size: 60, weight: .thin, design: .rounded))
                .contentTransition(.numericText())

            HStack(spacing: 6) {
                Text(current.condition.description)
                Text("•")
                Text(current.isDay ? "Daytime" : "Night")
            }
            .font(.headline)
            .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.vertical, 8)
    }

    private func statsRow(for current: CurrentWeather) -> some View {
        HStack(spacing: 12) {
            statBox(title: "Humidity", value: "\(current.humidity)%", symbol: "humidity.fill")
            statBox(title: "Wind", value: "\(Int(current.windSpeed.rounded())) km/h", symbol: "wind")
        }
        .padding(.horizontal)
    }

    private func statBox(title: String, value: String, symbol: String) -> some View {
        VStack(spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
            Text(value)
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func sevenDayForecastCard(for days: [DailyForecast]) -> some View {
        let weekMin = days.map(\.minTempC).min() ?? 0
        let weekMax = days.map(\.maxTempC).max() ?? 1

        return VStack(alignment: .leading, spacing: 12) {
            Label("7-Day Forecast", systemImage: "calendar")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.75))

            ForEach(days) { day in
                HStack(spacing: 12) {
                    Text(day.dayLabel)
                        .font(.subheadline.weight(.medium))
                        .frame(width: 52, alignment: .leading)

                    Image(systemName: day.condition.symbolName)
                        .foregroundStyle(day.condition.tintColor)
                        .symbolRenderingMode(.hierarchical)
                        .frame(width: 26)

                    Text(unit.formatted(day.minTempC))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 36, alignment: .trailing)

                    temperatureBar(low: day.minTempC, high: day.maxTempC, weekMin: weekMin, weekMax: weekMax)

                    Text(unit.formatted(day.maxTempC))
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 36, alignment: .trailing)
                }

                if day.id != days.last?.id {
                    Divider()
                        .overlay(.white.opacity(0.15))
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    private func temperatureBar(low: Double, high: Double, weekMin: Double, weekMax: Double) -> some View {
        let span = max(weekMax - weekMin, 1)
        let startFraction = (low - weekMin) / span
        let widthFraction = max((high - low) / span, 0.08)

        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.2))

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.cyan, .yellow, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: proxy.size.width * widthFraction)
                    .offset(x: proxy.size.width * startFraction)
            }
        }
        .frame(height: 6)
    }

    private func selectCity(_ city: City) {
        if !quickCities.contains(where: { $0.id == city.id }) {
            quickCities.insert(city, at: 0)
        }
        selectedCity = city
    }

    private func loadWeather() async {
        isLoading = true
        errorMessage = nil

        do {
            forecast = try await service.fetchForecast(for: selectedCity)
        } catch {
            if !Task.isCancelled {
                errorMessage = error.localizedDescription
            }
        }

        isLoading = false
    }
}

#Preview {
    ContentView()
}
