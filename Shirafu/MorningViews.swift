import SwiftUI
import SwiftData
import UIKit

struct MorningDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: DrinkingSession
    let onBack: () -> Void
    let onSelectHome: () -> Void
    let onSelectUnsettled: () -> Void
    let onStartOrganizing: () -> Void
    @State private var selectedCard: RecordCard?
    @State private var menuCard: RecordCard?
    @State private var showSettlementCelebration = false

    private var reviewedCards: [RecordCard] {
        session.cards.filter(\.isMorningReviewed)
    }

    private var pendingCards: [RecordCard] {
        session.cards.filter { !$0.isMorningReviewed }
    }

    private var unsettledReviewedCards: [RecordCard] {
        reviewedCards.filter { !$0.isSettled }
    }

    private var settledReviewedCards: [RecordCard] {
        reviewedCards.filter(\.isSettled)
    }

    private var collectCards: [RecordCard] {
        unsettledReviewedCards.filter { $0.settlementDirection == .collect }
    }

    private var payCards: [RecordCard] {
        unsettledReviewedCards.filter { $0.settlementDirection == .pay }
    }

    private var totalCollectAmount: Int {
        collectCards.reduce(0) { $0 + $1.settlementAmount }
    }

    private var totalPayAmount: Int {
        payCards.reduce(0) { $0 + $1.settlementAmount }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            morningBackground
                .ignoresSafeArea()

            if showSettlementCelebration {
                SettlementCelebrationOverlay()
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(20)
            }

            VStack(spacing: 0) {
                header(title: "\(sessionDateText(session))のダッシュボード", onBack: onBack)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        if !pendingCards.isEmpty {
                            Button(action: onStartOrganizing) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("整理しよう！")
                                            .font(.system(size: 26, weight: .bold))
                                            .foregroundStyle(.black)

                                        Text("未整理 \(pendingCards.count)件")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(Color.black.opacity(0.55))
                                    }

                                    Spacer()

                                    Image(systemName: "play.circle.fill")
                                        .font(.system(size: 34))
                                        .foregroundStyle(.black)
                                }
                                .padding(20)
                                .background(
                                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                                        .fill(Color.white.opacity(0.75))
                                )
                            }
                            .buttonStyle(.plain)

                            settlementSection(title: "未整理カード", cards: pendingCards, allowsStatusBadge: false, settledSection: false)
                        }

                        if reviewedCards.isEmpty {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.white.opacity(0.55))
                                .frame(height: 180)
                                .overlay {
                                    VStack(spacing: 10) {
                                        Text("まだ整理されたカードはありません")
                                            .font(.headline)
                                            .foregroundStyle(.black)
                                        Text("先に「整理しよう！」から仕分けを進めます。")
                                            .font(.subheadline)
                                            .foregroundStyle(Color.black.opacity(0.5))
                                    }
                                }
                        } else {
                            summaryRow

                            if !collectCards.isEmpty {
                                settlementSection(title: "回収リスト", cards: collectCards, allowsStatusBadge: true, settledSection: false)
                            }

                            if !payCards.isEmpty {
                                settlementSection(title: "支払いリスト", cards: payCards, allowsStatusBadge: true, settledSection: false)
                            }

                            if !settledReviewedCards.isEmpty {
                                settlementSection(title: "精算済み", cards: settledReviewedCards, allowsStatusBadge: true, settledSection: true)
                            }
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.top, 40)
                    .padding(.bottom, 120)
                }
            }

            SharedBottomBar(onSelectHome: onSelectHome, onSelectUnsettled: onSelectUnsettled, selected: .unsettled)
        }
        .onDisappear {
            do {
                try session.modelContext?.save()
            } catch {
                print("MorningDashboardView save error:", error.localizedDescription)
            }
        }
        .onAppear {
            syncSettlementCompletedState(triggerCelebration: false)
        }
        .sheet(item: $selectedCard) { card in
            RecordCardEditorView(
                session: card.session ?? session,
                editingCard: card,
                onSave: { updatedCard in
                    recalculateSettlement(for: updatedCard)
                    syncSettlementCompletedState(triggerCelebration: false)
                }
            )
        }
        .confirmationDialog(
            "カード操作",
            isPresented: Binding(
                get: { menuCard != nil },
                set: { isPresented in
                    if !isPresented {
                        menuCard = nil
                    }
                }
            ),
            titleVisibility: .visible
        ) {
            if let card = menuCard {
                Button("編集") {
                    selectedCard = card
                    menuCard = nil
                }
                Button("削除", role: .destructive) {
                    modelContext.delete(card)
                    do {
                        try modelContext.save()
                        AppNotificationManager.shared.refreshNotifications(using: modelContext)
                    } catch {
                        print("MorningDashboardView delete save error:", error.localizedDescription)
                    }
                    syncSettlementCompletedState(triggerCelebration: false)
                    menuCard = nil
                }
                Button("キャンセル", role: .cancel) {
                    menuCard = nil
                }
            }
        }
    }

    private var summaryRow: some View {
        HStack(spacing: 14) {
            totalCard(title: "回収合計", amount: totalCollectAmount, color: .green)
            totalCard(title: "支払い合計", amount: totalPayAmount, color: .red)
        }
    }

    private func totalCard(title: String, amount: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(color, in: Capsule())

            Text(yenDisplay(amount))
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.black)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.7))
        )
    }

    private func settlementSection(title: String, cards: [RecordCard], allowsStatusBadge: Bool, settledSection: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)

            ForEach(cards, id: \.persistentModelID) { card in
                ReviewedSettlementCard(
                    card: card,
                    showsStatusBadge: allowsStatusBadge,
                    settledSection: settledSection,
                    onSettle: {
                        card.isSettled = true
                        do {
                            try modelContext.save()
                            AppNotificationManager.shared.refreshNotifications(using: modelContext)
                        } catch {
                            print("MorningDashboardView settle button save error:", error.localizedDescription)
                        }
                        syncSettlementCompletedState()
                    },
                    onTap: { selectedCard = card },
                    onMenuTap: { menuCard = card }
                )
                .buttonStyle(.plain)
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    if !settledSection && allowsStatusBadge {
                        Button {
                            card.isSettled = true
                            do {
                                try modelContext.save()
                                AppNotificationManager.shared.refreshNotifications(using: modelContext)
                            } catch {
                                print("MorningDashboardView settled leading save error:", error.localizedDescription)
                            }
                            syncSettlementCompletedState()
                        } label: {
                            Label("精算済み", systemImage: "checkmark.circle.fill")
                        }
                        .tint(.green)
                    }
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    if settledSection {
                        Button {
                            card.isSettled = false
                            do {
                                try modelContext.save()
                                AppNotificationManager.shared.refreshNotifications(using: modelContext)
                            } catch {
                                print("MorningDashboardView unsettled save error:", error.localizedDescription)
                            }
                            syncSettlementCompletedState(triggerCelebration: false)
                        } label: {
                            Label("未精算へ戻す", systemImage: "arrow.uturn.left.circle")
                        }
                        .tint(.orange)
                    } else if allowsStatusBadge {
                        Button {
                            card.isSettled = true
                            do {
                                try modelContext.save()
                                AppNotificationManager.shared.refreshNotifications(using: modelContext)
                            } catch {
                                print("MorningDashboardView settled save error:", error.localizedDescription)
                            }
                            syncSettlementCompletedState()
                        } label: {
                            Label("精算済み", systemImage: "checkmark.circle.fill")
                        }
                        .tint(.yellow)
                    }
                }
            }
        }
    }

    private func recalculateSettlement(for card: RecordCard) {
        let amount = max(card.amount, 0)
        let ownShare: Int

        if card.isSplitEvenly {
            ownShare = max(amount / max(card.participantCount, 1), 0)
        } else {
            ownShare = min(max(card.customShareAmount, 0), amount)
        }

        let direction = card.settlementDirection
        card.settlementAmount = direction == .collect ? max(amount - ownShare, 0) : ownShare
        card.counterpartyName = card.memo.isEmpty ? card.title : card.memo
        do {
            try card.modelContext?.save()
        } catch {
            print("MorningDashboardView recalculate save error:", error.localizedDescription)
        }
    }

    private func syncSettlementCompletedState(triggerCelebration: Bool = true) {
        let wasCompleted = session.isSettlementCompleted
        let isCompleted = !session.cards.isEmpty && session.cards.allSatisfy { $0.isMorningReviewed && $0.isSettled }
        session.isSettlementCompleted = isCompleted
        let allReviewed = !session.cards.isEmpty && session.cards.allSatisfy(\.isMorningReviewed)
        session.organizedCompletedAt = allReviewed ? (session.organizedCompletedAt ?? .now) : nil

        do {
            try session.modelContext?.save()
            if let modelContext = session.modelContext {
                AppNotificationManager.shared.refreshNotifications(using: modelContext)
            }
        } catch {
            print("MorningDashboardView completion sync save error:", error.localizedDescription)
        }

        guard triggerCelebration, !wasCompleted, isCompleted else { return }

        withAnimation(.easeOut(duration: 0.18)) {
            showSettlementCelebration = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            withAnimation(.easeInOut(duration: 0.3)) {
                showSettlementCelebration = false
            }
        }
    }
}

