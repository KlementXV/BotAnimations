import BotAnimations
import SwiftUI

#if os(macOS)
import AppKit
#else
import UIKit
#endif

struct StudioView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.self) private var environment
    @State private var draft = StudioDraft(preset: .orbit)
    @State private var tab = StudioInspectorTab.movement
    @State private var state = BotState.idle
    @State private var expression = BotExpression.automatic
    @State private var eyeAction: BotEyeAction?
    @State private var bodyAction: BotBodyAction?
    @State private var selectedGesture: StudioGesture?
    @State private var gesturePreview: StudioGesturePreview?
    @State private var gazeMode = StudioGazeMode.interactive
    @State private var pointerGaze: BotGaze?
    @State private var fixedGazeX = 0.0
    @State private var fixedGazeY = 0.0
    @State private var intensity = 0.65
    @State private var idleMotion = 0.5
    @State private var blinkSpeed = 1.0
    @State private var isFrozen = false
    @State private var copied = false

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width >= 850 && !dynamicTypeSize.isAccessibilitySize

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header

                    if wide {
                        HStack(alignment: .top, spacing: 16) {
                            stage(height: 414)
                            inspector.frame(width: 330)
                        }
                    } else {
                        VStack(spacing: 16) {
                            stage(height: 354)
                            inspector
                        }
                    }

                    gallery("Mascottes inspirées de Murmur", mascots: StudioMascot.murmurModels, wide: wide)
                    gallery("Modèles de mascottes", mascots: StudioMascot.standardModels, wide: wide)
                }
                .frame(maxWidth: 1120)
                .padding(.horizontal, wide ? 42 : 20)
                .padding(.top, headerPadding)
                .padding(.bottom, 30)
                .frame(maxWidth: .infinity)
            }
        }
        .background {
            StudioTheme.background.ignoresSafeArea()
            RadialGradient(
                colors: [StudioTheme.indigo.opacity(0.13), .clear],
                center: .topLeading,
                startRadius: 30,
                endRadius: 800
            )
            .ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .onChange(of: draft) { copied = false }
        .onChange(of: state) {
            copied = false
            if state == .loading {
                pointerGaze = nil
                closePreview()
            }
        }
        .onChange(of: reduceMotion) {
            if reduceMotion { closePreview() }
        }
        .onChange(of: expression) { copied = false }
        .onChange(of: intensity) { copied = false }
        .onChange(of: idleMotion) { copied = false }
        .onChange(of: blinkSpeed) { copied = false }
        .onChange(of: gazeMode) {
            copied = false
            pointerGaze = nil
        }
        .onChange(of: fixedGaze) { copied = false }
        .onChange(of: gesturePreview) { copied = false }
        .onChange(of: isFrozen) {
            copied = false
            pointerGaze = nil
            if isFrozen, let gesturePreview {
                seekPreview(to: gesturePreview.elapsed(at: Date()))
            }
        }
        .task(id: copied) {
            guard copied else { return }
            do {
                try await Task.sleep(for: .seconds(2))
                copied = false
            } catch {
                // Changing the snippet cancels the previous copy feedback.
            }
        }
    }

    private var headerPadding: CGFloat {
        #if os(macOS)
        47
        #else
        14
        #endif
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 16) {
                brand
                Spacer(minLength: 10)
                copyButton
            }

            VStack(alignment: .leading, spacing: 14) {
                brand
                copyButton
            }
        }
    }

    private var brand: some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .fill(LinearGradient(colors: [Color(red: 0.62, green: 0.47, blue: 1), StudioTheme.indigo], startPoint: .topLeading, endPoint: .bottomTrailing))

                HStack(spacing: 4) {
                    Capsule().frame(width: 5, height: 12)
                    Capsule().frame(width: 5, height: 12)
                }
                .foregroundStyle(StudioTheme.paper)
                .rotationEffect(.degrees(-12))
            }
            .frame(width: 49, height: 49)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text("Bot Studio")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(StudioTheme.paper)
                    .accessibilityAddTraits(.isHeader)
                Text("Laboratoire d’animation SwiftUI")
                    .font(.subheadline)
                    .foregroundStyle(StudioTheme.secondary)
            }
        }
    }

    private var copyButton: some View {
        Button(action: copyExample) {
            Label(copied ? "Copié" : "Copier le code", systemImage: copied ? "checkmark" : "chevron.left.forwardslash.chevron.right")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(StudioTheme.panel, in: RoundedRectangle(cornerRadius: 11))
                .overlay {
                    RoundedRectangle(cornerRadius: 11)
                        .strokeBorder(StudioTheme.border)
                }
        }
        .buttonStyle(.plain)
        .foregroundStyle(copied ? StudioTheme.mint : StudioTheme.paper)
        .help("Copier l’exemple SwiftUI avec les réglages actuels")
    }

    private func stage(height: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: gesturePreview?.startedAt == nil)) { timeline in
            let elapsed = gesturePreview?.elapsed(at: timeline.date)
            let hasFinished = gesturePreview.map { (elapsed ?? 0) >= $0.gesture.duration } ?? false

            VStack(spacing: 10) {
                MascotStage(
                    draft: draft,
                    state: state,
                    intensity: intensity,
                    expression: expression,
                    eyeAction: gesturePreview == nil ? eyeAction : gesturePreview?.eyeAction,
                    bodyAction: gesturePreview == nil ? bodyAction : gesturePreview?.bodyAction,
                    idleMotion: idleMotion,
                    blinkSpeed: blinkSpeed,
                    isFrozen: isFrozen,
                    animationPreview: elapsed.map { BotAnimationPreview(elapsed: $0) },
                    gaze: gazeMode == .interactive ? pointerGaze : fixedGaze,
                    tracksPointer: gazeMode == .interactive,
                    updateGaze: { pointerGaze = $0 },
                    height: height
                )
                .animation(reduceMotion || isFrozen ? nil : .easeInOut(duration: 0.28), value: draft.preset)

                if let selectedGesture, state != .loading, !reduceMotion {
                    gestureControls(for: selectedGesture, elapsed: elapsed)
                }
            }
            .onChange(of: hasFinished) { _, finished in
                if finished, let gesturePreview {
                    seekPreview(to: gesturePreview.gesture.duration)
                }
            }
        }
    }

    private var fixedGaze: BotGaze? {
        gazeMode == .fixed ? BotGaze(x: fixedGazeX, y: fixedGazeY) : nil
    }

    private func gestureControls(for gesture: StudioGesture, elapsed: TimeInterval?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(gesture.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(StudioTheme.paper)
                Spacer(minLength: 8)

                if elapsed == nil {
                    Button("Examiner le geste") {
                        pointerGaze = nil
                        gesturePreview = StudioGesturePreview(gesture: gesture)
                    }
                } else {
                    Button("Revenir au direct", action: closePreview)
                }
            }

            if let elapsed, let gesturePreview {
                Button {
                    if gesturePreview.startedAt == nil {
                        self.gesturePreview?.start(at: Date())
                    } else {
                        seekPreview(to: gesturePreview.elapsed(at: Date()))
                    }
                } label: {
                    if gesturePreview.startedAt == nil {
                        Label("Lecture ×0,25", systemImage: "play.fill")
                    } else {
                        Label("Pause", systemImage: "pause.fill")
                    }
                }

                StudioSlider(
                    "Position dans le geste",
                    value: Binding(get: { elapsed }, set: { seekPreview(to: $0) }),
                    range: 0...gesture.duration,
                    display: .seconds
                )
            }
        }
        .font(.footnote.weight(.semibold))
        .buttonStyle(.borderless)
        .foregroundStyle(StudioTheme.accent)
        .tint(StudioTheme.accent)
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(StudioTheme.panel, in: RoundedRectangle(cornerRadius: 12))
        .disabled(isFrozen)
    }

    private func playGesture(_ gesture: StudioGesture) {
        if gesturePreview != nil { closePreview() }
        selectedGesture = gesture
        switch gesture {
        case .eyes(let animation): eyeAction = BotEyeAction(animation)
        case .body(let animation): bodyAction = BotBodyAction(animation)
        }
    }

    private func closePreview() {
        gesturePreview = nil
        eyeAction = nil
        bodyAction = nil
    }

    private func seekPreview(to elapsed: TimeInterval) {
        guard var gesturePreview else { return }
        gesturePreview.anchorTime = elapsed
        gesturePreview.startedAt = nil
        self.gesturePreview = gesturePreview
    }

    private var inspector: some View {
        StudioInspector(
            tab: $tab,
            draft: $draft,
            state: $state,
            intensity: $intensity,
            idleMotion: $idleMotion,
            blinkSpeed: $blinkSpeed,
            isFrozen: $isFrozen,
            expression: $expression,
            gazeMode: $gazeMode,
            fixedGazeX: $fixedGazeX,
            fixedGazeY: $fixedGazeY,
            performGesture: playGesture
        )
    }

    private func gallery(_ title: String, mascots: [StudioMascot], wide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(StudioTheme.paper)
                .accessibilityAddTraits(.isHeader)

            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 12),
                count: min(mascots.count, wide ? 5 : (dynamicTypeSize.isAccessibilitySize ? 1 : 2))
            )
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(mascots) { option in
                    MascotCard(mascot: option, isSelected: option == draft.preset) {
                        guard option != draft.preset else { return }
                        draft = StudioDraft(preset: option)
                    }
                }
            }
        }
    }

    private func copyExample() {
        var previewEnvironment = environment
        previewEnvironment.colorScheme = .dark
        let preview = gesturePreview.map { (gesture: $0.gesture, elapsed: $0.elapsed(at: Date())) }
        let snippet = draft.snippet(
            state: state,
            gaze: fixedGaze,
            expression: expression,
            intensity: intensity,
            idleMotion: idleMotion,
            blinkSpeed: blinkSpeed,
            isFrozen: isFrozen,
            gesturePreview: preview,
            environment: previewEnvironment
        )

        #if os(macOS)
        NSPasteboard.general.clearContents()
        copied = NSPasteboard.general.setString(snippet, forType: .string)
        #else
        UIPasteboard.general.string = snippet
        copied = true
        #endif
    }
}

private struct StudioGesturePreview: Equatable {
    private static let rate = 0.25

    let gesture: StudioGesture
    let eyeAction: BotEyeAction?
    let bodyAction: BotBodyAction?
    var startedAt: Date?
    var anchorTime: TimeInterval = 0

    init(gesture: StudioGesture) {
        self.gesture = gesture
        switch gesture {
        case .eyes(let animation):
            eyeAction = BotEyeAction(animation)
            bodyAction = nil
        case .body(let animation):
            eyeAction = nil
            bodyAction = BotBodyAction(animation)
        }
    }

    func elapsed(at date: Date) -> TimeInterval {
        guard let startedAt else { return anchorTime }
        return min(gesture.duration, anchorTime + max(0, date.timeIntervalSince(startedAt)) * Self.rate)
    }

    mutating func start(at date: Date) {
        if anchorTime >= gesture.duration { anchorTime = 0 }
        startedAt = date
    }
}
