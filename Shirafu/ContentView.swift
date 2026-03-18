import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DrinkingSession.startedAt, order: .reverse)
    private var sessions: [DrinkingSession]

    @State private var route: SessionRoute?
    @State private var selectedTab: RootTab = .home
    @State private var transitioningSession: DrinkingSession?
    @State private var isRunningStartTransition = false
    @State private var isFloodingScreen = false

    private var unsettledSessions: [DrinkingSession] {
        sessions.filter { !isSessionFullySettled($0) }
    }

    init() {}

    var body: some View {
        ZStack(alignment: .bottom) {
            currentTabView
                .disabled(isRunningStartTransition)

            if transitioningSession != nil {
                BeerLaunchTransitionOverlay(
                    isFloodingScreen: isFloodingScreen
                )
                .ignoresSafeArea()
                .transition(.opacity)
                .zIndex(10)
            }

            RootTabBar(selectedTab: $selectedTab)
        }
        .fullScreenCover(item: $route) { route in
            destinationView(for: route)
        }
    }

    @ViewBuilder
    private var currentTabView: some View {
        switch selectedTab {
        case .home:
            HomeTabView(
                sessions: unsettledSessions,
                openSession: openFromHome,
                createSession: createSession,
                deleteSession: deleteSession,
                isTransitioning: isRunningStartTransition,
                isFloodingScreen: isFloodingScreen
            )
        case .unsettled:
            UnsettledTabView(
                sessions: unsettledSessions,
                openSession: openFromHome,
                deleteSession: deleteSession
            )
        }
    }

    @ViewBuilder
    private func destinationView(for route: SessionRoute) -> some View {
        switch route.screen {
        case .nowDrinking:
            SessionDetailView(
                session: route.session,
                onSelectHome: {
                    selectedTab = .home
                    self.route = nil
                },
                onSelectUnsettled: {
                    selectedTab = .unsettled
                    self.route = nil
                }
            )
        case .morningDashboard:
            MorningDashboardView(
                session: route.session,
                onBack: { self.route = nil },
                onSelectHome: {
                    selectedTab = .home
                    self.route = nil
                },
                onSelectUnsettled: {
                    selectedTab = .unsettled
                    self.route = nil
                },
                onStartOrganizing: {
                    self.route = SessionRoute(session: route.session, screen: .morningOrganize)
                }
            )
        case .morningOrganize:
            MorningOrganizeView(
                session: route.session,
                onBack: {
                    self.route = SessionRoute(session: route.session, screen: .morningDashboard)
                },
                onCompleted: {
                    selectedTab = .unsettled
                    self.route = SessionRoute(session: route.session, screen: .morningDashboard)
                },
                onSelectHome: {
                    selectedTab = .home
                    self.route = nil
                },
                onSelectUnsettled: {
                    selectedTab = .unsettled
                    self.route = nil
                }
            )
        }
    }

    private func createSession() {
        let newSession = DrinkingSession()
        modelContext.insert(newSession)
        do {
            try modelContext.save()
            AppNotificationManager.shared.refreshNotifications(using: modelContext)
        } catch {
            print("ContentView createSession save error:", error.localizedDescription)
        }

        transitioningSession = newSession
        isRunningStartTransition = true
        isFloodingScreen = false

        withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
            selectedTab = .home
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.easeInOut(duration: 0.62)) {
                isFloodingScreen = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) {
            route = SessionRoute(session: newSession, screen: .nowDrinking)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            transitioningSession = nil
            isRunningStartTransition = false
            isFloodingScreen = false
        }
    }

    private func openFromHome(_ session: DrinkingSession) {
        if session.isEnded {
            openMorningDashboard(session)
        } else {
            route = SessionRoute(session: session, screen: .nowDrinking)
        }
    }

    private func openMorningDashboard(_ session: DrinkingSession) {
        route = SessionRoute(session: session, screen: .morningDashboard)
    }

    private func deleteSession(_ session: DrinkingSession) {
        if route?.session.persistentModelID == session.persistentModelID {
            route = nil
        }

        modelContext.delete(session)
        do {
            try modelContext.save()
            AppNotificationManager.shared.refreshNotifications(using: modelContext)
        } catch {
            print("ContentView deleteSession save error:", error.localizedDescription)
        }
    }

    private func isSessionFullySettled(_ session: DrinkingSession) -> Bool {
        let cards = session.cards

        if cards.isEmpty {
            return false
        }

        return cards.allSatisfy { $0.isMorningReviewed && $0.isSettled }
    }
}

