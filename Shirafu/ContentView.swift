import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DrinkingSession.startedAt, order: .reverse)
    private var sessions: [DrinkingSession]

    @State private var route: SessionRoute?
    @State private var selectedTab: RootTab = .home

    private var unsettledSessions: [DrinkingSession] {
        sessions.filter { !isSessionFullySettled($0) }
    }

    init() {}

    var body: some View {
        ZStack(alignment: .bottom) {
            currentTabView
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
                createSession: createSession
            )
        case .unsettled:
            UnsettledTabView(
                sessions: unsettledSessions,
                openSession: openFromHome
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
        } catch {
            print("ContentView createSession save error:", error.localizedDescription)
        }
        route = SessionRoute(session: newSession, screen: .nowDrinking)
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

    var body: some View {
        NavigationStack {
            ZStack {
                homeBackgroundGradient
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
                            colors: [Color.white.opacity(0.85), Color.yellow],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 250)

                decorativeDots

                VStack(alignment: .leading, spacing: 10) {
                    Text(homeGreetingText)
                        .font(.headline)
                        .foregroundStyle(Color.white.opacity(0.9))

                    Text("飲み会スタート！")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(.white)
                }
                .padding(28)
            }
        }
        .buttonStyle(.plain)
    }

    private var decorativeDots: some View {
        GeometryReader { geometry in
            ForEach(0..<9, id: \.self) { index in
                Circle()
                    .fill(Color.white.opacity(index.isMultiple(of: 2) ? 0.8 : 0.55))
                    .frame(width: homeDotSize(for: index), height: homeDotSize(for: index))
                    .position(homeDotPosition(for: index, in: geometry.size))
            }
        }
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
                    }
                }
            }
        }
    }
}

private struct UnsettledTabView: View {
    let sessions: [DrinkingSession]
    let openSession: (DrinkingSession) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.09, green: 0.16, blue: 0.31)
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
                .font(.system(size: 26, weight: .bold, design: .rounded))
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

    private var previewTitles: String {
        let pending = session.cards.filter { !$0.isMorningReviewed }
        let source = pending.isEmpty ? session.cards : pending
        let titles = source
            .map { $0.title.isEmpty ? "タイトル" : $0.title }
            .prefix(3)
        return titles.joined(separator: "、")
    }

    var body: some View {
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
                            .font(.system(size: 16, weight: .medium, design: .rounded))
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
                .fill(Color(red: 0.10, green: 0.18, blue: 0.35).opacity(0.98))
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
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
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

    var body: some View {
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

private var homeBackgroundGradient: LinearGradient {
    let hour = Calendar.current.component(.hour, from: .now)

    switch hour {
    case 5..<11:
        return LinearGradient(
            colors: [Color(red: 0.10, green: 0.22, blue: 0.43), Color(red: 0.18, green: 0.38, blue: 0.62)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case 11..<17:
        return LinearGradient(
            colors: [Color(red: 0.11, green: 0.23, blue: 0.44), Color(red: 0.28, green: 0.52, blue: 0.70)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case 17..<21:
        return LinearGradient(
            colors: [Color(red: 0.12, green: 0.18, blue: 0.35), Color(red: 0.32, green: 0.24, blue: 0.46)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    default:
        return LinearGradient(
            colors: [Color(red: 0.08, green: 0.16, blue: 0.32), Color(red: 0.03, green: 0.09, blue: 0.20)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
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

private func homeDotSize(for index: Int) -> CGFloat {
    [10, 6, 5, 8, 5, 7, 6, 10, 5][index]
}

private func homeDotPosition(for index: Int, in size: CGSize) -> CGPoint {
    let positions: [CGPoint] = [
        CGPoint(x: size.width * 0.16, y: size.height * 0.18),
        CGPoint(x: size.width * 0.24, y: size.height * 0.22),
        CGPoint(x: size.width * 0.42, y: size.height * 0.10),
        CGPoint(x: size.width * 0.45, y: size.height * 0.34),
        CGPoint(x: size.width * 0.54, y: size.height * 0.40),
        CGPoint(x: size.width * 0.74, y: size.height * 0.34),
        CGPoint(x: size.width * 0.22, y: size.height * 0.48),
        CGPoint(x: size.width * 0.60, y: size.height * 0.58),
        CGPoint(x: size.width * 0.86, y: size.height * 0.12)
    ]

    return positions[index]
}

#Preview {
    ContentView()
        .modelContainer(for: [DrinkingSession.self, RecordCard.self], inMemory: true)
}
