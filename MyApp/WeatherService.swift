import Foundation
import SwiftUI

struct GeocodingResponse: Decodable {
    let results: [City]?
}

struct City: Identifiable, Hashable, Decodable {
    let id: Int
    let name: String
    let admin1: String?
    let country: String?
    let latitude: Double
    let longitude: Double

    var subtitle: String {
        [admin1, country]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    static let samples: [City] = [
        City(id: 1277333, name: "Bengaluru", admin1: "Karnataka", country: "India", latitude: 12.9716, longitude: 77.5946),
        City(id: 1275339, name: "Mumbai", admin1: "Maharashtra", country: "India", latitude: 19.0760, longitude: 72.8777),
        City(id: 2643743, name: "London", admin1: "England", country: "United Kingdom", latitude: 51.5074, longitude: -0.1278),
        City(id: 1850147, name: "Tokyo", admin1: "Tokyo", country: "Japan", latitude: 35.6762, longitude: 139.6503),
        City(id: 5128581, name: "New York", admin1: "New York", country: "United States", latitude: 40.7128, longitude: -74.0060)
    ]
}

enum TemperatureUnit: String, CaseIterable, Identifiable {
    case celsius = "°C"
    case fahrenheit = "°F"

    var id: Self { self }

    func convert(_ celsius: Double) -> Double {
        switch self {
        case .celsius:
            celsius
        case .fahrenheit:
            (celsius * 9 / 5) + 32
        }
    }

    func formatted(_ celsius: Double, decimals: Int = 0) -> String {
        let value = convert(celsius)
        return String(format: "%.\(decimals)f°", value)
    }
}

struct WeatherResponse: Decodable {
    let current: CurrentWeather
    let daily: DailyWeatherResponse
}

struct CurrentWeather: Decodable {
    let temperature: Double
    let humidity: Int
    let windSpeed: Double
    let weatherCode: Int
    let isDayValue: Int

    enum CodingKeys: String, CodingKey {
        case temperature = "temperature_2m"
        case humidity = "relative_humidity_2m"
        case windSpeed = "wind_speed_10m"
        case weatherCode = "weather_code"
        case isDayValue = "is_day"
    }

    var isDay: Bool {
        isDayValue == 1
    }

    var condition: WeatherCondition {
        WeatherCondition(code: weatherCode, isDay: isDay)
    }
}

struct DailyWeatherResponse: Decodable {
    let time: [String]
    let weatherCode: [Int]
    let maxTemperatures: [Double]
    let minTemperatures: [Double]

    enum CodingKeys: String, CodingKey {
        case time
        case weatherCode = "weather_code"
        case maxTemperatures = "temperature_2m_max"
        case minTemperatures = "temperature_2m_min"
    }
}

struct DailyForecast: Identifiable {
    let id: String
    let dayLabel: String
    let weatherCode: Int
    let minTempC: Double
    let maxTempC: Double

    var condition: WeatherCondition {
        WeatherCondition(code: weatherCode, isDay: true)
    }
}

struct WeatherForecast {
    let current: CurrentWeather
    let daily: [DailyForecast]
}

struct WeatherCondition {
    let description: String
    let symbolName: String
    let tintColor: Color
    let skyColors: [Color]