private enum RootTab {
    case home
    case unsettled
}

private struct SessionRoute: Identifiable {
    enum Screen {
        case nowDrinking
        case morningDashboard
        case morningOrganize
    }

    let id = UUID()
    let session: DrinkingSession
    let screen: Screen
}

private struct HomeTabView: View {
    let sessions: [DrinkingSession]
    let openSession: (DrinkingSession) -> Void
    let createSession: () -> Void
    let deleteSession: (DrinkingSession) -> Void
    let isTransitioning: Bool
    let isFloodingScreen: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                DynamicTimeBackground()
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        startCard
                        unsettledSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 120)
                }
            }
            .navigationTitle("ホーム")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var startCard: some View {
        Button(action: createSession) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 1.00, green: 0.96, blue: 0.84), Color(red: 1.00, green: 0.80, blue: 0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 250)
                    .opacity(isFloodingScreen ? 0.0 : 1.0)
                    .blur(radius: isFloodingScreen ? 14 : 0)
                    .scaleEffect(isFloodingScreen ? 1.03 : 1.0)

                BeerFoamOverlay()
                    .opacity(isFloodingScreen ? 0.0 : 1.0)
                    .blur(radius: isFloodingScreen ? 10 : 0)

                VStack(alignment: .leading, spacing: 10) {
                    Text(homeGreetingText)
                        .font(.headline)
                        .foregroundStyle(Color.white.opacity(0.9))

                    Text("飲み会スタート！")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(.white)
                }
                .padding(28)
                .opacity(isFloodingScreen ? 0.0 : 1.0)
                .blur(radius: isFloodingScreen ? 12 : 0)
            }
        }
        .buttonStyle(.plain)
    }

    private var unsettledSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("未清算リスト")
                .font(.headline)
                .foregroundStyle(.white)

            if sessions.isEmpty {
                SessionEmptyStateCard(
                    title: "未清算の飲み会はありません",
                    message: "上のカードを押すと新しい記録を開始できます。"
                )
            } else {
                ForEach(sessions) { session in
                    SessionSummaryCard(session: session) {
                        openSession(session)
                    } onDelete: {
                        deleteSession(session)
                    }
                }
            }
        }
    }
}

private struct UnsettledTabView: View {
    let sessions: [DrinkingSession]
    let openSession: (DrinkingSession) -> Void
    let deleteSession: (DrinkingSession) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                DynamicTimeBackground()
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        topSummary

                        if sessions.isEmpty {
                            SessionEmptyStateCard(
                                title: "未清算のデータはありません",
                                message: "ホームから新しい飲み会を開始すると、ここに一覧表示されます。"
                            )
                        } else {
                            ForEach(sessions) { session in
                                MorningListCard(session: session) {
                                    openSession(session)
                                } onDelete: {
                                    deleteSession(session)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 120)
                }
            }
            .navigationTitle("未清算")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var topSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("朝の整理待ち")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)

            Text("\(sessions.count)件のセッションを整理できます")
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.78))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.12))
        )
    }
}

private struct MorningListCard: View {
    let session: DrinkingSession
    let action: () -> Void
    let onDelete: () -> Void

