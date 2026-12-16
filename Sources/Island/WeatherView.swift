import SwiftUI

/// Weather tab: either the city-search editor or the current weather + forecast.
/// While editing, it pins the island open (so it won't collapse as you move the
/// mouse to type) and focuses the text field.
struct WeatherView: View {
    @ObservedObject var model: WeatherModel
    @FocusState private var fieldFocused: Bool
    @State private var spin = false

    private var editing: Bool { model.isEditing || model.city == nil }

    var body: some View {
        Group {
            if editing {
                searchUI
            } else {
                weatherUI
            }
        }
        // Pinning is handled centrally in IslandModel (see refreshPin); here we
        // only drive focus and the initial fetch.
        .onAppear {
            fieldFocused = editing
            Task { await model.refresh() }
        }
        .onChange(of: model.isEditing) { _, _ in
            fieldFocused = editing
        }
    }

    // MARK: - Search

    private var searchUI: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.tight) {
            HStack(spacing: Theme.Spacing.tight) {
                Image(systemName: "magnifyingglass")
                    .font(Theme.Font.subhead)
                    .foregroundStyle(Theme.Text.tertiary)
                TextField("Enter city", text: $model.query)
                    .textFieldStyle(.plain)
                    .font(Theme.Font.body)
                    .foregroundStyle(Theme.Text.primary)
                    .focused($fieldFocused)
                    .onSubmit { if let first = model.results.first { model.select(first) } }
                if model.city != nil {
                    Button { model.cancelEditing() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.Text.faint)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(Theme.Spacing.tight)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.field).fill(Theme.Fill.subtle))

            ScrollView {
                VStack(spacing: 2) {
                    ForEach(model.results) { result in
                        Button { model.select(result) } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(result.name)
                                    .font(Theme.Font.subheadEmphasized)
                                    .foregroundStyle(Theme.Text.primary)
                                if !result.subtitle.isEmpty {
                                    Text(result.subtitle)
                                        .font(Theme.Font.caption)
                                        .foregroundStyle(Theme.Text.tertiary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 5)
                            .padding(.horizontal, Theme.Spacing.tight)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            // Capped so search mode fits the weather tab's height; extra
            // results scroll instead of growing the island.
            .frame(maxHeight: 130)
        }
        .onChange(of: model.query) { _, _ in model.searchCities() }
    }

    // MARK: - Weather

    private var weatherUI: some View {
        VStack(spacing: 20) {
            HStack(spacing: 10) {
                city
                Spacer(minLength: 0)
                if case .loaded(let data) = model.phase { current(data) }
            }
            phaseContent
        }
        // Spin the refresh icon while a fetch is in flight, then settle.
        .onChange(of: model.isRefreshing) { _, refreshing in
            if refreshing {
                withAnimation(.linear(duration: 0.8).repeatForever(autoreverses: false)) { spin = true }
            } else {
                withAnimation(.linear(duration: 0.2)) { spin = false }
            }
        }
    }

    private var city: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 3) {
                Text(model.city?.name ?? "")
                    .font(Theme.Font.heading)
                    .lineLimit(1)
                    .help(model.city?.name ?? "")
                Button { model.beginEditing() } label: {
                    Image(systemName: "pencil").frame(width: 22, height: 22)
                }
                .help("Change city")
                Button { Task { await model.refresh(force: true) } } label: {
                    Image(systemName: "arrow.clockwise")
                        .rotationEffect(.degrees(spin ? 360 : 0))
                        .frame(width: 22, height: 22)
                }
                .help("Refresh weather")
                .disabled(model.isRefreshing)
            }
            .font(Theme.Font.subhead)
            .buttonStyle(.plain)
            if let subtitle = model.city?.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(Theme.Font.footnote)
                    .foregroundStyle(Theme.Text.tertiary)
                    .lineLimit(1)
                    .help(subtitle)
            }
            if case .loaded(let data) = model.phase {
                Text(WeatherCode.text(data.code))
                    .font(Theme.Font.subhead)
                    .foregroundStyle(Theme.Text.secondary)
                    .lineLimit(1)
            }
        }
        .foregroundStyle(Theme.Text.primary)
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch model.phase {
        case .loading:
            ProgressView()
                .controlSize(.small)
                .frame(maxWidth: .infinity, minHeight: 90)
        case .failed(let message):
            VStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(Theme.warn)
                Text(message)
                    .font(Theme.Font.footnote)
                    .foregroundStyle(Theme.Text.secondary)
                Button("Retry") { Task { await model.refresh(force: true) } }
                    .buttonStyle(.plain)
                    .font(Theme.Font.footnote)
                    .foregroundStyle(Theme.accent)
            }
            .frame(maxWidth: .infinity, minHeight: 90)
        case .loaded(let data):
            forecast(data)
        case .needsCity:
            EmptyView()
        }
    }

    private func current(_ data: WeatherData) -> some View {
        VStack(alignment: .trailing, spacing: 3) {
            HStack(spacing: 10) {
                Image(systemName: WeatherCode.symbol(data.code, isDay: data.isDay))
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 30))
                Text(temp(data.temperature))
                    .font(Theme.Font.display)
                    .foregroundStyle(Theme.Text.primary)
            }
            Text("Feels like \(temp(data.apparentTemperature))")
                .font(Theme.Font.footnote)
                .foregroundStyle(Theme.Text.tertiary)
        }
        .fixedSize()
    }

    private func forecast(_ data: WeatherData) -> some View {
        HStack(spacing: 0) {
            ForEach(data.daily.prefix(5)) { day in
                VStack(spacing: Theme.Spacing.element) {
                    Text(weekday(day.date))
                        .font(Theme.Font.footnote)
                        .foregroundStyle(Theme.Text.secondary)
                    Image(systemName: WeatherCode.symbol(day.code, isDay: true))
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 15))
                        .frame(height: 20)
                    Text(temp(day.max))
                        .font(Theme.Font.subheadEmphasized)
                        .foregroundStyle(Theme.Text.primary)
                    Text(temp(day.min))
                        .font(Theme.Font.footnote)
                        .foregroundStyle(Theme.Text.tertiary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 2)
    }

    // MARK: - Helpers

    private func temp(_ value: Double) -> String { "\(Int(value.rounded()))°" }

    private func weekday(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
}
