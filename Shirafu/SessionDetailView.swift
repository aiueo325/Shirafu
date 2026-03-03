import SwiftUI
import SwiftData
import UIKit
import PhotosUI

struct SessionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: DrinkingSession
    let onSelectHome: (() -> Void)?
    let onSelectUnsettled: (() -> Void)?
    @State private var isShowingAddCardSheet = false
    @State private var selectedCard: RecordCard?

    var body: some View {
        ZStack(alignment: .bottom) {
            backgroundColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 30) {
                        recordsSection
                        endSessionHint
                    }
                    .padding(.horizontal, 30)
                    .padding(.top, 26)
                    .padding(.bottom, 170)
                }
            }

            bottomBar
        }
        .sheet(isPresented: $isShowingAddCardSheet) {
            AddRecordCardView(session: session)
        }
        .sheet(item: $selectedCard) { card in
            AddRecordCardView(session: session, editingCard: card)
        }
        .onDisappear {
            try? modelContext.save()
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.yellow)
                    .frame(width: 44, height: 44)
            }

            Spacer()

            Text("Now Drinking...")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)

            Spacer()

            Button {
                isShowingAddCardSheet = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(.yellow)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(backgroundColor.opacity(0.98))
    }

    private var recordsSection: some View {
        VStack(spacing: 30) {
            ForEach(displayCards) { item in
                drinkingCard(item)
            }
        }
    }

    private func drinkingCard(_ item: DisplayCard) -> some View {
        Button {
            if let card = item.card {
                selectedCard = card
            }
        } label: {
            VStack(spacing: 18) {
                HStack(spacing: 16) {
                    thumbnailView(for: item)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.amountText)
                            .font(.system(size: 38, weight: .light, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        if let subtitle = item.subtitle {
                            Text(subtitle)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.75))
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 0)
                }

                HStack(spacing: 14) {
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.85))

                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 0.95, green: 0.85, blue: 0.40), Color(red: 1.0, green: 0.84, blue: 0.0)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geometry.size.width * item.progress)
                        }
                    }
                    .frame(height: 18)

                    Image(systemName: "play.circle")
                        .font(.system(size: 28))
                        .foregroundStyle(.white.opacity(0.95))
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.67, green: 0.70, blue: 0.76))
            )
        }
        .buttonStyle(.plain)
        .disabled(item.card == nil)
    }

    @ViewBuilder
    private func thumbnailView(for item: DisplayCard) -> some View {
        if let image = item.image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.55))
                .frame(width: 84, height: 84)
                .overlay {
                    Image(systemName: "photo")
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.85))
                }
        }
    }

    private var endSessionHint: some View {
        Button {
            session.isEnded = true
            try? modelContext.save()
        } label: {
            Text(session.isEnded ? "夜の記録は終了しています" : "スライドして飲み会を終了する")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
        }
        .buttonStyle(.plain)
    }

    private var bottomBar: some View {
        HStack {
            Spacer()
            bottomTabItem(systemName: "house", title: "ホーム", action: {
                if let onSelectHome {
                    onSelectHome()
                } else {
                    dismiss()
                }
            })
            Spacer()
            bottomTabItem(systemName: "list.bullet", title: "未清算", action: {
                if let onSelectUnsettled {
                    onSelectUnsettled()
                } else {
                    dismiss()
                }
            })
            Spacer()
        }
        .padding(.top, 12)
        .padding(.bottom, 24)
        .background(
            Rectangle()
                .fill(backgroundColor.opacity(0.98))
                .overlay(alignment: .top) {
                    Divider()
                        .overlay(Color.white.opacity(0.12))
                }
        )
    }

    private func bottomTabItem(systemName: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemName)
                    .font(.system(size: 24, weight: .medium))

                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(title == "ホーム" ? .yellow : Color.white.opacity(0.8))
        }
        .buttonStyle(.plain)
    }

    private var displayCards: [DisplayCard] {
        let cards = session.cards.map { card in
            DisplayCard(
                card: card,
                amountText: yenText(card.amount),
                subtitle: card.title.isEmpty ? "\(card.participantCount)人で記録中" : card.title,
                progress: progressValue(for: card),
                image: card.photoData.flatMap { UIImage(data: $0) }
            )
        }

        let placeholderCount = max(0, 3 - cards.count)
        let placeholders = (0..<placeholderCount).map { _ in DisplayCard.placeholder() }
        return cards + placeholders
    }

    private var backgroundColor: Color {
        Color(red: 0.10, green: 0.18, blue: 0.35)
    }
}

private struct DisplayCard: Identifiable {
    let id = UUID()
    let card: RecordCard?
    let amountText: String
    let subtitle: String?
    let progress: CGFloat
    let image: UIImage?

    static func placeholder() -> DisplayCard {
        DisplayCard(
            card: nil,
            amountText: "¥----",
            subtitle: nil,
            progress: 0.6,
            image: nil
        )
    }
}

private func yenText(_ amount: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    let number = NSNumber(value: amount)
    return "¥\(formatter.string(from: number) ?? "\(amount)")"
}