    private var previewTitles: String {
        let pending = session.cards.filter { !$0.isMorningReviewed }
        let source = pending.isEmpty ? session.cards : pending
        let titles = source
            .map { $0.title.isEmpty ? "タイトル" : $0.title }
            .prefix(3)
        return titles.joined(separator: "、")
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: action) {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(session.startedAt.formatted(.dateTime.month().day().weekday(.abbreviated)))
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(.black)

                        if previewTitles.isEmpty {
                            HStack(spacing: 14) {
                                ProgressView(value: sessionProgressValue(session))
                                    .tint(.yellow)
                                    .frame(width: 140)

                                Image(systemName: "play.circle")
                                    .font(.system(size: 28))
                                    .foregroundStyle(.black)
                            }
                        } else {
                            Text(previewTitles)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color.black.opacity(0.25))
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.55))
                        .frame(width: 96, height: 96)
                        .overlay {
                            if let image = session.cards.compactMap({ $0.photoData }).compactMap({ UIImage(data: $0) }).first {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 96, height: 96)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            } else {
                                Image(systemName: "photo")
                                    .font(.system(size: 26))
                                    .foregroundStyle(.black.opacity(0.8))
                            }
                        }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.68))
                )
            }
            .buttonStyle(.plain)

            Menu {
                Button("削除", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 24))
                    .foregroundStyle(.black.opacity(0.82))
                    .padding(12)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct RootTabBar: View {
    @Binding var selectedTab: RootTab

    var body: some View {
        HStack {
            Spacer()
            tabButton(tab: .home, systemName: "house", title: "ホーム")
            Spacer()
            tabButton(tab: .unsettled, systemName: "list.bullet", title: "未清算")
            Spacer()
        }
        .padding(.top, 12)
        .padding(.bottom, 24)
        .background(
            Rectangle()
                .fill(currentTimePalette().tabBar.opacity(0.92))
                .overlay(alignment: .top) {
                    Divider()
                        .overlay(Color.white.opacity(0.12))
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabButton(tab: RootTab, systemName: String, title: String) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemName)
                    .font(.system(size: 24, weight: .medium))

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(selectedTab == tab ? .yellow : Color.white.opacity(0.8))
            .frame(minWidth: 64)
        }
        .buttonStyle(.plain)
    }
}

private struct SessionSummaryCard: View {
    let session: DrinkingSession
    let action: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: action) {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(session.startedAt.formatted(.dateTime.month().day().weekday(.abbreviated)))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)

                        ProgressView(value: sessionProgressValue(session))
                            .tint(.yellow)
                            .background(Color.white.opacity(0.25))

                        Text(sessionStatusText(session))
                            .font(.footnote)
                            .foregroundStyle(Color.white.opacity(0.8))
                    }

                    Spacer()

                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 86, height: 86)
                        .overlay {
                            if let image = session.cards.compactMap({ $0.photoData }).compactMap({ UIImage(data: $0) }).first {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 86, height: 86)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            } else {
                                Image(systemName: "photo")
                                    .font(.title2)
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                        }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white.opacity(0.22))
                )
            }
            .buttonStyle(.plain)

            Menu {
                Button("削除", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 24))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(12)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct SessionEmptyStateCard: View {
    let title: String
    let message: String

    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Color.white.opacity(0.16))
            .frame(height: 130)
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)

                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.8))
                }
                .padding(20)
            }
    }
}

private var homeGreetingText: String {
    let hour = Calendar.current.component(.hour, from: .now)

    switch hour {
    case 5..<11:
        return "朝の整理前に、まずは夜の記録を始めましょう"
    case 11..<17:
        return "今日の予定に向けて、すぐ記録できる状態です"
    case 17..<24:
        return "今夜の貸し借りをその場で残しましょう"
    default:
        return "深夜でも、忘れる前にさっと記録できます"
    }
}

private func sessionProgressValue(_ session: DrinkingSession) -> Double {
    if session.isSettlementCompleted {
        return 1.0
    }

    if session.isEnded {
        return 0.7
    }

    return 0.35
}

private func sessionStatusText(_ session: DrinkingSession) -> String {
    if session.isSettlementCompleted {
        return "精算完了"
    }

    if session.isEnded {
        return "朝の整理待ち"
    }

    return "夜の記録中"
}

