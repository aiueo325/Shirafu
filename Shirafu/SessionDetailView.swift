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
    @State private var endSlideOffset: CGFloat = 0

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
            RecordCardEditorView(session: session)
        }
        .sheet(item: $selectedCard) { card in
            RecordCardEditorView(session: session, editingCard: card)
        }
        .onDisappear {
            do {
                try modelContext.save()
            } catch {
                print("SessionDetailView save error:", error.localizedDescription)
            }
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

    @ViewBuilder
    private var endSessionHint: some View {
        if session.isEnded {
            Text("夜の記録は終了しています")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
        } else {
            GeometryReader { geometry in
                let trackHeight: CGFloat = 58
                let knobSize: CGFloat = 50
                let maxOffset = max(geometry.size.width - knobSize - 8, 1)

                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.14))
                        .frame(height: trackHeight)

                    Text("スライドして飲み会を終了する")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 24)

                    Circle()
                        .fill(Color.yellow)
                        .frame(width: knobSize, height: knobSize)
                        .overlay {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color.black.opacity(0.8))
                        }
                        .padding(4)
                        .offset(x: endSlideOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    endSlideOffset = min(max(value.translation.width, 0), maxOffset)
                                }
                                .onEnded { _ in
                                    if endSlideOffset > maxOffset * 0.85 {
                                        withAnimation(.easeOut(duration: 0.15)) {
                                            endSlideOffset = maxOffset
                                        }
                                        session.isEnded = true
                                        do {
                                            try modelContext.save()
                                        } catch {
                                            print("SessionDetailView endSession save error:", error.localizedDescription)
                                        }
                                    } else {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                            endSlideOffset = 0
                                        }
                                    }
                                }
                        )
                }
            }
            .frame(height: 58)
        }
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

