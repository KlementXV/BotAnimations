import BotAnimations
import SwiftUI

enum StudioShape: String, CaseIterable {
    case orbit, pebble, spark, droplet, egg, heart, cloud, roundedRectangle, polygon, superellipse, star
    case dome, doubleDome, bean, rosette
    case ghost
    case beacon, sprout, tuft

    var title: String {
        switch self {
        case .orbit: "Ovale Orbit"
        case .pebble: "Galet"
        case .spark: "Étoile"
        case .droplet: "Goutte"
        case .egg: "Œuf"
        case .heart: "Cœur"
        case .cloud: "Nuage"
        case .roundedRectangle: "Carré arrondi"
        case .polygon: "Polygone"
        case .superellipse: "Superellipse"
        case .star: "Étoile réglable"
        case .dome: "Dôme"
        case .doubleDome: "Double dôme"
        case .bean: "Haricot"
        case .rosette: "Rosace"
        case .ghost: "Fantôme"
        case .beacon: "Balise"
        case .sprout: "Pousse"
        case .tuft: "Houppette"
        }
    }
}

enum StudioWingStyle: String, CaseIterable {
    case none, feathered, butterfly

    var title: String {
        switch self {
        case .none: "Aucune"
        case .feathered: "Plumes"
        case .butterfly: "Papillon"
        }
    }

    var preset: BotWings? {
        switch self {
        case .none: nil
        case .feathered: .feathered
        case .butterfly: .butterfly
        }
    }
}

enum StudioGazeMode: String, CaseIterable {
    case interactive, automatic, fixed

    var title: String {
        switch self {
        case .interactive: "Interactif"
        case .automatic: "Automatique"
        case .fixed: "Cible fixe"
        }
    }
}

enum StudioFill: CaseIterable {
    case solid, gradient

    var title: String {
        switch self {
        case .solid: "Uni"
        case .gradient: "Dégradé"
        }
    }
}

struct StudioDraft: Equatable {
    let preset: StudioMascot
    var shape: StudioShape
    var cornerRadius = 0.22
    var polygonSides = 6
    var polygonRounding = 0.20
    var superellipseExponent = 4.0
    var starPoints = 5
    var starInnerRadius = 0.58
    var sheetMotion = 1.0
    var wingStyle: StudioWingStyle
    var wingSize: Double
    var wingHingeX: Double
    var wingHingeY: Double
    var fill: StudioFill = .solid
    var primaryColor: Color
    var secondaryColor = Color(red: 0.88, green: 0.36, blue: 0.63)
    var gradientAngle = 45.0
    var eyeColor: Color
    var eyeShape: BotEyeShape
    var eyeWidth: Double
    var eyeHeight: Double
    var eyeSpacing: Double
    private var customEyeVerticalOffset: Double?

    var eyeVerticalOffset: Double {
        get { customEyeVerticalOffset ?? defaultEyeVerticalOffset }
        set { customEyeVerticalOffset = newValue == defaultEyeVerticalOffset ? nil : newValue }
    }

    init(preset: StudioMascot) {
        let style = preset.style
        self.preset = preset
        shape = preset.shape
        wingStyle = style.wings == nil ? .none : .feathered
        let wings = style.wings ?? .feathered
        wingSize = wings.size
        wingHingeX = wings.hingeX
        wingHingeY = wings.hingeY
        switch style.bodyFill {
        case .solid(let color):
            primaryColor = color
        case .linearGradient(let start, let end, let angle):
            fill = .gradient
            primaryColor = start
            secondaryColor = end
            gradientAngle = angle
        }
        eyeColor = style.eyeColor
        eyeShape = style.eyeShape
        eyeWidth = style.eyeWidth
        eyeHeight = style.eyeHeight
        eyeSpacing = style.eyeSpacing
    }

    var isCustomized: Bool { self != StudioDraft(preset: preset) }

    var preferredEyeVerticalOffset: Double {
        silhouette.preferredEyeVerticalOffset
    }

    private var defaultEyeVerticalOffset: Double {
        shape == preset.shape ? preset.style.eyeVerticalOffset : preferredEyeVerticalOffset
    }

    var style: BotStyle {
        let bodyFill: BotFill = switch fill {
        case .solid: .solid(primaryColor)
        case .gradient: .linearGradient(start: primaryColor, end: secondaryColor, angle: gradientAngle)
        }
        var wings = wingStyle.preset
        wings?.size = wingSize
        wings?.hingeX = wingHingeX
        wings?.hingeY = wingHingeY

        return BotStyle(
            silhouette: silhouette,
            bodyFill: bodyFill,
            eyeColor: eyeColor,
            eyeSpacing: eyeSpacing,
            eyeWidth: eyeWidth,
            eyeHeight: eyeHeight,
            eyeVerticalOffset: eyeVerticalOffset,
            eyeShape: eyeShape,
            wings: wings
        )
    }

