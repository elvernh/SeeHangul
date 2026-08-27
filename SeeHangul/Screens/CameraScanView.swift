//
//  CameraScanView.swift
//  SeeHangul
//
//  Screen 3 of the handoff. Full-bleed dark screen, point-and-hold to capture.
//  No tab bar here — this is a modal-ish flow.
//

import SwiftUI

struct CameraScanView: View {
    @Environment(AppState.self) private var album
    @Environment(\.dismiss) private var dismiss

    /// Raised when the sheet's "Details" is tapped. The camera closes behind
    /// it: the word-detail screen belongs to the album's stack, so there is
    /// only ever one of it.
    var onOpenDetail: (Word) -> Void = { _ in }

    @State private var camera = CameraSession()
    @State private var scan = ScanFlowModel()
    @State private var live = LiveLabelModel()
    @State private var toast: ToastMessage?

    /// The pins only own the viewfinder while nothing else does — a hold, a
    /// captured word, or the sheet all take it back.
    private var isShowingPins: Bool {
        scan.phase == .idle && !scan.isShowingSheet
    }

    var body: some View {
        ZStack {
            feed

            livePins

            reticle

            VStack(spacing: 0) {
                topRow
                Spacer()
            }

            if (scan.hasCaptured || scan.phase == .missed) && !scan.isShowingSheet {
                mascotMoment
            }

            bottomBar

            if let toast {
                ToastView(message: toast)
                    .padding(.horizontal, 22)
                    .padding(.bottom, 122)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if scan.isShowingSheet, let word = scan.word {
                ScanResultSheet(word: word,
                                capture: scan.capture,
                                onSave: { save(word) },
                                onDetails: openDetail,
                                onDismiss: { scan.dismissSheet() })
                    .transition(.opacity)
            }
        }
        .background(Color.ink)
        .statusBarHidden(false)
        .toolbar(.hidden, for: .navigationBar)
        .animation(.easeOut(duration: 0.25), value: scan.phase)
        .animation(.spring(response: 0.42, dampingFraction: 0.88), value: scan.isShowingSheet)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: toast)
        .task {
            await camera.start()
            switch camera.status {
            case .running:
                live.start(camera: camera)
            case .unavailable:
                // No camera on this device — drift the demo pins so the overlay
                // is still there to look at in the simulator and the UI tests.
                live.startDemo()
            case .idle, .denied:
                // Nothing to label, and a pin over the "access is off" notice
                // would only be a lie.
                break
            }
        }
        .onChange(of: isShowingPins) { _, showing in
            camera.setLiveDetection(showing)
        }
        .onDisappear {
            scan.reset()
            live.stop()
            camera.stop()
        }
    }

    // MARK: - Feed

    @ViewBuilder
    private var feed: some View {
        if camera.status == .running {
            CameraPreview(session: camera.session)
                .ignoresSafeArea()
        } else {
            CameraFeedPlaceholder()
                .ignoresSafeArea()
                .overlay(alignment: .center) {
                    if camera.status == .denied {
                        deniedNotice
                    }
                }
        }
    }