struct RecordCardEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let session: DrinkingSession
    let editingCard: RecordCard?
    let onSave: ((RecordCard) -> Void)?

    @State private var title = ""
    @State private var amountText = ""
    @State private var participantCount = 2
    @State private var isManualInputMode = false
    @State private var customShareText = ""
    @State private var memo = ""
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var photoDataList: [Data] = []
    @State private var currentPhotoIndex = 0
    @State private var isShowingCamera = false

    init(session: DrinkingSession, editingCard: RecordCard? = nil, onSave: ((RecordCard) -> Void)? = nil) {
        self.session = session
        self.editingCard = editingCard
        self.onSave = onSave
        _title = State(initialValue: editingCard?.title ?? "")
        _amountText = State(initialValue: editingCard.map { $0.amount == 0 ? "" : "\($0.amount)" } ?? "")
        _participantCount = State(initialValue: max(editingCard?.participantCount ?? 2, 1))
        _isManualInputMode = State(initialValue: editingCard.map { !$0.isSplitEvenly } ?? false)
        _customShareText = State(initialValue: editingCard.map { $0.customShareAmount == 0 ? "" : "\($0.customShareAmount)" } ?? "")
        _memo = State(initialValue: editingCard?.memo ?? "")
        _photoDataList = State(initialValue: {
            if let editingCard {
                if !editingCard.photoDataList.isEmpty {
                    return editingCard.photoDataList
                }
                if let photo = editingCard.photoData {
                    return [photo]
                }
            }
            return []
        }())
        _currentPhotoIndex = State(initialValue: 0)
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

                                Toggle(isOn: $isManualInputMode) {
                                    Text("手入力モード")
                                        .font(.system(size: 16, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.9))
                                }
                                .tint(.yellow)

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

                                if isManualInputMode {
                                    HStack(spacing: 10) {
                                        Text("自分の金額")
                                            .font(.system(size: 18, weight: .medium, design: .rounded))
                                            .foregroundStyle(.white)

                                        Spacer()

                                        textInput("0", text: $customShareText)
                                            .keyboardType(.numberPad)
                                            .frame(width: 140)

                                        Text("円")
                                            .font(.system(size: 18, weight: .medium, design: .rounded))
                                            .foregroundStyle(.white)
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
        .onChange(of: selectedPhotoItems) { _, _ in
            Task {
                await loadSelectedPhotos()
            }
        }
        .sheet(isPresented: $isShowingCamera) {
            CameraPicker { image in
                guard let image,
                      let data = image.jpegData(compressionQuality: 0.9) else {
                    return
                }
                photoDataList.append(data)
                currentPhotoIndex = max(photoDataList.count - 1, 0)
            }
            .ignoresSafeArea()
        }
        .onDisappear {
            do {
                try modelContext.save()
            } catch {
                print("RecordCardEditorView save error:", error.localizedDescription)
            }
        }
    }

    private var canSave: Bool {
        true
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
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(red: 0.67, green: 0.70, blue: 0.76))
                    .aspectRatio(1, contentMode: .fit)

                if let image = selectedImage {
                    GeometryReader { proxy in
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                HStack(spacing: 14) {
                    PhotosPicker(selection: $selectedPhotoItems, maxSelectionCount: 10, matching: .images) {
                        ZStack {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 56, height: 56)

                            Image(systemName: "photo")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }

                    Button {
                        isShowingCamera = true
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.black.opacity(0.75))
                                .frame(width: 56, height: 56)

                            Image(systemName: "camera")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .overlay(alignment: .leading) {
                arrowButton(systemName: "chevron.left", enabled: canMovePrevious, action: showPreviousPhoto)
                    .padding(.leading, 6)
            }
            .overlay(alignment: .trailing) {
                arrowButton(systemName: "chevron.right", enabled: canMoveNext, action: showNextPhoto)
                    .padding(.trailing, 6)
            }

            HStack {
                Button {
                    photoDataList = []
                    selectedPhotoItems = []
                } label: {
                    Image(systemName: "trash.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Text("\(photoDataList.count)枚")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))

                Spacer()

                Button {} label: {
                    Image(systemName: "play.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }

            if !selectedImages.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(selectedImages.enumerated()), id: \.offset) { index, image in
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 72, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(alignment: .topTrailing) {
                                    Button {
                                        removePhoto(at: index)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.white, .black.opacity(0.7))
                                    }
                                    .offset(x: 6, y: -6)
                                }
                                .onTapGesture {
                                    currentPhotoIndex = index
                                }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func arrowButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(enabled ? .white : .white.opacity(0.3))
                .frame(width: 44, height: 180)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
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
        guard photoDataList.indices.contains(currentPhotoIndex) else {
            return photoDataList.first.flatMap(UIImage.init(data:))
        }
        return UIImage(data: photoDataList[currentPhotoIndex])
    }

    private var selectedImages: [UIImage] {
        photoDataList.compactMap(UIImage.init(data:))
    }

    private func loadSelectedPhotos() async {
        guard !selectedPhotoItems.isEmpty else {
            return
        }

        var loaded: [Data] = []

        for item in selectedPhotoItems {
            if let data = try? await item.loadTransferable(type: Data.self) {
                loaded.append(data)
            }
        }

        guard !loaded.isEmpty else {
            return
        }

        let previousIndex = currentPhotoIndex
        await MainActor.run {
            photoDataList = loaded
            currentPhotoIndex = min(max(previousIndex, 0), max(photoDataList.count - 1, 0))
        }
    }

    private func removePhoto(at index: Int) {
        guard photoDataList.indices.contains(index) else {
            return
        }

        photoDataList.remove(at: index)
        if photoDataList.isEmpty {
            currentPhotoIndex = 0
        } else {
            currentPhotoIndex = min(currentPhotoIndex, photoDataList.count - 1)
        }
    }

    private var canMovePrevious: Bool {
        currentPhotoIndex > 0
    }

    private var canMoveNext: Bool {
        currentPhotoIndex < photoDataList.count - 1
    }

    private func showPreviousPhoto() {
        guard canMovePrevious else { return }
        currentPhotoIndex -= 1
    }

    private func showNextPhoto() {
        guard canMoveNext else { return }
        currentPhotoIndex += 1
    }

    private func saveCard() {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedMemo = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = max(Int(amountText) ?? 0, 0)
        let ownShare = isManualInputMode ? min(max(Int(customShareText) ?? 0, 0), amount) : max(amount / max(participantCount, 1), 0)

        if let editingCard {
            editingCard.title = normalizedTitle
            editingCard.amount = amount
            editingCard.participantCount = participantCount
            editingCard.isSplitEvenly = !isManualInputMode
            editingCard.customShareAmount = isManualInputMode ? ownShare : 0
            editingCard.memo = normalizedMemo
            editingCard.photoDataList = photoDataList
            editingCard.photoData = photoDataList.first
            onSave?(editingCard)
            do {
                try modelContext.save()
            } catch {
                print("RecordCardEditorView update save error:", error.localizedDescription)
            }
            dismiss()
            return
        }

        let card = RecordCard(
            title: normalizedTitle,
            amount: amount,
            participantCount: participantCount,
            memo: normalizedMemo,
            photoData: photoDataList.first,
            photoDataList: photoDataList,
            isSplitEvenly: !isManualInputMode,
            customShareAmount: isManualInputMode ? ownShare : 0
        )

        modelContext.insert(card)
        session.cards.append(card)
        onSave?(card)
        do {
            try modelContext.save()
        } catch {
            print("RecordCardEditorView insert save error:", error.localizedDescription)
        }
        dismiss()
    }
}

private struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        let useCamera = UIImagePickerController.isSourceTypeAvailable(.camera)
        picker.sourceType = useCamera ? .camera : .photoLibrary
        if useCamera {
            picker.cameraCaptureMode = .photo
        }
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        private let onCapture: (UIImage?) -> Void

        init(onCapture: @escaping (UIImage?) -> Void) {
            self.onCapture = onCapture
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let image = info[.originalImage] as? UIImage
            onCapture(image)
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
            picker.dismiss(animated: true)
        }
    }
}