    private var silhouette: BotSilhouette {
        switch shape {
        case .orbit: .orbit
        case .pebble: .pebble
        case .spark: .spark
        case .droplet: .droplet
        case .egg: .egg
        case .heart: .heart
        case .cloud: .cloud
        case .roundedRectangle: .roundedRectangle(cornerRadius: cornerRadius)
        case .polygon: .polygon(sides: polygonSides, rounding: polygonRounding)
        case .superellipse: .superellipse(exponent: superellipseExponent)
        case .star: .star(points: starPoints, innerRadius: starInnerRadius)
        case .dome: .dome
        case .doubleDome: .doubleDome
        case .bean: .bean
        case .rosette: .rosette
        case .ghost: .ghost(sheetMotion: sheetMotion)
        case .beacon: .beacon
        case .sprout: .sprout
        case .tuft: .tuft
        }
    }

    func snippet(
        state: BotState,
        gaze: BotGaze?,
        expression: BotExpression,
        intensity: Double,
        idleMotion: Double,
        blinkSpeed: Double,
        isFrozen: Bool,
        gesturePreview: (gesture: StudioGesture, elapsed: TimeInterval)?,
        environment: EnvironmentValues
    ) -> String {
        var lines: [String] = []
        var arguments = ["style: .\(preset.rawValue)", "state: .\(state.rawValue)"]

        if isCustomized {
            lines.append(contentsOf: styleLines(environment: environment))
            arguments[0] = "style: style"
        }
        if let gaze {
            arguments.append("gaze: BotGaze(x: \(literal(gaze.x)), y: \(literal(gaze.y)))")
        }
        if state == .speaking {
            arguments.append("intensity: \(literal(intensity))")
        }
        if expression != .automatic {
            arguments.append("expression: .\(expression.rawValue)")
        }
        if let gesturePreview {
            switch gesturePreview.gesture {
            case .eyes(let animation): arguments.append("eyeAction: BotEyeAction(.\(animation.rawValue))")
            case .body(let animation): arguments.append("bodyAction: BotBodyAction(.\(animation.rawValue))")
            }
        }
        if idleMotion != 0.5 {
            arguments.append("idleMotion: \(literal(idleMotion))")
        }
        if blinkSpeed != 1 {
            arguments.append("blinkSpeed: \(literal(blinkSpeed))")
        }
        if isFrozen {
            arguments.append("isFrozen: true")
        }
        if let gesturePreview {
            arguments.append("animationPreview: BotAnimationPreview(elapsed: \(literal(gesturePreview.elapsed)))")
        }
        lines.append("BotView(\(arguments.joined(separator: ", ")))")
        lines.append("    .frame(width: 160, height: 160)")

        let code = lines.map { "        " + $0 }.joined(separator: "\n")
        return """
        import BotAnimations
        import SwiftUI

        struct MascotExample: View {
            var body: some View {
        \(code)
            }
        }
        """
    }

    private func styleLines(environment: EnvironmentValues) -> [String] {
        let silhouette = switch shape {
        case .roundedRectangle: ".roundedRectangle(cornerRadius: \(literal(cornerRadius)))"
        case .polygon: ".polygon(sides: \(polygonSides), rounding: \(literal(polygonRounding)))"
        case .superellipse: ".superellipse(exponent: \(literal(superellipseExponent)))"
        case .star: ".star(points: \(starPoints), innerRadius: \(literal(starInnerRadius)))"
        case .ghost where sheetMotion != 1: ".ghost(sheetMotion: \(literal(sheetMotion)))"
        default: ".\(shape.rawValue)"
        }
        let first = swatch(primaryColor, in: environment)
        let bodyFill = switch fill {
        case .solid: ".solid(\(first))"
        case .gradient: ".linearGradient(start: \(first), end: \(swatch(secondaryColor, in: environment)), angle: \(literal(gradientAngle)))"
        }
        var arguments = [
            "silhouette: \(silhouette)",
            "bodyFill: \(bodyFill)",
            "eyeColor: \(swatch(eyeColor, in: environment))",
            "eyeSpacing: \(literal(eyeSpacing))",
            "eyeWidth: \(literal(eyeWidth))",
            "eyeHeight: \(literal(eyeHeight))",
            "eyeVerticalOffset: \(literal(eyeVerticalOffset))",
            "eyeShape: .\(eyeShape.rawValue)"
        ]
        if let wings = wingStyle.preset {
            let name = wingStyle.rawValue
            if wingSize == wings.size, wingHingeX == wings.hingeX, wingHingeY == wings.hingeY {
                arguments.append("wings: .\(name)")
            } else {
                arguments.append("wings: BotWings(silhouette: BotWings.\(name).silhouette, size: \(literal(wingSize)), hingeX: \(literal(wingHingeX)), hingeY: \(literal(wingHingeY)))")
            }
        }

        let declaration = arguments.enumerated().map { index, argument in
            "    \(argument)\(index == arguments.count - 1 ? "" : ",")"
        }
        return ["let style = BotStyle("] + declaration + [")"]
    }

    private func swatch(_ color: Color, in environment: EnvironmentValues) -> String {
        let components = color.resolve(in: environment)
        let red = literal(Double(components.red))
        let green = literal(Double(components.green))
        let blue = literal(Double(components.blue))
        let opacity = literal(Double(components.opacity))
        return "Color(.sRGB, red: \(red), green: \(green), blue: \(blue), opacity: \(opacity))"
    }

    private func literal(_ number: Double) -> String {
        number.formatted(
            .number
                .locale(Locale(identifier: "en_US_POSIX"))
                .grouping(.never)
                .precision(.fractionLength(0...6))
        )
    }
}
