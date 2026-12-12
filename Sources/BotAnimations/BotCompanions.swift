import SwiftUI

public extension BotSilhouette {
    /// An upright companion with a ball-tipped antenna.
    static let beacon: Self = {
        let stalk = Path { path in
            path.move(to: CGPoint(x: 0.50, y: 0.23))
            path.addQuadCurve(to: CGPoint(x: 0.55, y: 0.075), control: CGPoint(x: 0.50, y: 0.13))
            path.addLine(to: CGPoint(x: 0.58, y: 0.087))
            path.addQuadCurve(to: CGPoint(x: 0.53, y: 0.23), control: CGPoint(x: 0.54, y: 0.14))
            path.closeSubpath()
        }
        let bulb = Path(ellipseIn: CGRect(x: 0.527, y: 0.034, width: 0.079, height: 0.076))
        return companion(width: 0.62, height: 0.71, lean: -0.035, notchDepth: 0.21, crest: stalk.union(bulb))
    }()

    /// A broad companion with two leaves on a curved stem.
    static let sprout: Self = {
        let leaves = Path { path in
            path.move(to: CGPoint(x: 0.50, y: 0.27))
            path.addQuadCurve(to: CGPoint(x: 0.49, y: 0.16), control: CGPoint(x: 0.50, y: 0.22))
            path.addCurve(to: CGPoint(x: 0.35, y: 0.083),
                          control1: CGPoint(x: 0.42, y: 0.17), control2: CGPoint(x: 0.37, y: 0.13))
            path.addQuadCurve(to: CGPoint(x: 0.51, y: 0.129), control: CGPoint(x: 0.44, y: 0.05))
            path.addCurve(to: CGPoint(x: 0.65, y: 0.054),
                          control1: CGPoint(x: 0.53, y: 0.073), control2: CGPoint(x: 0.59, y: 0.05))
            path.addCurve(to: CGPoint(x: 0.52, y: 0.152),
                          control1: CGPoint(x: 0.63, y: 0.116), control2: CGPoint(x: 0.58, y: 0.15))
            path.addQuadCurve(to: CGPoint(x: 0.53, y: 0.27), control: CGPoint(x: 0.53, y: 0.20))
            path.closeSubpath()
        }
        return companion(width: 0.70, height: 0.67, lean: 0.02, notchDepth: 0.19, crest: leaves)
    }()

    /// A softly leaning companion with a swept tuft.
    static let tuft: Self = {
        let curl = Path { path in
            path.move(to: CGPoint(x: 0.45, y: 0.30))
            path.addCurve(to: CGPoint(x: 0.58, y: 0.13),
                          control1: CGPoint(x: 0.43, y: 0.21), control2: CGPoint(x: 0.49, y: 0.16))
            path.addQuadCurve(to: CGPoint(x: 0.67, y: 0.079), control: CGPoint(x: 0.64, y: 0.11))
            path.addCurve(to: CGPoint(x: 0.58, y: 0.214),
                          control1: CGPoint(x: 0.68, y: 0.13), control2: CGPoint(x: 0.65, y: 0.18))
            path.addQuadCurve(to: CGPoint(x: 0.56, y: 0.30), control: CGPoint(x: 0.54, y: 0.236))
            path.closeSubpath()
        }
        return companion(width: 0.68, height: 0.65, lean: 0.05, notchDepth: 0.22, crest: curl)
    }()

    private static func companion(width: CGFloat, height: CGFloat, lean: CGFloat, notchDepth: CGFloat, crest: Path) -> Self {
        let arch = Path { path in
            path.move(to: CGPoint(x: 0.5, y: 0))
            path.addCurve(to: CGPoint(x: 0.99, y: 0.43),
                          control1: CGPoint(x: 0.86, y: 0), control2: CGPoint(x: 0.98, y: 0.17))
            path.addCurve(to: CGPoint(x: 0.98, y: 0.78),
                          control1: CGPoint(x: 1.00, y: 0.55), control2: CGPoint(x: 1.00, y: 0.68))
            path.addQuadCurve(to: CGPoint(x: 0.74, y: 1), control: CGPoint(x: 0.95, y: 1))
            path.addCurve(to: CGPoint(x: 0.58, y: 0.92),
                          control1: CGPoint(x: 0.63, y: 1), control2: CGPoint(x: 0.58, y: 0.99))
            path.addQuadCurve(to: CGPoint(x: 0.5, y: 1 - notchDepth), control: CGPoint(x: 0.58, y: 1 - notchDepth))
            path.addQuadCurve(to: CGPoint(x: 0.42, y: 0.92), control: CGPoint(x: 0.42, y: 1 - notchDepth))
            path.addCurve(to: CGPoint(x: 0.26, y: 1),
                          control1: CGPoint(x: 0.42, y: 0.99), control2: CGPoint(x: 0.37, y: 1))
            path.addQuadCurve(to: CGPoint(x: 0.02, y: 0.78), control: CGPoint(x: 0.05, y: 1))
            path.addCurve(to: CGPoint(x: 0.01, y: 0.43),
                          control1: CGPoint(x: 0, y: 0.68), control2: CGPoint(x: 0, y: 0.55))
            path.addCurve(to: CGPoint(x: 0.5, y: 0),
                          control1: CGPoint(x: 0.02, y: 0.17), control2: CGPoint(x: 0.14, y: 0))
            path.closeSubpath()
        }
        let floor = 0.92
        let top = floor - height
        let transform = CGAffineTransform(a: width, b: 0, c: -lean, d: height,
                                          tx: (1 - width) / 2 + lean, ty: top)
        let outline = arch.applying(transform).union(crest)
        let bounds = outline.boundingRect
        let eyeY = top + height * 0.34
        return Self(preferredEyeCenterY: (eyeY - bounds.minY) / bounds.height,
                    unitPath: outline, usesSoftLighting: true)
    }
}

public extension BotStyle {
    static let beacon = Self(
        silhouette: .beacon,
        bodyFill: .linearGradient(start: Color(red: 0.61, green: 0.64, blue: 1),
                                  end: Color(red: 0.34, green: 0.29, blue: 0.79), angle: 72),
        eyeColor: Color(red: 0.10, green: 0.08, blue: 0.23),
        eyeSpacing: 0.17,
        eyeWidth: 0.068,
        eyeHeight: 0.12
    )

    static let sprout = Self(
        silhouette: .sprout,
        bodyFill: .linearGradient(start: Color(red: 0.49, green: 0.87, blue: 0.63),
                                  end: Color(red: 0.07, green: 0.57, blue: 0.44), angle: 68),
        eyeColor: Color(red: 0.06, green: 0.20, blue: 0.15),
        eyeSpacing: 0.19,
        eyeWidth: 0.07,
        eyeHeight: 0.112
    )

    static let tuft = Self(
        silhouette: .tuft,
        bodyFill: .linearGradient(start: Color(red: 1, green: 0.69, blue: 0.49),
                                  end: Color(red: 0.86, green: 0.31, blue: 0.39), angle: 64),
        eyeColor: Color(red: 0.26, green: 0.09, blue: 0.14),
        eyeSpacing: 0.18,
        eyeWidth: 0.069,
        eyeHeight: 0.105
    )
}
