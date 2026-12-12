import BotAnimations
import SwiftUI

enum StudioTheme {
    static let background = Color(red: 0.062, green: 0.056, blue: 0.117)
    static let panel = Color(red: 0.097, green: 0.086, blue: 0.168)
    static let paper = Color(red: 0.96, green: 0.95, blue: 1)
    static let secondary = Color(red: 0.71, green: 0.69, blue: 0.81)
    static let accent = Color(red: 0.76, green: 0.65, blue: 1)
    static let indigo = Color(red: 0.39, green: 0.27, blue: 0.86)
    static let mint = Color(red: 0.50, green: 0.92, blue: 0.76)
    static let border = Color.white.opacity(0.10)
}

enum StudioMascot: String, CaseIterable, Identifiable {
    case orbit, pebble, spark, droplet
    case dome, doubleDome, bean, rosette
    case ghost
    case beacon, sprout, tuft

    static let murmurModels: [Self] = [.beacon, .sprout, .tuft]
    static let standardModels = allCases.filter { !murmurModels.contains($0) }

    var id: Self { self }

    var title: String {
        switch self {
        case .orbit: "Orbit"
        case .pebble: "Galet"
        case .spark: "Étincelle"
        case .droplet: "Goutte"
        case .dome, .doubleDome, .bean, .rosette,
             .ghost,
             .beacon, .sprout, .tuft: shape.title
        }
    }

    var subtitle: String {
        switch self {
        case .orbit: "Ovale incliné"
        case .pebble: "Galet rond"
        case .spark: "Étoile souple"
        case .droplet: "Goutte courbée"
        case .dome: "Courbe souple"
        case .doubleDome: "Deux sommets"
        case .bean: "Courbe creusée"
        case .rosette: "Contour fleuri"
        case .ghost: "Base ondulée"
        case .beacon: "Antenne ronde"
        case .sprout: "Deux feuilles"
        case .tuft: "Mèche souple"
        }
    }

    var shape: StudioShape {
        switch self {
        case .orbit: .orbit
        case .pebble: .pebble
        case .spark: .spark
        case .droplet: .droplet
        case .dome: .dome
        case .doubleDome: .doubleDome
        case .bean: .bean
        case .rosette: .rosette
        case .ghost: .ghost
        case .beacon: .beacon
        case .sprout: .sprout
        case .tuft: .tuft
        }
    }

    var style: BotStyle {
        switch self {
        case .orbit: .orbit
        case .pebble: .pebble
        case .spark: .spark
        case .droplet: .droplet
        case .dome: .dome
        case .doubleDome: .doubleDome
        case .bean: .bean
        case .rosette: .rosette
        case .ghost: .ghost
        case .beacon: .beacon
        case .sprout: .sprout
        case .tuft: .tuft
        }
    }
}

enum StudioGesture: Equatable {
    case eyes(BotEyeAnimation)
    case body(BotBodyAnimation)

    var title: String {
        switch self {
        case .eyes(let animation): animation.title
        case .body(let animation): animation.title
        }
    }

    var duration: TimeInterval {
        switch self {
        case .eyes(let animation): animation.duration
        case .body(let animation): animation.duration
        }
    }
}

struct MascotStage: View {
    let draft: StudioDraft
    let state: BotState
    let intensity: Double
    let expression: BotExpression
    let eyeAction: BotEyeAction?
    let bodyAction: BotBodyAction?
    let idleMotion: Double
    let blinkSpeed: Double
    let isFrozen: Bool
    let animationPreview: BotAnimationPreview?
    let gaze: BotGaze?
    let tracksPointer: Bool
    let updateGaze: (BotGaze?) -> Void
    let height: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isLoading: Bool { state == .loading }
    private var acceptsGaze: Bool { tracksPointer && !isLoading && !isFrozen && animationPreview == nil }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let mascotSize = min(size.width * 0.87, size.height * 0.84)
            let shape = RoundedRectangle(cornerRadius: 22)
            let style = draft.style
            let tint = style.bodyFill.primaryColor