    init(code: Int, isDay: Bool = true) {
        switch code {
        case 0:
            description = "Clear Sky"
            symbolName = isDay ? "sun.max.fill" : "moon.stars.fill"
            tintColor = isDay ? .yellow : .indigo
            skyColors = isDay
                ? [Color(red: 0.14, green: 0.45, blue: 0.85), Color(red: 0.35, green: 0.68, blue: 0.95)]
                : [Color(red: 0.06, green: 0.09, blue: 0.24), Color(red: 0.14, green: 0.20, blue: 0.42)]
        case 1, 2, 3:
            description = "Partly Cloudy"
            symbolName = isDay ? "cloud.sun.fill" : "cloud.moon.fill"
            tintColor = isDay ? .orange : .cyan
            skyColors = isDay
                ? [Color(red: 0.22, green: 0.42, blue: 0.68), Color(red: 0.45, green: 0.58, blue: 0.74)]
                : [Color(red: 0.09, green: 0.12, blue: 0.25), Color(red: 0.20, green: 0.24, blue: 0.38)]
        case 45, 48:
            description = "Foggy"
            symbolName = "cloud.fog.fill"
            tintColor = .white
            skyColors = [Color(red: 0.32, green: 0.37, blue: 0.44), Color(red: 0.48, green: 0.53, blue: 0.58)]
        case 51...57:
            description = "Drizzle"
            symbolName = "cloud.drizzle.fill"
            tintColor = .cyan
            skyColors = [Color(red: 0.16, green: 0.27, blue: 0.44), Color(red: 0.30, green: 0.42, blue: 0.56)]
        case 61...67, 80...82:
            description = "Rain"
            symbolName = "cloud.rain.fill"
            tintColor = .cyan
            skyColors = [Color(red: 0.12, green: 0.20, blue: 0.36), Color(red: 0.24, green: 0.34, blue: 0.48)]
        case 71...77, 85, 86:
            description = "Snow"
            symbolName = "cloud.snow.fill"
            tintColor = .white
            skyColors = [Color(red: 0.25, green: 0.40, blue: 0.58), Color(red: 0.48, green: 0.62, blue: 0.76)]
        case 95, 96, 99:
            description = "Thunderstorm"
            symbolName = "cloud.bolt.rain.fill"
            tintColor = .yellow
            skyColors = [Color(red: 0.10, green: 0.10, blue: 0.22), Color(red: 0.24, green: 0.18, blue: 0.36)]
        default:
            description = "Cloudy"
            symbolName = "cloud.fill"
            tintColor = .white
            skyColors = [Color(red: 0.24, green: 0.32, blue: 0.44), Color(red: 0.40, green: 0.47, blue: 0.56)]
        }
    }
}

enum WeatherError: LocalizedError {
    case invalidURL
    case badResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Could not build a valid request URL."
        case .badResponse:
            "The weather server returned an unexpected response."
        }
    }
}

struct WeatherService {
    func fetchForecast(for city: City) async throws -> WeatherForecast {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code,is_day"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto")
        ]

        guard let url = components?.url else {
            throw WeatherError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw WeatherError.badResponse
        }

        let decoded = try JSONDecoder().decode(WeatherResponse.self, from: data)
        let dailyForecasts = buildDailyForecasts(from: decoded.daily)
        return WeatherForecast(current: decoded.current, daily: dailyForecasts)
    }

    func searchCities(matching query: String) async throws -> [City] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: trimmed),
            URLQueryItem(name: "count", value: "10"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components?.url else {
            throw WeatherError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw WeatherError.badResponse
        }

        let decoded = try JSONDecoder().decode(GeocodingResponse.self, from: data)
        return decoded.results ?? []
    }

    private func buildDailyForecasts(from daily: DailyWeatherResponse) -> [DailyForecast] {
        let inputFormatter = DateFormatter()
        inputFormatter.locale = Locale(identifier: "en_US_POSIX")
        inputFormatter.dateFormat = "yyyy-MM-dd"

        let weekdayFormatter = DateFormatter()
        weekdayFormatter.dateFormat = "EEE"

        let count = min(
            daily.time.count,
            daily.weatherCode.count,
            daily.minTemperatures.count,
            daily.maxTemperatures.count
        )

        return (0..<count).map { index in
            let dateString = daily.time[index]
            let label: String
            if index == 0 {
                label = "Today"
            } else if let date = inputFormatter.date(from: dateString) {
                label = weekdayFormatter.string(from: date)
            } else {
                label = dateString
            }

            return DailyForecast(
                id: dateString,
                dayLabel: label,
                weatherCode: daily.weatherCode[index],
                minTempC: daily.minTemperatures[index],
                maxTempC: daily.maxTemperatures[index]
            )
        }
    }
}
