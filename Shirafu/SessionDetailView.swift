import SwiftUI
import SwiftData
import UIKit
import PhotosUI
import AVFoundation

struct SessionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: DrinkingSession
    let onSelectHome: (() -> Void)?
    let onSelectUnsettled: (() -> Void)?
    @State private var isShowingAddCardSheet = false
    @State private var selectedCard: RecordCard?
    @State private var endSlideOffset: CGFloat = 0
    @State private var endDragProgress: CGFloat = 0
    @State private var isCompletingSessionTransition = false
    @State private var nightFadeOpacity: Double = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            SessionDynamicBackground()
                .saturation(1.0 - endDragProgress * 0.7)
                .opacity(1.0 - endDragProgress * 0.18)
                .ignoresSafeArea()

            MorningArrivalOverlay(progress: endDragProgress)
                .ignoresSafeArea()

            BeerRetreatBubbleOverlay(progress: endDragProgress)
                .ignoresSafeArea()

            Color(red: 0.10, green: 0.09, blue: 0.08)
                .opacity(nightFadeOpacity)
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
                .font(.system(size: 30, weight: .bold))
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
        .background(chromeColor.opacity(0.94))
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
                            .font(.system(size: 38, weight: .light))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        if let subtitle = item.subtitle {
                            Text(subtitle)
                                .font(.system(size: 14, weight: .medium))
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
                .font(.system(size: 16, weight: .medium))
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
                        .font(.system(size: 16, weight: .medium))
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
                                    endDragProgress = min(max(endSlideOffset / maxOffset, 0), 1)
                                }
                                .onEnded { _ in
                                    if endSlideOffset > maxOffset * 0.85 {
                                        withAnimation(.easeOut(duration: 0.15)) {
                                            endSlideOffset = maxOffset
                                            endDragProgress = 1
                                        }
                                        completeSessionEnding()
                                    } else {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                            endSlideOffset = 0
                                            endDragProgress = 0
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
                .fill(tabBarColor.opacity(0.92))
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
                    .font(.system(size: 12, weight: .semibold))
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

    private var chromeColor: Color {
        sessionCurrentPalette().chrome
    }

    private var tabBarColor: Color {
        sessionCurrentPalette().tabBar
    }

    private func completeSessionEnding() {
        guard !isCompletingSessionTransition else { return }
        isCompletingSessionTransition = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            withAnimation(.easeInOut(duration: 0.42)) {
                nightFadeOpacity = 1
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            session.isEnded = true
            do {
                try modelContext.save()
                AppNotificationManager.shared.refreshNotifications(using: modelContext)
            } catch {
                print("SessionDetailView endSession save error:", error.localizedDescription)
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            if let onSelectUnsettled {
                onSelectUnsettled()
            } else {
                dismiss()
            }
        }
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
    @State private var cameraAlertMessage = ""
    @State private var isShowingCameraAlert = false
    @State private var audioData: Data?
    @State private var isRecording = false
    @State private var isPlayingAudio = false
    @State private var audioRecorder: AVAudioRecorder?
    @State private var audioPlayer: AVAudioPlayer?
    @State private var audioMessage = ""
    @State private var audioMeterLevel: CGFloat = 0
    @State private var audioMeterTimer: Timer?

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
        _audioData = State(initialValue: editingCard?.audioData)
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
                            .font(.system(size: 21, weight: .bold))
                            .foregroundStyle(.white)

                        Spacer()

                        Button("Save") {
                            saveCard()
                        }
                        .font(.system(size: 18, weight: .bold))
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
                                        .font(.system(size: 22, weight: .medium))
                                        .foregroundStyle(.white)
                                }
                            }

                            mediaSection

                            VStack(alignment: .leading, spacing: 10) {
                                Text("Add a note...(誰が支払いましたか？)")
                                    .font(.system(size: 14, weight: .medium))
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
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)

                                Toggle(isOn: $isManualInputMode) {
                                    Text("手入力モード")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.9))
                                }
                                .tint(.yellow)

                                HStack {
                                    Text("人数")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundStyle(.white)

                                    Spacer()

                                    participantStepperButton(systemName: "minus.circle") {
                                        if participantCount > 1 {
                                            participantCount -= 1
                                        }
                                    }

                                    Text("\(participantCount)")
                                        .font(.system(size: 24, weight: .medium))
                                        .foregroundStyle(.white)
                                        .frame(minWidth: 32)

                                        participantStepperButton(systemName: "plus.circle") {
                                            participantCount += 1
                                        }
                                }

                                if isManualInputMode {
                                    HStack(spacing: 10) {
                                        Text("自分の金額")
                                            .font(.system(size: 18, weight: .medium))
                                            .foregroundStyle(.white)

                                        Spacer()

                                        textInput("0", text: $customShareText)
                                            .keyboardType(.numberPad)
                                            .frame(width: 140)

                                        Text("円")
                                            .font(.system(size: 18, weight: .medium))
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
        .alert("カメラを開けません", isPresented: $isShowingCameraAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(cameraAlertMessage)
        }
        .onDisappear {
            stopRecording(save: false)
            stopAudioPlayback()
            stopAudioMetering()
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
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 92, alignment: .leading)

            content()
        }
    }

    private func textInput(_ placeholder: String, text: Binding<String>) -> some View {
        TextField("", text: text, prompt: Text(placeholder).foregroundStyle(Color.white.opacity(0.42)))
            .font(.system(size: 16, weight: .medium))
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
                        openCamera()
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
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))

                Spacer()

                Button {
                    toggleRecording()
                } label: {
                    Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(isRecording ? .red : .white)
                }
                .buttonStyle(.plain)

                Button {
                    clearAudioMemo()
                } label: {
                    Image(systemName: "trash.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(hasAudioMemo ? .white : .white.opacity(0.35))
                }
                .buttonStyle(.plain)
                .disabled(!hasAudioMemo)

                Button {
                    toggleAudioPlayback()
                } label: {
                    Image(systemName: "play.circle")
                        .font(.system(size: 34))
                        .foregroundStyle(canPlayAudio ? .white : .white.opacity(0.35))
                }
                .buttonStyle(.plain)
                .disabled(!canPlayAudio)
            }

            if isRecording {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                        Text("REC 録音中")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.red)
                    }

                    RecordingWaveformView(level: audioMeterLevel)
                        .frame(height: 34)
                }
            }

            if !audioMessage.isEmpty || audioData != nil {
                Text(audioDisplayText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.78))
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
        session.lastRecordAt = .now

        if let editingCard {
            editingCard.title = normalizedTitle
            editingCard.amount = amount
            editingCard.participantCount = participantCount
            editingCard.isSplitEvenly = !isManualInputMode
            editingCard.customShareAmount = isManualInputMode ? ownShare : 0
            editingCard.memo = normalizedMemo
            editingCard.photoDataList = photoDataList
            editingCard.photoData = photoDataList.first
            editingCard.audioData = audioData
            onSave?(editingCard)
            do {
                try modelContext.save()
                AppNotificationManager.shared.refreshNotifications(using: modelContext)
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
            audioData: audioData,
            isSplitEvenly: !isManualInputMode,
            customShareAmount: isManualInputMode ? ownShare : 0
        )

        modelContext.insert(card)
        session.cards.append(card)
        onSave?(card)
        do {
            try modelContext.save()
            AppNotificationManager.shared.refreshNotifications(using: modelContext)
        } catch {
            print("RecordCardEditorView insert save error:", error.localizedDescription)
        }
        dismiss()
    }

    private var canPlayAudio: Bool {
        audioData != nil && !isRecording
    }

    private var hasAudioMemo: Bool {
        audioData != nil || isRecording
    }

    private var audioDisplayText: String {
        if !audioMessage.isEmpty {
            return audioMessage
        }
        if isPlayingAudio {
            return "音声を再生中"
        }
        if audioData != nil {
            return "音声メモあり"
        }
        return ""
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording(save: true)
            return
        }
        requestMicrophoneAccessAndStart()
    }

    private func requestMicrophoneAccessAndStart() {
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async {
                    guard granted else {
                        audioMessage = "マイクの許可が必要です"
                        return
                    }
                    startRecording()
                }
            }
        } else {
            let audioSession = AVAudioSession.sharedInstance()
            audioSession.requestRecordPermission { granted in
                DispatchQueue.main.async {
                    guard granted else {
                        audioMessage = "マイクの許可が必要です"
                        return
                    }
                    startRecording()
                }
            }
        }
    }

    private func startRecording() {
        stopAudioPlayback()

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try audioSession.setActive(true)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("record-card-\(UUID().uuidString).m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 12_000,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.isMeteringEnabled = true
            recorder.prepareToRecord()
            recorder.record()

            audioRecorder = recorder
            isRecording = true
            audioMessage = "録音中..."
            startAudioMetering()
        } catch {
            audioMessage = "録音を開始できませんでした"
            print("RecordCardEditorView startRecording error:", error.localizedDescription)
        }
    }

    private func stopRecording(save: Bool) {
        guard let recorder = audioRecorder else { return }
        recorder.stop()
        audioRecorder = nil
        isRecording = false
        stopAudioMetering()

        if save {
            do {
                let data = try Data(contentsOf: recorder.url)
                audioData = data
                audioMessage = "音声を保存しました"
            } catch {
                audioMessage = "音声の保存に失敗しました"
                print("RecordCardEditorView stopRecording save error:", error.localizedDescription)
            }
        }
    }

    private func toggleAudioPlayback() {
        if isPlayingAudio {
            stopAudioPlayback()
            return
        }
        startAudioPlayback()
    }

    private func startAudioPlayback() {
        guard let audioData else { return }
        do {
            let player = try AVAudioPlayer(data: audioData)
            audioPlayer = player
            player.prepareToPlay()
            player.play()
            isPlayingAudio = true
            audioMessage = "音声を再生中"

            DispatchQueue.main.asyncAfter(deadline: .now() + player.duration + 0.1) {
                if isPlayingAudio {
                    isPlayingAudio = false
                    audioMessage = "音声メモあり"
                }
            }
        } catch {
            audioMessage = "再生に失敗しました"
            print("RecordCardEditorView startAudioPlayback error:", error.localizedDescription)
        }
    }

    private func stopAudioPlayback() {
        audioPlayer?.stop()
        audioPlayer = nil
        if isPlayingAudio {
            isPlayingAudio = false
            audioMessage = audioData == nil ? "" : "音声メモあり"
        }
    }

    private func clearAudioMemo() {
        stopRecording(save: false)
        stopAudioPlayback()
        stopAudioMetering()
        audioData = nil
        audioMessage = "音声メモを削除しました"
    }

    private func startAudioMetering() {
        stopAudioMetering()
        audioMeterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
            guard let recorder = audioRecorder, recorder.isRecording else {
                stopAudioMetering()
                return
            }

            recorder.updateMeters()
            let averagePower = recorder.averagePower(forChannel: 0)
            let normalized = max(0, min((averagePower + 50) / 50, 1))
            audioMeterLevel = CGFloat(normalized)
        }
    }

    private func stopAudioMetering() {
        audioMeterTimer?.invalidate()
        audioMeterTimer = nil
        audioMeterLevel = 0
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            cameraAlertMessage = "この端末ではカメラを利用できません。"
            isShowingCameraAlert = true
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            isShowingCamera = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        isShowingCamera = true
                    } else {
                        cameraAlertMessage = "カメラの許可が必要です。設定アプリでカメラを許可してください。"
                        isShowingCameraAlert = true
                    }
                }
            }
        case .denied, .restricted:
            cameraAlertMessage = "カメラの許可がありません。設定アプリでカメラを許可してください。"
            isShowingCameraAlert = true
        @unknown default:
            cameraAlertMessage = "カメラを起動できませんでした。"
            isShowingCameraAlert = true
        }
    }
}