            ZStack {
                shape.fill(StudioTheme.panel)
                RadialGradient(
                    colors: [tint.opacity(0.23), tint.opacity(0.06), .clear],
                    center: .init(x: 0.5, y: 0.50),
                    startRadius: 15,
                    endRadius: max(size.width, size.height) * 0.66
                )

                StageOrbits(tint: tint)
                    .accessibilityHidden(true)

                Ellipse()
                    .fill(.black.opacity(0.34))
                    .frame(width: mascotSize * 0.49, height: 22)
                    .blur(radius: 13)
                    .offset(y: mascotSize * 0.34)
                    .opacity(isLoading ? 0 : 1)
                    .animation(reduceMotion || isFrozen ? nil : .easeInOut(duration: 0.3), value: isLoading)
                    .accessibilityHidden(true)

                BotView(
                    style: style,
                    state: state,
                    gaze: gaze,
                    intensity: intensity,
                    expression: expression,
                    eyeAction: eyeAction,
                    bodyAction: bodyAction,
                    idleMotion: idleMotion,
                    blinkSpeed: blinkSpeed,
                    isFrozen: isFrozen,
                    animationPreview: animationPreview
                )
                .frame(width: mascotSize, height: mascotSize)
                .offset(y: 8)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(draft.isCustomized ? "Mascotte personnalisée" : draft.preset.title)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(StudioTheme.paper)
                    Text(draft.isCustomized ? draft.shape.title : draft.preset.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(StudioTheme.secondary)

                    Spacer(minLength: 0)

                    Label(status.title, systemImage: status.symbol)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(StudioTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(tint.opacity(0.24)) }
            .contentShape(shape)
            #if os(macOS)
            .onContinuousHover { phase in
                guard acceptsGaze else { return }
                switch phase {
                case .active(let location): look(at: location, in: size, mascotSize: mascotSize)
                case .ended: updateGaze(nil)
                }
            }
            #else
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { look(at: $0.location, in: size, mascotSize: mascotSize) }
                    .onEnded { _ in
                        if acceptsGaze { updateGaze(nil) }
                    },
                including: acceptsGaze ? .all : .none
            )
            #endif
        }
        .frame(height: height)
    }

    private var status: (title: LocalizedStringKey, symbol: String) {
        if isFrozen { return ("Mascotte figée", "pause.circle") }
        if isLoading { return ("Chargement en cours", "ellipsis") }
        if animationPreview != nil { return ("Aperçu du geste", "film") }
        if tracksPointer { return (gazeHint, "scope") }
        return gaze == nil ? ("Regard automatique", "eye") : ("Regard sur cible fixe", "scope")
    }

    private var gazeHint: LocalizedStringKey {
        #if os(macOS)
        "Survolez pour diriger le regard"
        #else
        "Glissez pour diriger le regard"
        #endif
    }

    private func look(at location: CGPoint, in size: CGSize, mascotSize: CGFloat) {
        guard acceptsGaze else { return }
        let range = max(1, mascotSize * 0.36)
        updateGaze(BotGaze(
            x: (location.x - size.width / 2) / range,
            y: (location.y - size.height / 2 - 8) / range
        ))
    }
}

private struct StageOrbits: View {
    let tint: Color

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2 + 8)
            let radius = min(size.width, size.height) * 0.415
            let spacing: CGFloat = 23
            var dotGrid = Path()

            for x in stride(from: spacing / 2, to: size.width, by: spacing) {
                for y in stride(from: spacing / 2, to: size.height, by: spacing) {
                    dotGrid.addEllipse(in: CGRect(x: x, y: y, width: 1.4, height: 1.4))
                }
            }
            context.fill(dotGrid, with: .color(.white.opacity(0.13)))

            for factor in [0.80, 1.0] {
                let ringRadius = radius * factor
                let rect = CGRect(
                    x: center.x - ringRadius,
                    y: center.y - ringRadius,
                    width: ringRadius * 2,
                    height: ringRadius * 2
                )
                context.stroke(
                    Path(ellipseIn: rect),
                    with: .color(tint.opacity(factor == 1 ? 0.31 : 0.17)),
                    style: StrokeStyle(lineWidth: 1, dash: factor == 1 ? [2, 6] : [])
                )
            }

            let markers: [(angle: Double, size: CGFloat)] = [(-0.74, 4), (0.63, 2.4), (3.53, 2.8)]
            for marker in markers {
                let x = center.x + radius * cos(marker.angle)
                let y = center.y + radius * sin(marker.angle)
                let rect = CGRect(x: x - marker.size / 2, y: y - marker.size / 2, width: marker.size, height: marker.size)
                context.fill(Path(ellipseIn: rect), with: .color(tint.opacity(0.82)))
            }
        }
    }
}

