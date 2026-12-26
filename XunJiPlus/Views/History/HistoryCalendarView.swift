import SwiftUI

enum HistoryCalendarMode: String, CaseIterable, Identifiable {
    case workout = "训练"
    case body = "体重&体脂"
    case diet = "饮食"

    var id: String { rawValue }
}

private struct CalendarCellItem: Identifiable {
    let id = UUID()
    let date: Date
    let dayNumber: Int
    let isCurrentMonth: Bool
}

/// 1:1 Replica of XunJi's Full-Month "历史" Calendar Screen:
/// - Top: "< 2026 / 12月 >" month switcher + green "报表" & gray "设置" icon buttons
/// - Right-aligned segmented pill: 训练 | 体重&体脂 | 饮食
/// - Monday-first 7-column airy full-screen calendar
/// - Today highlighted in solid XunJi Blue circle
/// - Trained days display stacked Blue Volume Badge + Black Split Tag Badge
/// - Tapping any trained day opens full workout log with 1-tap "再次开练"
struct HistoryCalendarView: View {
    @EnvironmentObject var store: AppStore

    @State private var displayedMonth: Date = Date()
    @State private var mode: HistoryCalendarMode = .workout
    @State private var selectedSessionDay: Date? = nil

    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2 // Monday first (exact screenshot match!)
        return c
    }()

    private var yearString: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy"
        return f.string(from: displayedMonth)
    }

    private var monthString: String {
        let f = DateFormatter()
        f.dateFormat = "M月"
        return f.string(from: displayedMonth)
    }

    private var monthGridItems: [CalendarCellItem] {
        guard let monthInterval = cal.dateInterval(of: .month, for: displayedMonth) else { return [] }
        let firstDay = monthInterval.start
        let daysInMonth = cal.range(of: .day, in: .month, for: displayedMonth)?.count ?? 30

        // Monday = 0, Tuesday = 1, ..., Sunday = 6
        let weekday = cal.component(.weekday, from: firstDay)
        let leadingCount = (weekday + 5) % 7

        var items: [CalendarCellItem] = []

        // Leading previous-month days
        for offset in stride(from: leadingCount, to: 0, by: -1) {
            if let d = cal.date(byAdding: .day, value: -offset, to: firstDay) {
                items.append(CalendarCellItem(
                    date: d,
                    dayNumber: cal.component(.day, from: d),
                    isCurrentMonth: false
                ))
            }
        }

        // Current month days
        for day in 0..<daysInMonth {
            if let d = cal.date(byAdding: .day, value: day, to: firstDay) {
                items.append(CalendarCellItem(
                    date: d,
                    dayNumber: day + 1,
                    isCurrentMonth: true
                ))
            }
        }

        // Trailing next-month days to fill complete 5 or 6 weeks
        let remainder = items.count % 7
        let trailingCount = remainder == 0 ? 0 : (7 - remainder)
        if let lastDay = items.last?.date {
            for step in 1...max(trailingCount, 1) where trailingCount > 0 {
                if let d = cal.date(byAdding: .day, value: step, to: lastDay) {
                    items.append(CalendarCellItem(
                        date: d,
                        dayNumber: cal.component(.day, from: d),
                        isCurrentMonth: false
                    ))
                }
            }
        }

        return items
    }

    var body: some View {
        ZStack {
            AppTheme.card.ignoresSafeArea()

            VStack(spacing: 0) {
                topNavigationHeader
                    .padding(.horizontal, 18)
                    .padding(.top, 8)

                modeSwitcherRow
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 16)

                weekdayHeaderRow
                    .padding(.horizontal, 8)
                    .padding(.bottom, 10)

                Divider().opacity(0.35)

                ScrollView(showsIndicators: false) {
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(monthGridItems) { item in
                            calendarCell(item)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 14)
                    .padding(.bottom, 112)
                }
            }
        }
        .sheet(isPresented: Binding(
            get: { selectedSessionDay != nil },
            set: { if !$0 { selectedSessionDay = nil } }
        )) {
            if let day = selectedSessionDay {
                DayHistoryDetailSheet(date: day)
                    .environmentObject(store)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Top Header: "< 2026 / 12月 >" + "报表" & "设置"
    private var topNavigationHeader: some View {
        HStack(alignment: .center) {
            HStack(spacing: 18) {
                Button {
                    shiftMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(AppTheme.textSecondary)
                }

                VStack(spacing: 1) {
                    Text(yearString)
                        .font(.system(size: 12, weight: .regular).monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(monthString)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                }

                Button {
                    shiftMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Spacer()

            HStack(spacing: 18) {
                Button {
                    store.selectedTab = 1
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.32, green: 0.78, blue: 0.36).opacity(0.14))
                                .frame(width: 34, height: 34)
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(
                                    RoundedRectangle(cornerRadius: 5)
                                        .fill(Color(red: 0.32, green: 0.78, blue: 0.36))
                                )
                        }
                        Text("报表")
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .buttonStyle(.plain)

                Button {
                    store.isSettingsPresented = true
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(Color.primary.opacity(0.06))
                                .frame(width: 34, height: 34)
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(AppTheme.textPrimary.opacity(0.68))
                        }
                        Text("设置")
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Right-Aligned Segmented Pill ("训练 | 体重&体脂 | 饮食")
    private var modeSwitcherRow: some View {
        HStack {
            Spacer()
            HStack(spacing: 2) {
                ForEach(HistoryCalendarMode.allCases) { item in
                    let active = mode == item
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            mode = item
                        }
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 12.5, weight: active ? .semibold : .regular))
                            .foregroundStyle(active ? .white : AppTheme.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(active ? AppTheme.accentBright : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(Color.primary.opacity(0.055)))
        }
    }

    // MARK: - Monday-First Weekday Row
    private var weekdayHeaderRow: some View {
        HStack(spacing: 4) {
            ForEach(weekdays, id: \.self) { day in
                Text(day)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Exact XunJi Calendar Cell (Blue Volume + Black Split Tag)
    private func calendarCell(_ item: CalendarCellItem) -> some View {
        let isToday = cal.isDateInToday(item.date)
        let daySessions = store.sessions(onDay: item.date)
        let primarySession = daySessions.first
        let metric = store.bodyMetric(onDay: item.date)
        let dietCal = store.caloriesSummary(onDay: item.date)

        return Button {
            if !daySessions.isEmpty || metric != nil {
                selectedSessionDay = item.date
            }
        } label: {
            VStack(spacing: 4) {
                // Date Number (Today = Solid Blue Circle)
                Text("\(item.dayNumber)")
                    .font(.system(size: 15, weight: isToday ? .semibold : .regular).monospacedDigit())
                    .foregroundStyle(
                        isToday ? .white :
                        (item.isCurrentMonth ? AppTheme.textPrimary : AppTheme.textTertiary.opacity(0.55))
                    )
                    .frame(width: 28, height: 28)
                    .background(
                        Circle().fill(isToday ? AppTheme.accentBright : Color.clear)
                    )

                // Dual Stacked Micro-Badges
                switch mode {
                case .workout:
                    if let session = primarySession {
                        VStack(spacing: 2.5) {
                            badgePill(
                                text: session.formattedCalendarVolume,
                                bg: item.isCurrentMonth ? AppTheme.accentBright : AppTheme.accentBright.opacity(0.45)
                            )
                            badgePill(
                                text: session.calendarBadgeLabel,
                                bg: item.isCurrentMonth ? Color(red: 0.06, green: 0.07, blue: 0.09) : Color.gray.opacity(0.55)
                            )
                        }
                    } else {
                        Spacer().frame(height: 32)
                    }

                case .body:
                    if let metric {
                        VStack(spacing: 2.5) {
                            badgePill(
                                text: String(format: "%.1fkg", metric.weightKg),
                                bg: item.isCurrentMonth ? AppTheme.accentBright : AppTheme.accentBright.opacity(0.45)
                            )
                            if let fat = metric.bodyFatPercent {
                                badgePill(
                                    text: String(format: "%.1f%%", fat),
                                    bg: item.isCurrentMonth ? Color(red: 0.06, green: 0.07, blue: 0.09) : Color.gray.opacity(0.55)
                                )
                            }
                        }
                    } else {
                        Spacer().frame(height: 32)
                    }

                case .diet:
                    if let calVal = dietCal {
                        VStack(spacing: 2.5) {
                            badgePill(
                                text: "\(calVal)卡",
                                bg: item.isCurrentMonth ? AppTheme.macroProtein : AppTheme.macroProtein.opacity(0.45)
                            )
                            badgePill(
                                text: "达标",
                                bg: item.isCurrentMonth ? Color(red: 0.06, green: 0.07, blue: 0.09) : Color.gray.opacity(0.55)
                            )
                        }
                    } else {
                        Spacer().frame(height: 32)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .top)
        }
        .buttonStyle(.plain)
    }

    private func badgePill(text: String, bg: Color) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 2.5)
            .padding(.horizontal, 2)
            .background(RoundedRectangle(cornerRadius: 3.5, style: .continuous).fill(bg))
    }

    private func shiftMonth(by delta: Int) {
        if let next = cal.date(byAdding: .month, value: delta, to: displayedMonth) {
            withAnimation(.easeInOut(duration: 0.18)) {
                displayedMonth = next
            }
        }
    }
}

/// Interactive Workout Detail Sheet popped when tapping any trained date in the XunJi calendar.
struct DayHistoryDetailSheet: View {
    @EnvironmentObject var store: AppStore
    let date: Date
    @Environment(\.dismiss) private var dismiss

    private let df: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日 · EEEE"
        return f
    }()

    var body: some View {
        let sessions = store.sessions(onDay: date)
        let metric = store.bodyMetric(onDay: date)

        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        if let metric {
                            HStack {
                                Label("当日体测", systemImage: "scalemass")
                                    .font(.subheadline.bold())
                                Spacer()
                                Text("体重 \(String(format: "%.1f", metric.weightKg))kg · 睡眠 \(String(format: "%.1f", metric.sleepHours))h")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            .glassCard(cornerRadius: 16, padding: 14)
                        }

                        if sessions.isEmpty {
                            Text("这一天暂无力量训练记录。")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                                .padding(.top, 30)
                        } else {
                            ForEach(sessions) { session in
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(session.title)
                                                .font(.headline)
                                                .foregroundStyle(AppTheme.textPrimary)
                                            Text("\(session.sets.count) 组 · 耗时 \(session.durationMinutes) 分钟")
                                                .font(.caption)
                                                .foregroundStyle(AppTheme.textSecondary)
                                        }
                                        Spacer()
                                        Text("\(session.formattedCalendarVolume) kg")
                                            .font(.title3.bold().monospacedDigit())
                                            .foregroundStyle(AppTheme.accentBright)
                                    }

                                    Divider().opacity(0.35)

                                    let exNames = Array(NSOrderedSet(array: session.sets.map(\.exerciseName))).compactMap { $0 as? String }
                                    ForEach(exNames, id: \.self) { ex in
                                        let exSets = session.sets.filter { $0.exerciseName == ex }
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(ex)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(AppTheme.textPrimary)
                                            ForEach(Array(exSets.enumerated()), id: \.element.id) { idx, s in
                                                HStack {
                                                    Text("第 \(idx + 1) 组")
                                                        .font(.caption2)
                                                        .foregroundStyle(AppTheme.textTertiary)
                                                    Spacer()
                                                    Text("\(String(format: "%.1f", s.weightKg).replacingOccurrences(of: ".0", with: "")) kg × \(s.reps) 次  (RPE \(String(format: "%.1f", s.rpe)))")
                                                        .font(.caption.monospacedDigit())
                                                        .foregroundStyle(AppTheme.textSecondary)
                                                }
                                            }
                                        }
                                    }

                                    if !session.aiSummary.isEmpty {
                                        Text("AI 总结：\(session.aiSummary)")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.accent)
                                            .padding(10)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.accent.opacity(0.08)))
                                    }

                                    Button {
                                        dismiss()
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                            store.repeatHistoricalSession(session)
                                        }
                                    } label: {
                                        Label("照此计划再次开练", systemImage: "arrow.counterclockwise")
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.accentBright))
                                    }
                                }
                                .glassCard(cornerRadius: 18, padding: 16)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle(df.string(from: date))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