enum TimeThemePhase {
    case night
    case dawn
    case day
}

struct TimeThemePalette {
    let phase: TimeThemePhase
    let top: Color
    let bottom: Color
    let glowA: Color
    let glowB: Color
    let chrome: Color
    let tabBar: Color
}

func currentTimePalette(date: Date = .now) -> TimeThemePalette {
    let hour = Calendar.current.component(.hour, from: date)

    if hour >= 5 && hour < 7 {
        return TimeThemePalette(
            phase: .dawn,
            top: Color(red: 0.54, green: 0.68, blue: 0.95),
            bottom: Color(red: 0.95, green: 0.73, blue: 0.52),
            glowA: Color(red: 1.00, green: 0.84, blue: 0.67).opacity(0.42),
            glowB: Color(red: 0.67, green: 0.82, blue: 1.00).opacity(0.38),
            chrome: Color(red: 0.30, green: 0.40, blue: 0.62),
            tabBar: Color(red: 0.86, green: 0.65, blue: 0.50)
        )
    }

    if hour >= 7 && hour < 18 {
        return TimeThemePalette(
            phase: .day,
            top: Color(red: 0.63, green: 0.82, blue: 1.00),
            bottom: Color(red: 0.72, green: 0.90, blue: 1.00),
            glowA: Color.white.opacity(0.30),
            glowB: Color(red: 0.60, green: 0.86, blue: 1.00).opacity(0.30),
            chrome: Color(red: 0.34, green: 0.54, blue: 0.78),
            tabBar: Color(red: 0.45, green: 0.66, blue: 0.86)
        )
    }

    return TimeThemePalette(
        phase: .night,
        top: Color(red: 0.08, green: 0.16, blue: 0.32),
        bottom: Color(red: 0.03, green: 0.09, blue: 0.20),
        glowA: Color(red: 0.27, green: 0.45, blue: 0.72).opacity(0.28),
        glowB: Color(red: 0.50, green: 0.28, blue: 0.62).opacity(0.20),
        chrome: Color(red: 0.10, green: 0.18, blue: 0.35),
        tabBar: Color(red: 0.10, green: 0.18, blue: 0.35)
    )
}