private func progressValue(for card: RecordCard) -> CGFloat {
    var score = 0.25

    if card.amount > 0 {
        score += 0.2
    }

    if card.participantCount > 0 {
        score += 0.15
    }

    if !card.memo.isEmpty {
        score += 0.2
    }

    if card.photoData != nil {
        score += 0.1
    }

    if card.audioData != nil {
        score += 0.1
    }

    return min(score, 1.0)
}

private struct AddRecordCardView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let session: DrinkingSession
    let editingCard: RecordCard?

    @State private var title = ""
    @State private var amountText = ""
    @State private var participantCount = 2
    @State private var memo = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoData: Data?

    init(session: DrinkingSession, editingCard: RecordCard? = nil) {
        self.session = session
        self.editingCard = editingCard
        _title = State(initialValue: editingCard?.title ?? "")
        _amountText = State(initialValue: editingCard.map { $0.amount == 0 ? "" : "\($0.amount)" } ?? "")
        _participantCount = State(initialValue: max(editingCard?.participantCount ?? 2, 1))
        _memo = State(initialValue: editingCard?.memo ?? "")
        _photoData = State(initialValue: editingCard?.photoData)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.10, green: 0.18, blue: 0.35)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 42, height: 5)
                        .padding(.top, 12)
                        .padding(.bottom, 8)

                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.headline.weight(.medium))
                                .foregroundStyle(.yellow)
                                .frame(width: 44, height: 44)
                        }

                        Spacer()

                        Text("記録")
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Spacer()

                        Button("Save") {
                            saveCard()
                        }
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(canSave ? .yellow : Color.yellow.opacity(0.45))
                        .disabled(!canSave)
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 12)

                    Divider()
                        .overlay(Color.white.opacity(0.08))

                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 28) {
                            fieldRow(title: "タイトル") {
                                textInput("例: スクール打ち上げ", text: $title)
                            }

                            fieldRow(title: "合計金額") {
                                HStack(spacing: 10) {
                                    textInput("後記入可", text: $amountText)
                                        .keyboardType(.numberPad)

                                    Text("円")
                                        .font(.system(size: 22, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white)
                                }
                            }

                            mediaSection

                            VStack(alignment: .leading, spacing: 10) {
                                Text("Add a note...(誰が支払いましたか？)")
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.55))

                                TextEditor(text: $memo)
                                    .scrollContentBackground(.hidden)
                                    .padding(12)
                                    .frame(minHeight: 110)
                                    .background(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(Color(red: 0.03, green: 0.08, blue: 0.23))
                                    )
                                    .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 18) {
                                Text("割り勘")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)

                                HStack {
                                    Text("人数")
                                        .font(.system(size: 20, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white)

                                    Spacer()

                                    participantStepperButton(systemName: "minus.circle") {
                                        if participantCount > 1 {
                                            participantCount -= 1
                                        }
                                    }

                                    Text("\(participantCount)")
                                        .font(.system(size: 24, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(minWidth: 32)

                                    participantStepperButton(systemName: "plus.circle") {
                                        participantCount += 1
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 34)
                        .padding(.top, 26)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .task(id: selectedPhotoItem) {
            await loadSelectedPhoto()
        }
        .onDisappear {
            try? modelContext.save()
        }
    }

    private var canSave: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    private func fieldRow<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .center, spacing: 20) {
            Text(title)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 92, alignment: .leading)

            content()
        }
    }

    private func textInput(_ placeholder: String, text: Binding<String>) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundStyle(Color.white.opacity(0.42)))
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(red: 0.03, green: 0.08, blue: 0.23))
            )
    }

    private var mediaSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .bottom, spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 0, style: .continuous)
                        .fill(Color(red: 0.67, green: 0.70, blue: 0.76))
                        .frame(height: 298)

                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity, minHeight: 298, maxHeight: 298)
                            .clipped()
                    }

                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        ZStack {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 56, height: 56)

                            Image(systemName: "camera")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                }

                Button {} label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }

            HStack {
                Button {
                    photoData = nil
                    selectedPhotoItem = nil
                } label: {
                    Image(systemName: "trash.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {} label: {
                    Image(systemName: "play.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func participantStepperButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private var selectedImage: UIImage? {
        photoData.flatMap(UIImage.init(data:))
    }

    private func loadSelectedPhoto() async {
        guard let selectedPhotoItem else {
            return
        }

        if let data = try? await selectedPhotoItem.loadTransferable(type: Data.self) {
            await MainActor.run {
                photoData = data
            }
        }
    }

    private func saveCard() {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedMemo = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = Int(amountText) ?? 0

        if let editingCard {
            editingCard.title = normalizedTitle
            editingCard.amount = amount
            editingCard.participantCount = participantCount
            editingCard.memo = normalizedMemo
            editingCard.photoData = photoData
            try? modelContext.save()
            dismiss()
            return
        }

        let card = RecordCard(
            title: normalizedTitle,
            amount: amount,
            participantCount: participantCount,
            memo: normalizedMemo,
            photoData: photoData
        )

        modelContext.insert(card)
        session.cards.append(card)
        try? modelContext.save()
        dismiss()
    }
}