private struct RecordingWaveformView: View {
    let level: CGFloat
    private let barCount = 20
    private let barGradient = LinearGradient(
        colors: [
            Color(red: 1.00, green: 0.88, blue: 0.28).opacity(0.92),
            Color(red: 1.00, green: 0.74, blue: 0.02).opacity(0.98)
        ],
        startPoint: .bottom,
        endPoint: .top
    )

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate

            HStack(alignment: .center, spacing: 4) {
                ForEach(0..<barCount, id: \.self) { index in
                    waveformBar(index: index, time: t)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.black.opacity(0.22))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
        }
    }

    private func waveformBar(index: Int, time: TimeInterval) -> some View {
        let height = barHeight(for: index, time: time)

        return Capsule()
            .fill(barGradient)
            .frame(width: 5, height: height)
    }

    private func barHeight(for index: Int, time: TimeInterval) -> CGFloat {
        let pulse = (sin((time * 5.6) + Double(index) * 0.65) + 1) / 2
        let mixed = max(0.18, min(1.0, Double(level) * 0.72 + pulse * 0.42))
        return CGFloat(8 + mixed * 24)
    }
}

private struct SessionTimePalette {
    let top: Color
    let bottom: Color
    let glowA: Color
    let glowB: Color
    let chrome: Color
    let tabBar: Color
}

