import BotAnimations
import SwiftUI

enum StudioInspectorTab: String, CaseIterable {
    case movement, style, eyes

    var title: String {
        switch self {
        case .movement: "Mouvement"
        case .style: "Style"
        case .eyes: "Yeux"
        }
    }
}

struct StudioInspector: View {
    @Binding var tab: StudioInspectorTab
    @Binding var draft: StudioDraft
    @Binding var state: BotState
    @Binding var intensity: Double
    @Binding var idleMotion: Double
    @Binding var blinkSpeed: Double
    @Binding var isFrozen: Bool
    @Binding var expression: BotExpression
    @Binding var gazeMode: StudioGazeMode
    @Binding var fixedGazeX: Double
    @Binding var fixedGazeY: Double
    let performGesture: (StudioGesture) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            tabs

            switch tab {
            case .movement:
                AnimationControls(
                    state: $state,
                    intensity: $intensity,
                    idleMotion: $idleMotion,
                    isFrozen: $isFrozen,
                    performGesture: performGesture
                )
            case .style:
                styleControls
            case .eyes:
                eyesControls
            }
        }
        .padding(17)
        .frame(maxWidth: .infinity, minHeight: 414, alignment: .topLeading)
        .background(StudioTheme.panel, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(StudioTheme.border)
                .allowsHitTesting(false)
        }
    }

    private var tabs: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 3)) : AnyLayout(HStackLayout(spacing: 3))

        return layout {
            ForEach(StudioInspectorTab.allCases, id: \.self) { option in
                let selected = option == tab
                Button {
                    tab = option
                } label: {
                    Text(option.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected ? StudioTheme.paper : StudioTheme.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(selected ? StudioTheme.accent.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(StudioTheme.background.opacity(0.68), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Réglages de la mascotte")
    }

    private var styleControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            menu("Silhouette", selection: $draft.shape) {
                ForEach(StudioShape.allCases, id: \.self) { shape in
                    Text(shape.title).tag(shape)
                }
            }

            switch draft.shape {
            case .roundedRectangle:
                StudioSlider("Arrondi des coins", value: $draft.cornerRadius, range: 0...0.5)
            case .polygon:
                Stepper(value: $draft.polygonSides, in: 3...16) {
                    Text("Côtés · \(draft.polygonSides)")
                }
                StudioSlider("Arrondi des sommets", value: $draft.polygonRounding, range: 0...0.5)
            case .superellipse:
                StudioSlider("Exposant", value: $draft.superellipseExponent, range: 2...8, display: .number)
            case .star:
                Stepper(value: $draft.starPoints, in: 3...12) {
                    Text("Pointes · \(draft.starPoints)")
                }
                StudioSlider("Rayon intérieur", value: $draft.starInnerRadius, range: 0.40...0.85)
            case .ghost:
                StudioSlider("Mouvement du drap", value: $draft.sheetMotion, range: 0...2, display: .multiplier)
            default:
                EmptyView()
            }

            Divider()

            menu("Ailes", selection: $draft.wingStyle) {
                ForEach(StudioWingStyle.allCases, id: \.self) { style in
                    Text(style.title).tag(style)
                }
            }
            if draft.wingStyle != .none {
                StudioSlider("Taille des ailes", value: $draft.wingSize, range: 0.6...1.4, display: .multiplier)
                StudioSlider("Écartement des attaches", value: $draft.wingHingeX, range: 0.10...0.38)
                StudioSlider("Hauteur des attaches", value: $draft.wingHingeY, range: -0.18...0.18)
            }

            Divider()

            menu("Remplissage", selection: $draft.fill) {
                ForEach(StudioFill.allCases, id: \.self) { fill in
                    Text(fill.title).tag(fill)
                }
            }

            ColorPicker(draft.fill == .solid ? "Couleur du corps" : "Début du dégradé", selection: $draft.primaryColor, supportsOpacity: false)

            if draft.fill == .gradient {
                ColorPicker("Fin du dégradé", selection: $draft.secondaryColor, supportsOpacity: false)
                StudioSlider("Angle du dégradé", value: $draft.gradientAngle, range: 0...360, display: .degrees)
            }

            Button {
                draft = StudioDraft(preset: draft.preset)
            } label: {
                Label("Rétablir le style du modèle", systemImage: "arrow.uturn.backward")
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.plain)
            .foregroundStyle(StudioTheme.accent)
            .disabled(!draft.isCustomized)
            .opacity(draft.isCustomized ? 1 : 0.45)
            .padding(.top, 5)
        }
        .font(.subheadline)
        .foregroundStyle(StudioTheme.paper)
    }

    private var eyesControls: some View {
        VStack(alignment: .leading, spacing: 11) {
            menu("Forme des yeux", selection: $draft.eyeShape) {
                ForEach(BotEyeShape.allCases, id: \.self) { shape in
                    Text(shape.title).tag(shape)
                }
            }
            ColorPicker("Couleur des yeux", selection: $draft.eyeColor, supportsOpacity: false)
            StudioSlider("Largeur des yeux", value: $draft.eyeWidth, range: 0.06...0.22)
            StudioSlider("Hauteur des yeux", value: $draft.eyeHeight, range: 0.08...0.36)
            StudioSlider("Écartement", value: $draft.eyeSpacing, range: 0.12...0.50)
            StudioSlider("Position verticale", value: $draft.eyeVerticalOffset, range: -0.30...0.30)
                .accessibilityHint("Les valeurs négatives remontent les yeux.")
            Button("Utiliser la position de la silhouette") {
                draft.eyeVerticalOffset = draft.preferredEyeVerticalOffset
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.plain)
            .foregroundStyle(StudioTheme.accent)

            Divider()

            menu("Regard", selection: $gazeMode) {
                ForEach(StudioGazeMode.allCases, id: \.self) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            if gazeMode == .fixed {
                StudioSlider("Cible horizontale", value: $fixedGazeX, range: -1...1)
                StudioSlider("Cible verticale", value: $fixedGazeY, range: -1...1)
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                StudioSlider("Vitesse du clignement", value: $blinkSpeed, range: 0...2, display: .multiplier)
                    .accessibilityHint("À zéro, les clignements automatiques sont désactivés.")
                Text("À zéro, les clignements automatiques sont désactivés.")
                    .font(.caption)
                    .foregroundStyle(StudioTheme.secondary)
                    .accessibilityHidden(true)
            }

            menu("Expression", selection: $expression) {
                ForEach(BotExpression.allCases, id: \.self) { expression in
                    Text(expression.title).tag(expression)
                }
            }

            StudioGestureControls(title: "Gestes des yeux", state: state, isFrozen: isFrozen) {
                ForEach(BotEyeAnimation.allCases, id: \.self) { animation in
                    StudioGestureButton(title: animation.title) {
                        performGesture(.eyes(animation))
                    }
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(StudioTheme.paper)
    }

    private func menu<Value: Hashable, Options: View>(
        _ title: LocalizedStringKey,
        selection: Binding<Value>,
        @ViewBuilder options: () -> Options
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .accessibilityHidden(true)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Picker(title, selection: selection, content: options)
                .pickerStyle(.menu)
                .labelsHidden()
        }
    }
}

struct StudioSlider: View {
    enum Display {
        case percent, degrees, multiplier, number, seconds
    }

    let title: LocalizedStringKey
    @Binding var value: Double
    let range: ClosedRange<Double>
    let display: Display

    init(_ title: LocalizedStringKey, value: Binding<Double>, range: ClosedRange<Double>, display: Display = .percent) {
        self.title = title
        _value = value
        self.range = range
        self.display = display
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title)
                Spacer()
                formattedValue.monospacedDigit()
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(StudioTheme.secondary)
            .accessibilityHidden(true)

            Slider(value: $value, in: range) {
                Text(title)
            }
            .labelsHidden()
            .accessibilityValue(formattedValue)
            .tint(StudioTheme.accent)
        }
    }

    private var formattedValue: Text {
        switch display {
        case .percent:
            Text(value, format: .percent.precision(.fractionLength(0)))
        case .degrees:
            Text("\(Int(value.rounded()))°")
        case .multiplier:
            Text("×\(value, format: .number.precision(.fractionLength(2)))")
        case .number:
            Text(value, format: .number.precision(.fractionLength(1)))
        case .seconds:
            Text("\(value, format: .number.precision(.fractionLength(2))) s")
        }
    }
}

private extension BotEyeShape {
    var title: String {
        switch self {
        case .capsule: "Capsule"
        case .round: "Ronds"
        case .oval: "Ovales"
        case .roundedSquare: "Carrés arrondis"
        case .diamond: "Losanges"
        }
    }
}

private extension BotExpression {
    var title: String {
        switch self {
        case .automatic: "Automatique"
        case .neutral: "Neutre"
        case .joyful: "Joyeuse"
        case .surprised: "Surprise"
        case .skeptical: "Sceptique"
        case .focused: "Concentrée"
        case .sleepy: "Endormie"
        case .sad: "Triste"
        }
    }
}

extension BotEyeAnimation {
    var title: String {
        switch self {
        case .blink: "Clignement"
        case .doubleBlink: "Double clignement"
        case .winkLeft: "Clin d’œil gauche"
        case .winkRight: "Clin d’œil droit"
        case .lookAround: "Regarder autour"
        case .eyeRoll: "Lever les yeux"
        }
    }
}