struct MorningOrganizeView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: DrinkingSession
    let onBack: () -> Void
    let onCompleted: () -> Void
    let onSelectHome: () -> Void
    let onSelectUnsettled: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var title = ""
    @State private var memo = ""
    @State private var amountText = ""
    @State private var participantCount = 2
    @State private var isManualInputMode = false
    @State private var customShareText = ""

    private var pendingCards: [RecordCard] {
        session.cards.filter { !$0.isMorningReviewed }
    }

    private var currentCard: RecordCard? {
        pendingCards.first
    }

    private var nextCards: [RecordCard] {
        Array(pendingCards.dropFirst().prefix(2))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            morningBackground
                .ignoresSafeArea()

            swipeOverlay
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header(title: "\(sessionDateText(session))の整理", onBack: onBack)

                Spacer(minLength: 0)

                ZStack {
                    ForEach(Array(nextCards.enumerated()), id: \.element.persistentModelID) { index, card in
                        organizeCard(card: card, isEditing: false)
                            .scaleEffect(index == 0 ? 0.95 : 0.9)
                            .offset(y: CGFloat(index + 1) * 18)
                            .opacity(0.45 - Double(index) * 0.1)
                    }

                    if let currentCard {
                        organizeCard(card: currentCard, isEditing: true)
                            .offset(dragOffset)
                            .rotationEffect(.degrees(Double(dragOffset.width / 18)))
                            .gesture(cardDragGesture(for: currentCard))
                    } else {
                        completedCard
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 110)

                Spacer(minLength: 0)
            }

            SharedBottomBar(onSelectHome: onSelectHome, onSelectUnsettled: onSelectUnsettled, selected: .unsettled)
        }
        .task(id: currentCard?.persistentModelID) {
            loadCurrentCard()
        }
        .onDisappear {
            do {
                try modelContext.save()
            } catch {
                print("MorningOrganizeView save error:", error.localizedDescription)
            }
        }
    }

    private var swipeOverlay: some View {
        ZStack {
            Color.red.opacity(leftOverlayOpacity)
            Color.green.opacity(rightOverlayOpacity)
        }
    }

    private var leftOverlayOpacity: Double {
        let normalized = min(max(-dragOffset.width / 180, 0), 1)
        return Double(normalized) * 0.45
    }

    private var rightOverlayOpacity: Double {
        let normalized = min(max(dragOffset.width / 180, 0), 1)
        return Double(normalized) * 0.45
    }

    private func organizeCard(card: RecordCard, isEditing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    if isEditing {
                        TextField("タイトル", text: $title)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.black.opacity(0.4))

                        TextField("0", text: $amountText)
                            .keyboardType(.numberPad)
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(.black)
                            .minimumScaleFactor(0.65)
                            .lineLimit(1)
                    } else {
                        Text(card.title.isEmpty ? "タイトル" : card.title)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.black.opacity(0.4))

                        Text(yenDisplay(card.amount))
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(.black)
                            .minimumScaleFactor(0.65)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Circle()
                    .stroke(Color.black.opacity(0.3), lineWidth: 3)
                    .frame(width: 34, height: 34)
                    .overlay {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.35))
                    }
            }

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.55))
                    .frame(height: 212)

                if let image = card.photoData.flatMap({ UIImage(data: $0) }) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 212)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                if isEditing {
                    HStack {
                        swipeHintSide(isRight: false)
                        Spacer()
                        swipeHintSide(isRight: true)
                    }
                    .padding(.horizontal, 14)
                }
            }

            HStack(spacing: 14) {
                if isEditing {
                    actionPill(title: "誰かが\n支払った", isRight: false)
                }

                ProgressView(value: cardCompletion(card))
                    .tint(.yellow)

                if isEditing {
                    actionPill(title: "自分が\n支払った", isRight: true)
                }
            }

            if isEditing {
                editorSection
            } else {
                Text(card.memo.isEmpty ? "Add a note...（メモの部分）" : card.memo)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.26))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.white.opacity(0.52))
        )
    }

    private var editorSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            TextField("Add a note...（メモの部分）", text: $memo)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.3))

            HStack {
                Text("人数")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(.black.opacity(0.7))

                Spacer()

                circleIconButton(systemName: "minus") {
                    if participantCount > 1 {
                        participantCount -= 1
                    }
                }

                Text("\(participantCount)")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(.black)
                    .frame(minWidth: 30)

                circleIconButton(systemName: "plus") {
                    participantCount += 1
                }
            }

            Toggle(isOn: $isManualInputMode) {
                Text("手入力モード")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.black.opacity(0.7))
            }
            .tint(.yellow)

            if isManualInputMode {
                VStack(alignment: .leading, spacing: 10) {
                    Text("傾斜/個別入力")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.black.opacity(0.55))

                    HStack {
                        Text("自分の金額")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.black.opacity(0.7))

                        Spacer()

                        TextField("0", text: $customShareText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(.black)

                        Text("円")
                            .foregroundStyle(.black.opacity(0.7))
                    }

                    Text("右スワイプなら「合計 - 自分の金額」を回収、左スワイプなら「自分の金額」を支払いとして登録します。")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.black.opacity(0.45))
                }
            } else {
                Text("OFF のときは合計金額を人数で均等に割って、自分の分を自動計算します。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.black.opacity(0.45))
            }
        }
    }

    private func swipeHintSide(isRight: Bool) -> some View {
        VStack(spacing: 10) {
            Circle()
                .fill(Color.white.opacity(0.95))
                .frame(width: 68, height: 68)
                .overlay {
                    Image(systemName: isRight ? "person.crop.circle.badge.checkmark" : "person.crop.circle.badge.xmark")
                        .font(.system(size: 34))
                        .foregroundStyle(.black)
                }

            Image(systemName: isRight ? "chevron.right" : "chevron.left")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(.black.opacity(0.55))
        }
    }

    private func actionPill(title: String, isRight: Bool) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(isRight ? .green.opacity(0.95) : .red.opacity(0.95))
        }
        .frame(width: 92)
    }

    private var completedCard: some View {
        RoundedRectangle(cornerRadius: 30, style: .continuous)
            .fill(Color.white.opacity(0.6))
            .overlay {
                VStack(spacing: 12) {
                    Text("整理完了")
                        .font(.system(size: 28, weight: .bold))
                    Text("すべてのカードを処理しました")
                        .foregroundStyle(Color.black.opacity(0.5))
                }
            }
            .frame(height: 300)
    }

    private func cardDragGesture(for card: RecordCard) -> some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation
            }
            .onEnded { value in
                if value.translation.width > 120 {
                    finalize(card: card, direction: .collect)
                } else if value.translation.width < -120 {
                    finalize(card: card, direction: .pay)
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        dragOffset = .zero
                    }
                }
            }
    }

    private func loadCurrentCard() {
        guard let card = currentCard else {
            return
        }

        title = card.title
        memo = card.memo
        amountText = card.amount == 0 ? "" : "\(card.amount)"
        participantCount = max(card.participantCount, 1)
        isManualInputMode = !card.isSplitEvenly
        customShareText = card.customShareAmount == 0 ? "" : "\(card.customShareAmount)"
    }

    private func finalize(card: RecordCard, direction: SettlementDirection) {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedMemo = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = Int(amountText) ?? card.amount
        let ownShare = calculatedOwnShare(amount: amount)

        card.title = normalizedTitle
        card.memo = normalizedMemo
        card.amount = amount
        card.participantCount = participantCount
        card.isSplitEvenly = !isManualInputMode
        card.customShareAmount = isManualInputMode ? ownShare : 0
        card.isMorningReviewed = true
        card.settlementDirectionRawValue = direction.rawValue
        card.settlementAmount = direction == .collect ? max(amount - ownShare, 0) : ownShare
        card.counterpartyName = extractedCounterpartyName(from: normalizedMemo, fallback: normalizedTitle)

        if session.cards.allSatisfy({ $0.isMorningReviewed || $0.persistentModelID == card.persistentModelID }) {
            session.organizedCompletedAt = .now
        }

        do {
            try modelContext.save()
            AppNotificationManager.shared.refreshNotifications(using: modelContext)
        } catch {
            print("MorningOrganizeView finalize save error:", error.localizedDescription)
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            dragOffset = .zero
        }

        if session.cards.allSatisfy(\.isMorningReviewed) {
            onCompleted()
        }
    }

    private func calculatedOwnShare(amount: Int) -> Int {
        if !isManualInputMode {
            return max(amount / max(participantCount, 1), 0)
        }

        let customAmount = max(Int(customShareText) ?? 0, 0)
        return min(customAmount, max(amount, 0))
    }

    private func extractedCounterpartyName(from memo: String, fallback: String) -> String {
        if memo.isEmpty == false {
            return memo
        }

        return fallback
    }
}