private func sessionCurrentPalette(date: Date = .now) -> SessionTimePalette {
    let hour = Calendar.current.component(.hour, from: date)

    if hour >= 5 && hour < 7 {
        return SessionTimePalette(
            top: Color(red: 0.54, green: 0.68, blue: 0.95),
            bottom: Color(red: 0.95, green: 0.73, blue: 0.52),
            glowA: Color(red: 1.00, green: 0.84, blue: 0.67).opacity(0.42),
            glowB: Color(red: 0.67, green: 0.82, blue: 1.00).opacity(0.38),
            chrome: Color(red: 0.30, green: 0.40, blue: 0.62),
            tabBar: Color(red: 0.86, green: 0.65, blue: 0.50)
        )
    }

    if hour >= 7 && hour < 18 {
        return SessionTimePalette(
            top: Color(red: 0.63, green: 0.82, blue: 1.00),
            bottom: Color(red: 0.72, green: 0.90, blue: 1.00),
            glowA: Color.white.opacity(0.30),
            glowB: Color(red: 0.60, green: 0.86, blue: 1.00).opacity(0.30),
            chrome: Color(red: 0.34, green: 0.54, blue: 0.78),
            tabBar: Color(red: 0.45, green: 0.66, blue: 0.86)
        )
    }

    return SessionTimePalette(
        top: Color(red: 0.08, green: 0.16, blue: 0.32),
        bottom: Color(red: 0.03, green: 0.09, blue: 0.20),
        glowA: Color(red: 0.27, green: 0.45, blue: 0.72).opacity(0.28),
        glowB: Color(red: 0.50, green: 0.28, blue: 0.62).opacity(0.20),
        chrome: Color(red: 0.10, green: 0.18, blue: 0.35),
        tabBar: Color(red: 0.10, green: 0.18, blue: 0.35)
    )
}