struct AnimationControls: View {
    @Binding var state: BotState
    @Binding var intensity: Double
    @Binding var idleMotion: Double
    @Binding var isFrozen: Bool
    let performGesture: (StudioGesture) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $isFrozen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mode figé")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(StudioTheme.paper)
                    Text("Suspend les animations pour économiser de l’énergie.")
                        .font(.caption)
                        .foregroundStyle(StudioTheme.secondary)
                }
            }
            .toggleStyle(.switch)
            .tint(StudioTheme.accent)
            .accessibilityLabel("Mode figé")
            .accessibilityHint("Suspend les animations pour économiser de l’énergie.")

            StudioGestureControls(title: "Gestes du corps", state: state, isFrozen: isFrozen) {
                ForEach(BotBodyAnimation.allCases, id: \.self) { animation in
                    StudioGestureButton(title: animation.title) {
                        performGesture(.body(animation))
                    }
                }
            }

            Divider()

            motionSlider(
                "Mobilité au repos",
                value: $idleMotion,
                formattedValue: Text(idleMotion, format: .number.precision(.fractionLength(2)))
            )
            .onChange(of: idleMotion) {
                if state != .idle && state != .resting {
                    state = .idle
                }
            }

            VStack(spacing: 5) {
                ForEach(BotState.allCases, id: \.self) { option in
                    stateButton(option)
                }
            }

            Rectangle()
                .fill(StudioTheme.border)
                .frame(height: 1)
                .accessibilityHidden(true)

            motionSlider(
                "Intensité de la parole",
                value: $intensity,
                formattedValue: Text(intensity, format: .percent.precision(.fractionLength(0)))
            )
            .onChange(of: intensity) { state = .speaking }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func motionSlider(_ title: LocalizedStringKey, value: Binding<Double>, formattedValue: Text) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                formattedValue.monospacedDigit()
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(StudioTheme.secondary)
            .accessibilityHidden(true)

            Slider(value: value, in: 0...1) {
                Text(title)
            }
            .labelsHidden()
            .accessibilityValue(formattedValue)
            .tint(StudioTheme.accent)
        }
    }

    private func stateButton(_ option: BotState) -> some View {
        let isSelected = state == option

        return Button {
            state = option
        } label: {
            HStack(spacing: 11) {
                Image(systemName: option.symbol)
                    .frame(width: 19)
                    .foregroundStyle(isSelected ? StudioTheme.accent : StudioTheme.secondary)
                    .accessibilityHidden(true)

                Text(option.title)
                    .foregroundStyle(StudioTheme.paper)

                Spacer(minLength: 5)

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(StudioTheme.accent)
                        .accessibilityHidden(true)
                }
            }
            .font(.subheadline.weight(isSelected ? .semibold : .medium))
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .frame(minHeight: 35)
            .background(isSelected ? StudioTheme.accent.opacity(0.13) : Color.clear, in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct StudioGestureControls<Content: View>: View {
    let title: LocalizedStringKey
    let state: BotState
    let isFrozen: Bool
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let disabledReason = gesturesDisabledReason
        let column = GridItem(.flexible(), spacing: 6)
        let columns = Array(repeating: column, count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)

        VStack(alignment: .leading, spacing: 11) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(StudioTheme.secondary)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: columns, spacing: 6) {
                content
            }
            .disabled(disabledReason != nil)
            .opacity(disabledReason == nil ? 1 : 0.45)

            if let disabledReason {
                Text(disabledReason)
                    .font(.footnote)
                    .foregroundStyle(StudioTheme.secondary)
            }
        }
    }

    private var gesturesDisabledReason: LocalizedStringKey? {
        if reduceMotion { return "Gestes désactivés par le réglage Réduire les animations." }
        if isFrozen { return "La mascotte est figée." }
        if state == .loading { return "Changez de mouvement pour essayer les gestes." }
        return nil
    }
}

struct StudioGestureButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: "play.fill")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(StudioTheme.accent)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(StudioTheme.paper)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .background(StudioTheme.background.opacity(0.64), in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(StudioTheme.border)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension BotBodyAnimation {
    var title: String {
        switch self {
        case .jump: "Saut sur place"
        case .spinningJump: "Saut avec rotation"
        case .salto: "Salto"
        case .doubleSpin: "Double rotation"
        case .nod: "Dire oui"
        case .shakeHead: "Dire non"
        case .greet: "Saluer"
        case .celebrate: "Célébrer"
        }
    }
}

private extension BotState {
    var title: String {
        switch self {
        case .idle: "Au repos"
        case .listening: "À l’écoute"
        case .thinking: "Réflexion"
        case .speaking: "Parole"
        case .reading: "Lecture"
        case .happy: "Joie"
        case .sad: "Tristesse"
        case .surprised: "Surprise"
        case .resting: "Sommeil"
        case .loading: "Chargement"
        }
    }

    var symbol: String {
        switch self {
        case .idle: "wind"
        case .listening: "ear"
        case .thinking: "ellipsis.bubble"
        case .speaking: "waveform"
        case .reading: "book"
        case .happy: "sun.max"
        case .sad: "cloud.rain"
        case .surprised: "exclamationmark.circle"
        case .resting: "moon.zzz"
        case .loading: "ellipsis"
        }
    }
}

struct MascotCard: View {
    let mascot: StudioMascot
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        let tint = mascot.style.bodyColor
        let shape = RoundedRectangle(cornerRadius: 15)

        Button(action: select) {
            HStack(spacing: 9) {
                BotView(style: mascot.style, isAnimated: false)
                    .frame(width: 47, height: 47)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 11))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(mascot.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(StudioTheme.paper)
                    Text(mascot.subtitle)
                        .font(.caption)
                        .foregroundStyle(StudioTheme.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 75)
            .background(isSelected ? tint.opacity(0.13) : StudioTheme.panel, in: shape)
            .overlay { shape.strokeBorder(isSelected ? tint.opacity(0.66) : StudioTheme.border) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