private struct ReviewedSettlementCard: View {
    let card: RecordCard
    let showsStatusBadge: Bool
    let settledSection: Bool
    let onSettle: () -> Void
    let onTap: () -> Void
    let onMenuTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    if settledSection {
                        Text("精算済み")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                            .background(Color.gray, in: Capsule())
                    } else if showsStatusBadge {
                        Text(card.settlementDirection == .pay ? "支払い" : "回収")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                            .background(card.settlementDirection == .pay ? Color.red : Color.green, in: Capsule())
                    } else {
                        Text("未整理")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 4)
                            .background(Color.gray.opacity(0.8), in: Capsule())
                    }

                    Spacer()

                    Button(action: onMenuTap) {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 28))
                            .foregroundStyle(.black)
                    }
                    .buttonStyle(.plain)

                    if showsStatusBadge && !settledSection {
                        Button(action: onSettle) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.yellow)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(yenDisplay(showsStatusBadge ? card.settlementAmount : card.amount))
                    .font(.system(size: 54, weight: .light))
                    .foregroundStyle(.black)

                Text(card.counterpartyName.isEmpty ? "Add a note...（メモの部分）" : card.counterpartyName)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.24))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(0.7))
            )
        }
    }
}

private struct SettlementCelebrationOverlay: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate

            ZStack {
                Color.white.opacity(0.08)

                ConfettiExplosionField(time: t)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct ConfettiExplosionField: View {
    let time: TimeInterval

    private let colors: [Color] = [
        Color(red: 1.00, green: 0.81, blue: 0.08),
        Color(red: 1.00, green: 0.37, blue: 0.22),
        Color(red: 1.00, green: 0.96, blue: 0.90),
        Color(red: 0.97, green: 0.68, blue: 0.16),
        Color(red: 0.69, green: 0.86, blue: 1.00)
    ]

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(0..<56, id: \.self) { index in
                    let burstProgress = ((time * 0.58) + Double(index) * 0.017).truncatingRemainder(dividingBy: 1.0)
                    let originX = proxy.size.width * 0.5 + CGFloat(sin(Double(index) * 1.7) * 80)
                    let originY = proxy.size.height * 0.28 + CGFloat(cos(Double(index) * 1.3) * 36)
                    let angle = Double(index) * 0.42
                    let radius = CGFloat(burstProgress) * (min(proxy.size.width, proxy.size.height) * 0.68)
                    let driftX = cos(angle) * radius
                    let driftY = sin(angle) * radius * 1.22
                    let fall = CGFloat(burstProgress * burstProgress) * 180
                    let spin = burstProgress * 720 + Double(index * 9)

                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .fill(colors[index % colors.count])
                        .frame(width: CGFloat(7 + (index % 4) * 2), height: CGFloat(12 + (index % 3) * 3))
                        .rotationEffect(.degrees(spin))
                        .shadow(color: colors[index % colors.count].opacity(0.22), radius: 4, x: 0, y: 2)
                        .position(
                            x: originX + driftX,
                            y: originY + driftY + fall
                        )
                        .opacity(1.0 - burstProgress * 0.9)
                }
            }
        }
    }
}