private struct SessionDynamicBackground: View {
    var body: some View {
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            let palette = sessionCurrentPalette()
            LinearGradient(colors: [palette.top, palette.bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            TimelineView(.animation) { context in
                let palette = sessionCurrentPalette(date: context.date)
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

private struct MorningArrivalOverlay: View {
    let progress: CGFloat

    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.67, green: 0.76, blue: 0.98),
                Color(red: 0.97, green: 0.79, blue: 0.58)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .opacity(Double(progress) * 0.68)
    }
}

private struct BeerRetreatBubbleOverlay: View {
    let progress: CGFloat

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                ZStack {
                    ForEach(0..<16, id: \.self) { index in
                        let cycle = ((t * 0.10) + Double(index) * 0.09).truncatingRemainder(dividingBy: 1.0)
                        let xBase = proxy.size.width * [0.10, 0.16, 0.24, 0.33, 0.42, 0.52, 0.61, 0.70, 0.79, 0.88][index % 10]
                        let y = proxy.size.height - CGFloat(cycle) * proxy.size.height * 0.9
                        Circle()
                            .fill(Color.white.opacity((1.0 - Double(progress)) * 0.35))
                            .frame(width: CGFloat(7 + (index % 4) * 4), height: CGFloat(7 + (index % 4) * 4))
                            .position(x: xBase + CGFloat(cos(t * 1.3 + Double(index)) * 10), y: y)
                    }
                }
            }
        }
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