    private var deniedNotice: some View {
        VStack(spacing: 10) {
            Text("Camera access is off")
                .font(AppFont.display(20))
                .foregroundStyle(Color.bg)
            Text("Turn it back on in Settings and Ssiat can start naming things again.")
                .font(AppFont.ui(13))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.bg.opacity(0.6))
                .frame(maxWidth: 240)
        }
    }

    // MARK: - Live labels

    /// One card per object Vision is currently naming, glued to where it sits
    /// in the feed. Tapping one skips the hold and opens the word.
    private var livePins: some View {
        GeometryReader { proxy in
            let geometry = PreviewGeometry(viewSize: proxy.size, frameSize: live.frameSize)

            if geometry.isUsable {
                let anchors = geometry.pinAnchors(forVision: live.tracks.map(\.bounds))

                ZStack(alignment: .topLeading) {
                    ForEach(Array(zip(live.tracks, anchors)), id: \.0.id) { track, anchor in
                        ObjectLabelPin(word: track.word,
                                       showsRomanization: album.romanizationEnabled,
                                       isSaved: album.isSaved(track.word)) {
                            scan.present(track.word, camera: camera)
                        }
                        .position(anchor)
                        .transition(.opacity.combined(with: .scale(scale: 0.86)))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .opacity(isShowingPins ? 1 : 0)
        .allowsHitTesting(isShowingPins)
        .animation(.easeOut(duration: 0.2), value: isShowingPins)
    }

    // MARK: - Reticle

    private var reticle: some View {
        GeometryReader { proxy in
            let geometry = PreviewGeometry(viewSize: proxy.size, frameSize: live.frameSize)

            // Keep the original viewfinder visible until the detector has
            // supplied the frame dimensions needed to map its scan region.
            let fallbackSize: CGFloat = 186
            let fallbackRect = CGRect(x: (proxy.size.width - fallbackSize) / 2,
                                      y: proxy.size.height * 0.4 - fallbackSize / 2,
                                      width: fallbackSize,
                                      height: fallbackSize)
            let resolvedRect = geometry.isUsable
                ? geometry.rect(fromVision: ScanReticle.visionRect)
                : fallbackRect
            let labelPadding = resolvedRect.width * 0.1

            ZStack {
                RoundedRectangle(cornerRadius: ScanReticle.cornerRadius, style: .continuous)
                    .strokeBorder(Color.bg.opacity(0.35),
                                  style: StrokeStyle(lineWidth: 2.5,
                                                     lineCap: .round,
                                                     dash: [7, 7]))

                // Fills over the hold, then stays for the captured word.
                RoundedRectangle(cornerRadius: ScanReticle.cornerRadius, style: .continuous)
                    .strokeBorder(Color.brand, lineWidth: 3)
                    .padding(-3)
                    .scaleEffect(scan.isHolding || scan.hasCaptured ? 1 : 0.55)
                    .opacity(scan.isHolding || scan.hasCaptured ? 1 : 0)
                    .animation(.easeOut(duration: 0.85), value: scan.isHolding)
                    .animation(.easeOut(duration: 0.3), value: scan.hasCaptured)

                centerLabel
                    .padding(.horizontal, labelPadding)
                    .shadow(color: Color.ink.opacity(0.35), radius: 6, y: 1)
            }
            .frame(width: resolvedRect.width, height: resolvedRect.height)
            .position(x: resolvedRect.midX, y: resolvedRect.midY)
        }
    }

    @ViewBuilder
    private var centerLabel: some View {
        if scan.hasCaptured, let word = scan.word {
            VStack(spacing: 0) {
                // Keep a four-syllable word on one line inside the square;
                // shrink rather than wrap or clip.
                Text(word.hangul)
                    .font(AppFont.hangul(54))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .foregroundStyle(Color.bg)

                Spacer().frame(height: 8)

                if album.romanizationEnabled {
                    Text(word.romanization)
                        .font(AppFont.ui(13, .semibold))
                        .foregroundStyle(Color.accent200)
                        .padding(.bottom, 2)
                }

                Text(word.gloss)
                    .font(AppFont.ui(15))
                    .foregroundStyle(Color.bg.opacity(0.6))
            }
        } else if scan.phase != .idle || live.tracks.isEmpty {
            // The pins say "there is something here" better than the hint does,
            // so it stands down while any are up.
            Text(scan.holdHint)
                .font(AppFont.ui(12, .semibold))
                .tracking(1.2)
                .lineSpacing(6)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.bg.opacity(0.55))
                .frame(maxWidth: 150)
        }
    }

    // MARK: - Top row

    private var topRow: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.bg)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial.opacity(0.6), in: Circle())
                    .background(Color.bg.opacity(0.16), in: Circle())
                    .contentShape(Circle())
            }
            .accessibilityLabel("Back")

            Spacer()

            romanizationPill
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    private var romanizationPill: some View {
        @Bindable var album = album

        return Button {
            album.romanizationEnabled.toggle()
        } label: {
            Text(album.romanizationEnabled ? "ROMANIZATION ON" : "ROMANIZATION OFF")
                .font(AppFont.ui(11, .bold))
                .foregroundStyle(album.romanizationEnabled ? Color.neutral100 : Color.bg.opacity(0.7))
                .padding(.horizontal, 15)
                .padding(.vertical, 10)
                .background {
                    if album.romanizationEnabled {
                        Capsule().fill(Color.brand)
                    } else {
                        Capsule().fill(Color.bg.opacity(0.16)).background(.ultraThinMaterial, in: Capsule())
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Mascot moment

    private var mascotMoment: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Mascot(expression: scan.phase == .missed ? .oops : .excited,
                   loop: scan.phase == .missed ? .breathe : .jump,
                   size: 112)

            SpeechBubble {
                Text(scan.phase == .missed
                     ? "Nothing I know yet. Try getting a little closer."
                     : "Found one! Save it before it gets away.")
                    .font(AppFont.ui(13, .semibold))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: 168, alignment: .leading)
            }
            .padding(.bottom, 26)

            Spacer(minLength: 0)
        }
        .padding(.leading, 12)
        .padding(.bottom, 148)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottomLeading)))
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("TODAY")
                    .font(AppFont.ui(10, .semibold))
                    .tracking(1)
                    .foregroundStyle(Color.bg.opacity(0.5))
                Text("\(album.todayCount) of 5 objects today")
                    .font(AppFont.ui(13, .bold))
                    .foregroundStyle(Color.bg)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.bg.opacity(0.12))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }

            shutter
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 44)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private var shutter: some View {
        ZStack {
            Circle()
                .fill(Color.bg.opacity(0.22))
                .frame(width: 80, height: 80)

            Circle()
                .fill(Color.bg)
                .frame(width: scan.isHolding ? 44 : 58, height: scan.isHolding ? 44 : 58)
                .animation(.easeInOut(duration: 0.25), value: scan.isHolding)
        }
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !scan.isHolding, !scan.hasCaptured else { return }
                    scan.beginHold(camera: camera, album: album)
                }
                .onEnded { _ in
                    scan.endHold()
                }
        )
        .accessibilityLabel("Shutter")
        .accessibilityHint("Hold on any object to read it")
    }

    // MARK: - Saving

    private func save(_ word: Word) {
        let didSave = album.save(word, photo: scan.capture)
        scan.dismissSheet()

        guard didSave else { return }
        SpeechPlayer.shared.speak(word.hangul)
        showToast(.init(text: "\(word.hangul) saved · +\(AppState.saveReward) XP"))
    }

    // MARK: - Details

    /// Leave the camera for the word's own screen. The capture goes with it so
    /// the hero shows the learner's photo even before they save the word.
    private func openDetail(_ word: Word) {
        album.rememberScan(of: word, capture: scan.capture)
        scan.dismissSheet()
        onOpenDetail(word)
        dismiss()
    }

    private func showToast(_ message: ToastMessage) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            if toast == message { toast = nil }
        }
    }
}

#Preview {
    CameraScanView()
        .environment(AppState())
}