private struct SharedBottomBar: View {
    let onSelectHome: () -> Void
    let onSelectUnsettled: () -> Void
    let selected: SharedTab

    var body: some View {
        HStack {
            Spacer()
            tabButton(systemName: "house", title: "ホーム", selected: selected == .home, action: onSelectHome)
            Spacer()
            tabButton(systemName: "list.bullet", title: "未清算", selected: selected == .unsettled, action: onSelectUnsettled)
            Spacer()
        }
        .padding(.top, 12)
        .padding(.bottom, 24)
        .background(
            Rectangle()
                .fill(morningCurrentPalette().tabBar.opacity(0.88))
                .overlay(alignment: .top) {
                    Divider()
                        .overlay(Color.black.opacity(0.08))
                }
        )
    }

    private func tabButton(systemName: String, title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemName)
                    .font(.system(size: 24, weight: .medium))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(selected ? Color.blue.opacity(0.45) : .white)
        }
        .buttonStyle(.plain)
    }
}

private enum SharedTab {
    case home
    case unsettled
}

private enum SettlementDirection: String {
    case collect
    case pay
}

private extension RecordCard {
    var settlementDirection: SettlementDirection {
        SettlementDirection(rawValue: settlementDirectionRawValue) ?? .collect
    }
}

private func header(title: String, onBack: @escaping () -> Void) -> some View {
    HStack {
        Button(action: onBack) {
            Image(systemName: "chevron.left")
                .font(.title2.weight(.medium))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)

        Spacer()

        Text(title)
            .font(.system(size: 20, weight: .bold))
            .foregroundStyle(.white)

        Spacer()

        Color.clear
            .frame(width: 44, height: 44)
    }
    .padding(.horizontal, 8)
    .padding(.top, 10)
    .padding(.bottom, 12)
}