struct DynamicTimeBackground: View {
    var body: some View {
        if isRunningInXcodePreview {
            let palette = currentTimePalette()
            LinearGradient(
                colors: [palette.top, palette.bottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            TimelineView(.animation) { context in
                let palette = currentTimePalette(date: context.date)
                let t = context.date.timeIntervalSinceReferenceDate

                ZStack {
                    LinearGradient(
                        colors: [palette.top, palette.bottom],
                        startPoint: UnitPoint(x: 0.12 + 0.10 * sin(t / 20), y: 0.0),
                        endPoint: UnitPoint(x: 0.88 + 0.10 * cos(t / 22), y: 1.0)
                    )

                    RadialGradient(
                        colors: [palette.glowA, .clear],
                        center: UnitPoint(x: 0.20 + 0.20 * sin(t / 14), y: 0.16 + 0.06 * cos(t / 13)),
                        startRadius: 30,
                        endRadius: 360
                    )
                    .blendMode(.screen)

                    RadialGradient(
                        colors: [palette.glowB, .clear],
                        center: UnitPoint(x: 0.82 + 0.14 * cos(t / 17), y: 0.68 + 0.08 * sin(t / 11)),
                        startRadius: 24,
                        endRadius: 420
                    )
                    .blendMode(.screen)
                }
            }
        }
    }
}

private struct BeerFoamOverlay: View {
    private let xPositions: [CGFloat] = [0.13, 0.24, 0.36, 0.49, 0.62, 0.76, 0.18, 0.31, 0.43, 0.57, 0.69, 0.82]
    private let bubbleSizes: [CGFloat] = [10, 7, 8, 6, 10, 7, 5, 8, 6, 9, 6, 8]

    var body: some View {
        if isRunningInXcodePreview {
            GeometryReader { geometry in
                ZStack {
                    ForEach(xPositions.indices, id: \.self) { index in
                        Circle()
                            .fill(Color.white.opacity(0.65))
                            .frame(width: bubbleSizes[index], height: bubbleSizes[index])
                            .position(
                                x: geometry.size.width * xPositions[index],
                                y: geometry.size.height * (0.22 + CGFloat(index % 5) * 0.08)
                            )
                    }
                }
            }
        } else {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate

                GeometryReader { geometry in
                    ZStack {
                        ForEach(xPositions.indices, id: \.self) { index in
                            let rise = bubbleProgress(index: index, time: t)
                            let y = geometry.size.height - rise * (geometry.size.height * 0.78) - 10
                            let wobble = sin(t * 1.7 + Double(index) * 0.9) * 7

                            Circle()
                                .fill(Color.white.opacity(0.65))
                                .frame(width: bubbleSizes[index], height: bubbleSizes[index])
                                .position(
                                    x: geometry.size.width * xPositions[index] + CGFloat(wobble),
                                    y: y
                                )
                        }
                    }
                }
            }
        }
    }

    private func bubbleProgress(index: Int, time: TimeInterval) -> CGFloat {
        let speed = 0.08 + Double(index % 5) * 0.015
        let phase = Double(index) * 0.11
        let value = (time * speed + phase).truncatingRemainder(dividingBy: 1.0)
        return CGFloat(value)
    }
}

private struct BeerLaunchTransitionOverlay: View {
    let isFloodingScreen: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(isFloodingScreen ? 0.12 : 0.0)

            BeerLiquidFillShape(fillLevel: isFloodingScreen ? 1.08 : 0.0, waveOffset: isFloodingScreen ? 0.95 : 0.18)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.00, green: 0.77, blue: 0.18),
                            Color(red: 0.93, green: 0.57, blue: 0.08)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea()

            BeerTransitionBubbleField(isFloodingScreen: isFloodingScreen)
                .ignoresSafeArea()
        }
    }
}

private struct BeerTransitionBubbleField: View {
    let isFloodingScreen: Bool

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                ZStack {
                    ForEach(0..<18, id: \.self) { index in
                        let progress = ((t * 0.12) + Double(index) * 0.07).truncatingRemainder(dividingBy: 1.0)
                        let baseY = proxy.size.height - CGFloat(progress) * proxy.size.height * (isFloodingScreen ? 1.0 : 0.45)
                        let x = proxy.size.width * [0.10, 0.18, 0.26, 0.34, 0.43, 0.51, 0.60, 0.68, 0.76, 0.84][index % 10]
                        Circle()
                            .fill(Color.white.opacity(isFloodingScreen ? 0.35 : 0.18))
                            .frame(width: CGFloat(6 + (index % 5) * 3), height: CGFloat(6 + (index % 5) * 3))
                            .position(x: x + CGFloat(sin(t * 1.2 + Double(index)) * 10), y: baseY)
                    }
                }
            }
        }
    }
}

private struct BeerLiquidFillShape: Shape {
    var fillLevel: CGFloat
    var waveOffset: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(fillLevel, waveOffset) }
        set {
            fillLevel = newValue.first
            waveOffset = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let clampedFill = max(0, min(fillLevel, 1.15))
        let liquidTop = rect.maxY - rect.height * clampedFill
        let amplitude = rect.height * 0.024

        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: liquidTop))

        for step in stride(from: 0.0, through: rect.width, by: 8.0) {
            let x = rect.minX + step
            let relative = step / rect.width
            let y = liquidTop + sin((relative * .pi * 2.0) + (.pi * 2.0 * waveOffset)) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private var isRunningInXcodePreview: Bool {
    ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
}

#Preview {
    ContentView()
        .modelContainer(for: [DrinkingSession.self, RecordCard.self], inMemory: true)
}
