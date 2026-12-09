import SwiftUI
import SwiftData
import Charts

// Holds the aggregated visit count, average rating, and cafe names for a single calendar month
struct MonthlyVisitStat: Identifiable {
    let date: Date
    let count: Int
    let averageRating: Double
    let cafeNames: [String]

    var id: Date { date }

    var shortMonthLabel: String {
        date.formatted(.dateTime.month(.abbreviated))
    }
}

// Insights sheet showing total visits, average rating, a monthly bar chart, and country rankings
struct StatsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var visits: [Visit]

    @State private var selectedDate: Date?

    // Calculates the overall average star rating across every logged visit
    private var averageRating: Double {
        guard !visits.isEmpty else { return 0 }
        let sum = visits.reduce(0) { $0 + $1.overallRating }
        return Double(sum) / Double(visits.count)
    }

    // Groups visits by country and sorts them from most visited to least visited
    private var countryBadges: [(name: String, flag: String, count: Int)] {
        let grouped = Dictionary(grouping: visits.compactMap(\.cafe)) { $0.country }
        return grouped.map { (country, cafeList) in
            let code = cafeList.first?.countryCode ?? ""
            return (name: country, flag: code.flagEmoji, count: cafeList.count)
        }
        .filter { !$0.name.isEmpty }
        .sorted { $0.count > $1.count }
    }

    // Builds a continuous month-by-month timeline (at least 12 months) so empty months still appear on the chart
    private var monthlyStats: [MonthlyVisitStat] {
        guard !visits.isEmpty else { return [] }

        let calendar = Calendar.current
        let grouped = Dictionary(grouping: visits) { visit in
            calendar.date(from: calendar.dateComponents([.year, .month], from: visit.date)) ?? visit.date
        }

        let sortedDates = grouped.keys.sorted()
        guard let latestMonth = sortedDates.last,
              let earliestVisitMonth = sortedDates.first else {
            return []
        }

        let elevenMonthsBeforeLatest = calendar.date(byAdding: .month, value: -11, to: latestMonth) ?? earliestVisitMonth
        let startMonth = min(earliestVisitMonth, elevenMonthsBeforeLatest)

        var timeline: [MonthlyVisitStat] = []
        var current = startMonth

        while current <= latestMonth {
            let monthVisits = grouped[current] ?? []
            let avg = monthVisits.isEmpty
                ? 0
                : Double(monthVisits.reduce(0) { $0 + $1.overallRating }) / Double(monthVisits.count)
            let names = Set(monthVisits.compactMap { $0.cafe?.name }).sorted()

            timeline.append(
                MonthlyVisitStat(
                    date: current,
                    count: monthVisits.count,
                    averageRating: avg,
                    cafeNames: names
                )
            )

            guard let nextMonth = calendar.date(byAdding: .month, value: 1, to: current) else { break }
            current = nextMonth
        }

        return timeline
    }

    // Finds the month matching the bar the user tapped on the chart
    private var selectedStat: MonthlyVisitStat? {
        guard let selectedDate else { return nil }
        return monthlyStats.first {
            Calendar.current.isDate($0.date, equalTo: selectedDate, toGranularity: .month)
        }
    }

    private var maxMonthlyCount: Int {
        max(monthlyStats.map(\.count).max() ?? 1, 1)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Top summary KPI cards
                    HStack(spacing: 12) {
                        StatKPIBox(title: "Total Visits", value: "\(visits.count)")
                        StatKPIBox(title: "Avg Rating", value: String(format: "%.1f ★", averageRating))
                    }

                    monthlyChartSection

                    // Ranked list of countries with flag emojis and visit counts
                    VStack(alignment: .leading, spacing: 10) {
                        Text("COUNTRIES SIPPED IN")
                            .font(.caption.bold())
                            .foregroundStyle(SipTheme.secondaryText)

                        ForEach(countryBadges, id: \.name) { item in
                            HStack {
                                Text("\(item.flag) \(item.name)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(SipTheme.espresso)
                                Spacer()
                                Text("\(item.count) \(item.count == 1 ? "visit" : "visits")")
                                    .font(.caption)
                                    .foregroundStyle(SipTheme.secondaryText)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding()
                    .background(SipTheme.cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding()
            }
            .background(SipTheme.background)
            .navigationTitle("SipMap Insights")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(SipTheme.espresso)
                }
            }
        }
    }

    // Horizontally scrollable Swift Charts bar chart with tap-to-select month columns
    private var monthlyChartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("VISITS PER MONTH")
                    .font(.caption.bold())
                    .foregroundStyle(SipTheme.secondaryText)
                Spacer()
                if selectedStat != nil {
                    Button("Clear") {
                        withAnimation(.easeInOut(duration: 0.2)) { selectedDate = nil }
                    }
                    .font(.caption.bold())
                    .foregroundStyle(SipTheme.espresso)
                }
            }

            if monthlyStats.isEmpty {
                Text("Log a visit to see your monthly chart.")
                    .font(.caption)
                    .foregroundStyle(SipTheme.secondaryText)
            } else {
                ScrollViewReader { scrollProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        Chart(monthlyStats) { stat in
                            BarMark(
                                x: .value("Month", stat.date, unit: .month),
                                y: .value("Visits", stat.count),
                                width: .fixed(28)
                            )
                            .foregroundStyle(barColor(for: stat))
                            .cornerRadius(6)
                            .annotation(position: .top, spacing: 4) {
                                if !stat.cafeNames.isEmpty {
                                    Text("\(stat.count)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(SipTheme.espresso)
                                }
                            }
                        }
                        .chartYScale(domain: 0...(maxMonthlyCount + 1))
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .month)) { _ in
                                AxisValueLabel(format: .dateTime.month(.abbreviated))
                            }
                        }
                        .chartYAxis(.hidden)
                        .frame(width: max(CGFloat(monthlyStats.count) * 52, 320), height: 185)
                        .padding(.top, 16)
                        // Transparent tap targets over each month column so bars are easy to tap
                        .overlay(alignment: .bottomLeading) {
                            HStack(spacing: 0) {
                                ForEach(monthlyStats) { stat in
                                    Color.clear
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .contentShape(Rectangle())
                                        .id(stat.id)
                                        .onTapGesture {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                if selectedDate == stat.date {
                                                    selectedDate = nil
                                                } else {
                                                    selectedDate = stat.date
                                                }
                                            }
                                        }
                                }
                            }
                        }
                    }
                    // Automatically scrolls to the most recent month when the sheet opens
                    .onAppear {
                        if let lastID = monthlyStats.last?.id {
                            scrollProxy.scrollTo(lastID, anchor: .trailing)
                        }
                    }
                }
                .sensoryFeedback(.selection, trigger: selectedStat?.id)

                monthDetailCard
            }
        }
        .padding()
        .background(SipTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .animation(.easeInOut(duration: 0.2), value: selectedStat?.id)
    }

    // Dims unselected bars when a specific month is tapped
    private func barColor(for stat: MonthlyVisitStat) -> Color {
        guard let selectedStat else { return SipTheme.espresso }
        return selectedStat.id == stat.id ? SipTheme.espresso : SipTheme.espresso.opacity(0.3)
    }

    // Shows the visit count, average rating, and cafe names for whichever bar is selected
    @ViewBuilder
    private var monthDetailCard: some View {
        if let stat = selectedStat {
            VStack(alignment: .leading, spacing: 8) {
                Text(stat.date.formatted(.dateTime.month(.wide).year()))
                    .font(.headline)
                    .foregroundStyle(SipTheme.espresso)

                if stat.cafeNames.isEmpty {
                    Text("No cafe visits logged this month.")
                        .font(.caption)
                        .foregroundStyle(SipTheme.secondaryText)
                } else {
                    HStack(spacing: 16) {
                        Label("\(stat.count) \(stat.count == 1 ? "visit" : "visits")", systemImage: "cup.and.saucer.fill")
                        Label(String(format: "%.1f avg", stat.averageRating), systemImage: "star.fill")
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(SipTheme.espresso)

                    Text(stat.cafeNames.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(SipTheme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(SipTheme.cardElevated)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .transition(.opacity)
        } else {
            Text("Swipe horizontally to scroll months, or tap a bar for details.")
                .font(.caption)
                .foregroundStyle(SipTheme.secondaryText)
        }
    }
}

struct StatKPIBox: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(SipTheme.secondaryText)
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(SipTheme.espresso)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(SipTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