private func circleIconButton(systemName: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Image(systemName: systemName)
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(.black)
            .frame(width: 30, height: 30)
            .background(Color.white.opacity(0.7), in: Circle())
    }
    .buttonStyle(.plain)
}

private var morningBackground: MorningDynamicBackground {
    MorningDynamicBackground()
}

private struct MorningTimePalette {
    let top: Color
    let bottom: Color
    let glowA: Color
    let glowB: Color
    let tabBar: Color
}

private func morningCurrentPalette(date: Date = .now) -> MorningTimePalette {
    let hour = Calendar.current.component(.hour, from: date)

    if hour >= 5 && hour < 7 {
        return MorningTimePalette(
            top: Color(red: 0.54, green: 0.68, blue: 0.95),
            bottom: Color(red: 0.95, green: 0.73, blue: 0.52),
            glowA: Color(red: 1.00, green: 0.84, blue: 0.67).opacity(0.42),
            glowB: Color(red: 0.67, green: 0.82, blue: 1.00).opacity(0.38),
            tabBar: Color(red: 0.86, green: 0.65, blue: 0.50)
        )
    }

    if hour >= 7 && hour < 18 {
        return MorningTimePalette(
            top: Color(red: 0.63, green: 0.82, blue: 1.00),
            bottom: Color(red: 0.72, green: 0.90, blue: 1.00),
            glowA: Color.white.opacity(0.30),
            glowB: Color(red: 0.60, green: 0.86, blue: 1.00).opacity(0.30),
            tabBar: Color(red: 0.45, green: 0.66, blue: 0.86)
        )
    }

    return MorningTimePalette(
        top: Color(red: 0.08, green: 0.16, blue: 0.32),
        bottom: Color(red: 0.03, green: 0.09, blue: 0.20),
        glowA: Color(red: 0.27, green: 0.45, blue: 0.72).opacity(0.28),
        glowB: Color(red: 0.50, green: 0.28, blue: 0.62).opacity(0.20),
        tabBar: Color(red: 0.10, green: 0.18, blue: 0.35)
    )
}

private struct MorningDynamicBackground: View {
    var body: some View {
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            let palette = morningCurrentPalette()
            LinearGradient(colors: [palette.top, palette.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            TimelineView(.animation) { context in
                let palette = morningCurrentPalette(date: context.date)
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

private func sessionDateText(_ session: DrinkingSession) -> String {
    session.startedAt.formatted(.dateTime.month().day().weekday(.abbreviated))
}

private func yenDisplay(_ amount: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    let value = NSNumber(value: amount)
    return "¥\(formatter.string(from: value) ?? "\(amount)")"
}

private func cardCompletion(_ card: RecordCard) -> Double {
    var value = 0.2

    if card.amount > 0 {
        value += 0.2
    }

    if card.participantCount > 0 {
        value += 0.2
    }

    if !card.title.isEmpty || !card.memo.isEmpty {
        value += 0.2
    }

    if card.photoData != nil {
        value += 0.2
    }

    return value
}
