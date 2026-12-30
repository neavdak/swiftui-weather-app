import SwiftUI

struct CitySearchView: View {
    private let service = WeatherService()
    let onSelect: (City) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [City] = []
    @State private var isSearching = false
    @State private var errorMessage: String?

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search input bar
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField("Search any city (e.g. Paris, Delhi, Seoul)...", text: $query)
                        .textFieldStyle(.plain)

                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
                .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                .padding()

                // Results area
                if trimmedQuery.count < 2 {
                    List {
                        Section("Popular Cities") {
                            ForEach(City.samples) { city in
                                cityRow(for: city)
                            }
                        }
                    }
                } else if isSearching {
                    Spacer()
                    ProgressView("Searching cities...")
                    Spacer()
                } else if let errorMessage {
                    ContentUnavailableView(
                        "Search Failed",
                        systemImage: "wifi.exclamationmark",
                        description: Text(errorMessage)
                    )
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: trimmedQuery)
                } else {
                    List(results) { city in
                        cityRow(for: city)
                    }
                }
            }
            .navigationTitle("Search City")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            // Automatically cancels and restarts on every keystroke — giving us built-in debouncing!
            .task(id: query) {
                await performDebouncedSearch()
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 420)
        #endif
    }

    private func cityRow(for city: City) -> some View {
        Button {
            onSelect(city)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(city.name)
                    .font(.headline)
                if !city.subtitle.isEmpty {
                    Text(city.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func performDebouncedSearch() async {
        errorMessage = nil

        guard trimmedQuery.count >= 2 else {
            results = []
            isSearching = false
            return
        }

        // Wait 350ms after the user stops typing before hitting the API.
        do {
            try await Task.sleep(for: .milliseconds(350))
        } catch {
            // Task was cancelled because the user typed another character.
            return
        }

        isSearching = true

        do {
            let cities = try await service.searchCities(matching: trimmedQuery)
            if !Task.isCancelled {
                results = cities
            }
        } catch {
            if !Task.isCancelled {
                errorMessage = error.localizedDescription
            }
        }

        isSearching = false
    }
}

#Preview {
    CitySearchView { _ in }
}
