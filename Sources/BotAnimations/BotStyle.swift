import SwiftUI

/// A scalable body outline drawn inside the rectangle provided by the renderer.
public struct BotSilhouette: Sendable {
    private let makePath: @Sendable (CGRect) -> Path
    /// An outline that moves on its own, such as cloth, drawn for a time in seconds.
    private var makeAnimatedPath: (@Sendable (CGRect, TimeInterval) -> Path)?
    let usesSoftLighting: Bool

    /// Whether the outline changes over time.
    var isAnimated: Bool { makeAnimatedPath != nil }

    /// The recommended eye center, from `0` at the top of the drawn outline to `1` at the bottom.
    public let preferredEyeCenterY: Double

    /// The recommended offset from the middle of the drawing rectangle, in body-size units.
    public var preferredEyeVerticalOffset: Double {
        let bounds = path(in: CGRect(x: -0.5, y: -0.5, width: 1, height: 1)).boundingRect
        let offset = bounds.minY + bounds.height * preferredEyeCenterY
        return offset.isFinite ? offset : 0
    }

    public init(_ makePath: @escaping @Sendable (CGRect) -> Path) {
        self.init(preferredEyeCenterY: 0.5, makePath)
    }

    /// The recommended eye center is clamped to `0...1`. Non-finite values use `0.5`.
    public init(preferredEyeCenterY: Double, _ makePath: @escaping @Sendable (CGRect) -> Path) {
        self.init(preferredEyeCenterY: preferredEyeCenterY, usesSoftLighting: false, makePath)
    }

    private init(preferredEyeCenterY: Double, usesSoftLighting: Bool, _ makePath: @escaping @Sendable (CGRect) -> Path) {
        self.preferredEyeCenterY = preferredEyeCenterY.isFinite ? min(max(preferredEyeCenterY, 0), 1) : 0.5
        self.makePath = makePath
        self.usesSoftLighting = usesSoftLighting
    }

    public func path(in rect: CGRect) -> Path {
        guard !rect.isEmpty, !rect.isInfinite,
              rect.minX.isFinite, rect.minY.isFinite,
              rect.maxX.isFinite, rect.maxY.isFinite else {
            return Path()
        }
        return makePath(rect)
    }

    /// The outline at a moment of its own motion. Still outlines ignore the time.
    func path(in rect: CGRect, time: TimeInterval) -> Path {
        guard let makeAnimatedPath, time.isFinite, time != 0 else { return path(in: rect) }
        guard !rect.isEmpty, !rect.isInfinite,
              rect.minX.isFinite, rect.minY.isFinite,
              rect.maxX.isFinite, rect.maxY.isFinite else {
            return Path()
        }
        return makeAnimatedPath(rect, time)
    }

    /// A softly tilted oval.
    public static let orbit = Self(preferredEyeCenterY: 0.46, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.30, y: 0.18))
        path.addCurve(to: CGPoint(x: 0.90, y: 0.30),
                      control1: CGPoint(x: 0.54, y: 0.05), control2: CGPoint(x: 0.80, y: 0.07))
        path.addCurve(to: CGPoint(x: 0.64, y: 0.86),
                      control1: CGPoint(x: 1.01, y: 0.53), control2: CGPoint(x: 0.86, y: 0.75))
        path.addCurve(to: CGPoint(x: 0.10, y: 0.71),
                      control1: CGPoint(x: 0.42, y: 0.97), control2: CGPoint(x: 0.18, y: 0.91))
        path.addCurve(to: CGPoint(x: 0.30, y: 0.18),
                      control1: CGPoint(x: 0.01, y: 0.48), control2: CGPoint(x: 0.12, y: 0.29))
        path.closeSubpath()
    })

    /// An asymmetrical river stone with a low, broad base.
    public static let pebble = Self(preferredEyeCenterY: 0.52, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.15, y: 0.41))
        path.addCurve(to: CGPoint(x: 0.41, y: 0.16),
                      control1: CGPoint(x: 0.19, y: 0.27), control2: CGPoint(x: 0.28, y: 0.14))
        path.addCurve(to: CGPoint(x: 0.78, y: 0.26),
                      control1: CGPoint(x: 0.58, y: 0.17), control2: CGPoint(x: 0.67, y: 0.21))
        path.addCurve(to: CGPoint(x: 0.93, y: 0.61),
                      control1: CGPoint(x: 0.90, y: 0.33), control2: CGPoint(x: 0.95, y: 0.47))
        path.addCurve(to: CGPoint(x: 0.64, y: 0.84),
                      control1: CGPoint(x: 0.91, y: 0.76), control2: CGPoint(x: 0.80, y: 0.83))
        path.addCurve(to: CGPoint(x: 0.15, y: 0.76),
                      control1: CGPoint(x: 0.42, y: 0.86), control2: CGPoint(x: 0.25, y: 0.85))
        path.addCurve(to: CGPoint(x: 0.15, y: 0.41),
                      control1: CGPoint(x: 0.05, y: 0.67), control2: CGPoint(x: 0.09, y: 0.53))
        path.closeSubpath()
    })

    /// A rounded four-pointed burst.
    public static let spark = Self(unitPath: Path { path in
        path.move(to: CGPoint(x: 0.43, y: 0.15))
        path.addQuadCurve(to: CGPoint(x: 0.58, y: 0.14), control: CGPoint(x: 0.50, y: 0.01))
        path.addCurve(to: CGPoint(x: 0.86, y: 0.40),
                      control1: CGPoint(x: 0.65, y: 0.30), control2: CGPoint(x: 0.69, y: 0.34))
        path.addQuadCurve(to: CGPoint(x: 0.86, y: 0.55), control: CGPoint(x: 1.03, y: 0.46))
        path.addCurve(to: CGPoint(x: 0.57, y: 0.87),
                      control1: CGPoint(x: 0.69, y: 0.64), control2: CGPoint(x: 0.63, y: 0.69))
        path.addQuadCurve(to: CGPoint(x: 0.42, y: 0.87), control: CGPoint(x: 0.49, y: 1.02))
        path.addCurve(to: CGPoint(x: 0.15, y: 0.59),
                      control1: CGPoint(x: 0.34, y: 0.70), control2: CGPoint(x: 0.30, y: 0.65))
        path.addQuadCurve(to: CGPoint(x: 0.14, y: 0.43), control: CGPoint(x: -0.02, y: 0.52))
        path.addCurve(to: CGPoint(x: 0.43, y: 0.15),
                      control1: CGPoint(x: 0.30, y: 0.36), control2: CGPoint(x: 0.35, y: 0.31))
        path.closeSubpath()
    })

    /// A rounded drop with a curved tip.
    public static let droplet = Self(preferredEyeCenterY: 0.56, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.58, y: 0.12))
        path.addCurve(to: CGPoint(x: 0.76, y: 0.30),
                      control1: CGPoint(x: 0.69, y: 0.04), control2: CGPoint(x: 0.72, y: 0.17))
        path.addCurve(to: CGPoint(x: 0.89, y: 0.61),
                      control1: CGPoint(x: 0.80, y: 0.44), control2: CGPoint(x: 0.90, y: 0.51))
        path.addCurve(to: CGPoint(x: 0.47, y: 0.90),
                      control1: CGPoint(x: 0.88, y: 0.79), control2: CGPoint(x: 0.71, y: 0.91))
        path.addCurve(to: CGPoint(x: 0.13, y: 0.60),
                      control1: CGPoint(x: 0.25, y: 0.89), control2: CGPoint(x: 0.11, y: 0.76))
        path.addCurve(to: CGPoint(x: 0.58, y: 0.12),
                      control1: CGPoint(x: 0.15, y: 0.40), control2: CGPoint(x: 0.39, y: 0.26))
        path.closeSubpath()
    })

    /// An upright oval that is softly fuller below its center.
    public static let egg = Self(preferredEyeCenterY: 0.57, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.49, y: 0.05))
        path.addCurve(to: CGPoint(x: 0.78, y: 0.23),
                      control1: CGPoint(x: 0.61, y: 0.04), control2: CGPoint(x: 0.71, y: 0.13))
        path.addCurve(to: CGPoint(x: 0.92, y: 0.59),
                      control1: CGPoint(x: 0.87, y: 0.35), control2: CGPoint(x: 0.92, y: 0.48))
        path.addCurve(to: CGPoint(x: 0.76, y: 0.86),
                      control1: CGPoint(x: 0.92, y: 0.71), control2: CGPoint(x: 0.86, y: 0.80))
        path.addCurve(to: CGPoint(x: 0.22, y: 0.85),
                      control1: CGPoint(x: 0.63, y: 0.96), control2: CGPoint(x: 0.36, y: 0.99))
        path.addCurve(to: CGPoint(x: 0.08, y: 0.57),
                      control1: CGPoint(x: 0.13, y: 0.77), control2: CGPoint(x: 0.07, y: 0.70))
        path.addCurve(to: CGPoint(x: 0.22, y: 0.23),
                      control1: CGPoint(x: 0.08, y: 0.46), control2: CGPoint(x: 0.13, y: 0.34))
        path.addCurve(to: CGPoint(x: 0.49, y: 0.05),
                      control1: CGPoint(x: 0.29, y: 0.14), control2: CGPoint(x: 0.38, y: 0.06))
        path.closeSubpath()
    })

    /// A rounded heart with a broad face beneath its two lobes.
    public static let heart = Self(preferredEyeCenterY: 0.46, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.50, y: 0.27))
        path.addCurve(to: CGPoint(x: 0.16, y: 0.17),
                      control1: CGPoint(x: 0.40, y: 0.15), control2: CGPoint(x: 0.28, y: 0.10))
        path.addCurve(to: CGPoint(x: 0.10, y: 0.52),
                      control1: CGPoint(x: 0.04, y: 0.23), control2: CGPoint(x: 0.02, y: 0.38))
        path.addCurve(to: CGPoint(x: 0.46, y: 0.86),
                      control1: CGPoint(x: 0.17, y: 0.66), control2: CGPoint(x: 0.33, y: 0.78))
        path.addQuadCurve(to: CGPoint(x: 0.54, y: 0.86), control: CGPoint(x: 0.50, y: 0.89))
        path.addCurve(to: CGPoint(x: 0.90, y: 0.52),
                      control1: CGPoint(x: 0.67, y: 0.78), control2: CGPoint(x: 0.83, y: 0.66))
        path.addCurve(to: CGPoint(x: 0.84, y: 0.17),
                      control1: CGPoint(x: 0.98, y: 0.38), control2: CGPoint(x: 0.96, y: 0.23))
        path.addCurve(to: CGPoint(x: 0.50, y: 0.27),
                      control1: CGPoint(x: 0.72, y: 0.10), control2: CGPoint(x: 0.60, y: 0.15))
        path.closeSubpath()
    })

    /// A low cloud with an uneven row of soft peaks.
    public static let cloud = Self(preferredEyeCenterY: 0.56, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.17, y: 0.40))
        path.addCurve(to: CGPoint(x: 0.37, y: 0.29),
                      control1: CGPoint(x: 0.18, y: 0.28), control2: CGPoint(x: 0.29, y: 0.22))
        path.addCurve(to: CGPoint(x: 0.66, y: 0.29),
                      control1: CGPoint(x: 0.42, y: 0.12), control2: CGPoint(x: 0.60, y: 0.12))
        path.addCurve(to: CGPoint(x: 0.86, y: 0.44),
                      control1: CGPoint(x: 0.76, y: 0.23), control2: CGPoint(x: 0.87, y: 0.31))
        path.addCurve(to: CGPoint(x: 0.87, y: 0.76),
                      control1: CGPoint(x: 1.00, y: 0.48), control2: CGPoint(x: 1.00, y: 0.69))
        path.addCurve(to: CGPoint(x: 0.18, y: 0.77),
                      control1: CGPoint(x: 0.74, y: 0.83), control2: CGPoint(x: 0.30, y: 0.83))
        path.addCurve(to: CGPoint(x: 0.17, y: 0.40),
                      control1: CGPoint(x: 0.00, y: 0.72), control2: CGPoint(x: 0.00, y: 0.47))
        path.closeSubpath()
    })

    /// A low arch with two soft feet and a shallow notch at the base.
    public static let dome = Self(preferredEyeCenterY: 0.59, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.08, y: 0.69))
        path.addCurve(to: CGPoint(x: 0.47, y: 0.19),
                      control1: CGPoint(x: 0.08, y: 0.37), control2: CGPoint(x: 0.24, y: 0.19))
        path.addCurve(to: CGPoint(x: 0.92, y: 0.69),
                      control1: CGPoint(x: 0.72, y: 0.19), control2: CGPoint(x: 0.92, y: 0.38))
        path.addCurve(to: CGPoint(x: 0.75, y: 0.84),
                      control1: CGPoint(x: 0.92, y: 0.81), control2: CGPoint(x: 0.85, y: 0.84))
        path.addCurve(to: CGPoint(x: 0.50, y: 0.78),
                      control1: CGPoint(x: 0.63, y: 0.84), control2: CGPoint(x: 0.61, y: 0.78))
        path.addCurve(to: CGPoint(x: 0.25, y: 0.84),
                      control1: CGPoint(x: 0.39, y: 0.78), control2: CGPoint(x: 0.37, y: 0.84))
        path.addCurve(to: CGPoint(x: 0.08, y: 0.69),
                      control1: CGPoint(x: 0.15, y: 0.84), control2: CGPoint(x: 0.08, y: 0.81))
        path.closeSubpath()
    })

    /// A wide body topped by two rounded crests of different heights.
    public static let doubleDome = Self(preferredEyeCenterY: 0.61, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.06, y: 0.60))
        path.addCurve(to: CGPoint(x: 0.29, y: 0.18),
                      control1: CGPoint(x: 0.05, y: 0.34), control2: CGPoint(x: 0.12, y: 0.19))
        path.addCurve(to: CGPoint(x: 0.51, y: 0.35),
                      control1: CGPoint(x: 0.45, y: 0.17), control2: CGPoint(x: 0.46, y: 0.35))
        path.addCurve(to: CGPoint(x: 0.72, y: 0.25),
                      control1: CGPoint(x: 0.56, y: 0.35), control2: CGPoint(x: 0.60, y: 0.25))
        path.addCurve(to: CGPoint(x: 0.94, y: 0.62),
                      control1: CGPoint(x: 0.88, y: 0.25), control2: CGPoint(x: 0.95, y: 0.40))
        path.addCurve(to: CGPoint(x: 0.73, y: 0.83),
                      control1: CGPoint(x: 0.93, y: 0.77), control2: CGPoint(x: 0.84, y: 0.82))
        path.addCurve(to: CGPoint(x: 0.24, y: 0.83),
                      control1: CGPoint(x: 0.55, y: 0.85), control2: CGPoint(x: 0.39, y: 0.85))
        path.addCurve(to: CGPoint(x: 0.06, y: 0.60),
                      control1: CGPoint(x: 0.13, y: 0.81), control2: CGPoint(x: 0.07, y: 0.75))
        path.closeSubpath()
    })

    /// A curved bean with an inset shoulder and a full lower edge.
    public static let bean = Self(preferredEyeCenterY: 0.61, unitPath: Path { path in
        path.move(to: CGPoint(x: 0.34, y: 0.14))
        path.addCurve(to: CGPoint(x: 0.59, y: 0.34),
                      control1: CGPoint(x: 0.47, y: 0.14), control2: CGPoint(x: 0.51, y: 0.25))
        path.addCurve(to: CGPoint(x: 0.80, y: 0.38),
                      control1: CGPoint(x: 0.65, y: 0.41), control2: CGPoint(x: 0.71, y: 0.36))
        path.addCurve(to: CGPoint(x: 0.91, y: 0.63),
                      control1: CGPoint(x: 0.90, y: 0.40), control2: CGPoint(x: 0.95, y: 0.51))
        path.addCurve(to: CGPoint(x: 0.57, y: 0.87),
                      control1: CGPoint(x: 0.87, y: 0.77), control2: CGPoint(x: 0.73, y: 0.86))
        path.addCurve(to: CGPoint(x: 0.13, y: 0.61),
                      control1: CGPoint(x: 0.38, y: 0.88), control2: CGPoint(x: 0.20, y: 0.78))
        path.addCurve(to: CGPoint(x: 0.34, y: 0.14),
                      control1: CGPoint(x: 0.04, y: 0.39), control2: CGPoint(x: 0.16, y: 0.15))
        path.closeSubpath()
    })

    /// A flower with five soft petals around an open face.
    public static let rosette: Self = {
        let vertices = (0..<120).map { index in
            let turn = Double(index) * 2 * .pi / 120
            let angle = turn - .pi / 2
            let radius = 0.385 + 0.075 * cos(5 * turn)
            return CGPoint(x: 0.5 + radius * cos(angle), y: 0.5 + radius * sin(angle))
        }
        return Self(preferredEyeCenterY: 0.53, unitPath: closedPath(through: vertices))
    }()

    /// A floating ghost with a rippling hem and a trailing side. Its sheet flutters as time passes.
    public static let ghost = ghost(sheetMotion: 1)

    /// A ghost whose sheet moves by `sheetMotion`: `0` holds it still, `1` is the default flutter,
    /// and `2` doubles it. The value is clamped to `0...2`, with non-finite values treated as `1`.
    public static func ghost(sheetMotion: Double) -> Self {
        let amount = sheetMotion.isFinite ? min(max(sheetMotion, 0), 2) : 1
        var silhouette = Self(preferredEyeCenterY: 0.44, unitPath: ghostPath(time: 0, amount: 0))
        guard amount > 0 else { return silhouette }
        silhouette.makeAnimatedPath = { rect, time in
            ghostPath(time: time, amount: amount).applying(CGAffineTransform(
                a: rect.width, b: 0, c: 0, d: rect.height, tx: rect.minX, ty: rect.minY
            ))
        }
        return silhouette
    }

    /// The ghost outline in unit coordinates, with the sheet moved by `clothWarp` at the given time.
    static func ghostPath(time: TimeInterval, amount: Double = 1) -> Path {
        let warp = { (x: Double, y: Double) in clothWarp(CGPoint(x: x, y: y), time: time, amount: amount) }
        return Path { path in
            path.move(to: warp(0.49, 0.08))
            path.addCurve(to: warp(0.79, 0.48), control1: warp(0.70, 0.08), control2: warp(0.77, 0.27))
            path.addCurve(to: warp(0.94, 0.72), control1: warp(0.81, 0.66), control2: warp(0.95, 0.64))
            path.addCurve(to: warp(0.70, 0.81), control1: warp(0.93, 0.83), control2: warp(0.81, 0.86))
            path.addCurve(to: warp(0.55, 0.85), control1: warp(0.64, 0.78), control2: warp(0.61, 0.81))
            path.addCurve(to: warp(0.34, 0.84), control1: warp(0.47, 0.91), control2: warp(0.40, 0.92))
            path.addCurve(to: warp(0.19, 0.87), control1: warp(0.29, 0.77), control2: warp(0.26, 0.86))
            path.addCurve(to: warp(0.15, 0.52), control1: warp(0.06, 0.89), control2: warp(0.13, 0.68))
            path.addCurve(to: warp(0.49, 0.08), control1: warp(0.19, 0.23), control2: warp(0.28, 0.08))
            path.closeSubpath()
        }
    }

    /// Moves the lower part of a sheet: the head stays put while the hem ripples, flutters and sways.
    static func clothWarp(_ point: CGPoint, time: TimeInterval, amount: Double = 1) -> CGPoint {
        let reach = min(max((point.y - 0.48) / 0.38, 0), 1)
        let weight = amount * reach * reach * (3 - 2 * reach)
        guard weight > 0, time.isFinite else { return point }

        let cycle = 2 * Double.pi * time
        // Waves travel along the hem from the trailing side toward the front.
        let ripple = sin(1.15 * cycle - 11 * point.x)
        let flutter = sin(0.73 * cycle + 7 * point.x + 1.3)
        let sway = sin(0.42 * cycle)
        return CGPoint(
            x: point.x + weight * (0.032 * sway + 0.016 * flutter),
            y: point.y + weight * (0.042 * ripple + 0.010 * flutter)
        )
    }

    /// A rectangle with a corner radius expressed as a fraction of its shorter side.
    /// The radius is clamped to `0...0.5`, with non-finite values treated as zero.
    public static func roundedRectangle(cornerRadius: Double) -> Self {
        let fraction = cornerRadius.isFinite ? min(max(cornerRadius, 0), 0.5) : 0
        return Self { rect in
            Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) * fraction)
        }
    }

    /// An oval at `2`, becoming more square toward `8`. Non-finite values use `2`.
    public static func superellipse(exponent: Double) -> Self {
        let power = exponent.isFinite ? min(max(exponent, 2), 8) : 2
        let vertices = (0..<128).map { index in
            let angle = Double(index) * 2 * .pi / 128
            let x = cos(angle)
            let y = sin(angle)
            let radius = 0.46 / pow(pow(abs(x), power) + pow(abs(y), power), 1 / power)
            return CGPoint(x: 0.5 + radius * x, y: 0.5 + radius * y)
        }
        return Self(unitPath: closedPath(through: vertices))
    }

    /// An upward-pointing star. `points` is clamped to `3...12`, and `innerRadius` is the
    /// fraction of the outer radius at the valleys, clamped to `0.40...0.85`.
    /// Non-finite radii use `0.56`.
    public static func star(points: Int, innerRadius: Double = 0.56) -> Self {
        let pointCount = min(max(points, 3), 12)
        let depth = innerRadius.isFinite ? min(max(innerRadius, 0.40), 0.85) : 0.56
        let vertices = (0..<(2 * pointCount)).map { index in
            let angle = Double(index) * .pi / Double(pointCount) - .pi / 2
            let radius = index.isMultiple(of: 2) ? 0.46 : 0.46 * depth
            return CGPoint(x: 0.5 + radius * cos(angle), y: 0.5 + radius * sin(angle))
        }
        let path = closedPath(through: vertices)
        let bounds = path.boundingRect
        let eyeCenter = (0.52 - bounds.minY) / bounds.height
        return Self(preferredEyeCenterY: eyeCenter, unitPath: path)
    }

    /// A regular polygon with an upward vertex and a side count clamped to `3...16`.
    /// `rounding` is the fraction trimmed from each end of an edge, clamped to `0...0.5`.
    public static func polygon(sides: Int, rounding: Double = 0.2) -> Self {
        let sideCount = min(max(sides, 3), 16)
        let fraction = rounding.isFinite ? min(max(rounding, 0), 0.5) : 0
        let vertices = (0..<sideCount).map { index in
            let angle = Double(index) * 2 * .pi / Double(sideCount) - .pi / 2
            return CGPoint(x: 0.5 + 0.46 * cos(angle), y: 0.5 + 0.46 * sin(angle))
        }

        func trim(from vertex: CGPoint, toward neighbor: CGPoint) -> CGPoint {
            CGPoint(x: vertex.x + (neighbor.x - vertex.x) * fraction,
                    y: vertex.y + (neighbor.y - vertex.y) * fraction)
        }

        let path = Path { path in
            for index in vertices.indices {
                let vertex = vertices[index]
                let previous = vertices[(index + sideCount - 1) % sideCount]
                let next = vertices[(index + 1) % sideCount]
                let start = trim(from: vertex, toward: previous)
                let end = trim(from: vertex, toward: next)
                if index == 0 {
                    path.move(to: start)
                } else {
                    path.addLine(to: start)
                }
                path.addQuadCurve(to: end, control: vertex)
            }
            path.closeSubpath()
        }
        return Self(preferredEyeCenterY: sideCount == 3 ? 0.62 : 0.5, unitPath: path)
    }

    private static func closedPath(through vertices: [CGPoint]) -> Path {
        Path { path in
            path.addLines(vertices)
            path.closeSubpath()
        }
    }

    init(preferredEyeCenterY: Double = 0.5, unitPath: Path, usesSoftLighting: Bool = false) {
        self.init(preferredEyeCenterY: preferredEyeCenterY, usesSoftLighting: usesSoftLighting) { rect in
            unitPath.applying(CGAffineTransform(
                a: rect.width, b: 0, c: 0, d: rect.height, tx: rect.minX, ty: rect.minY
            ))
        }
    }
}

/// A mirrored pair of wings attached to a mascot.
public struct BotWings: Sendable {
    /// The right wing's outline. Place the hinge near the left edge, about two-thirds down.
    public var silhouette: BotSilhouette

    /// An optional solid wing color. The wings inherit the body fill when this is nil.
    public var color: Color?

    /// Multiplier for the size of each wing, clamped to `0.25...2` when drawn.
    public var size: Double

    /// Horizontal distance from the center to each wing hinge, as a fraction of mascot size.
    /// The renderer clamps it to `0...0.6`.
    public var hingeX: Double

    /// Vertical offset of the hinges from the center in mascot-size units, clamped to `-0.5...0.5`.
    /// Negative values move the wings up.
    public var hingeY: Double

    public init(silhouette: BotSilhouette, color: Color? = nil) {
        self.init(silhouette: silhouette, color: color, size: 1)
    }

    public init(
        silhouette: BotSilhouette,
        color: Color? = nil,
        size: Double = 1,
        hingeX: Double = 0.25,
        hingeY: Double = -0.025
    ) {
        self.silhouette = silhouette
        self.color = color
        self.size = size
        self.hingeX = hingeX
        self.hingeY = hingeY
    }

    /// A swept wing with three rounded feather tips.
    public static let feathered = Self(silhouette: BotSilhouette(unitPath: Path { path in
        path.move(to: CGPoint(x: 0.03, y: 0.64))
        path.addCurve(to: CGPoint(x: 0.37, y: 0.41),
                      control1: CGPoint(x: 0.15, y: 0.60), control2: CGPoint(x: 0.27, y: 0.49))
        path.addCurve(to: CGPoint(x: 0.86, y: 0.08),
                      control1: CGPoint(x: 0.55, y: 0.26), control2: CGPoint(x: 0.66, y: 0.14))
        path.addCurve(to: CGPoint(x: 0.94, y: 0.21),
                      control1: CGPoint(x: 0.96, y: 0.05), control2: CGPoint(x: 1.00, y: 0.10))
        path.addCurve(to: CGPoint(x: 0.70, y: 0.46),
                      control1: CGPoint(x: 0.89, y: 0.31), control2: CGPoint(x: 0.77, y: 0.41))
        path.addQuadCurve(to: CGPoint(x: 0.89, y: 0.39), control: CGPoint(x: 0.79, y: 0.45))
        path.addCurve(to: CGPoint(x: 0.90, y: 0.51),
                      control1: CGPoint(x: 0.97, y: 0.35), control2: CGPoint(x: 0.98, y: 0.43))
        path.addCurve(to: CGPoint(x: 0.64, y: 0.68),
                      control1: CGPoint(x: 0.85, y: 0.57), control2: CGPoint(x: 0.73, y: 0.65))
        path.addQuadCurve(to: CGPoint(x: 0.81, y: 0.64), control: CGPoint(x: 0.73, y: 0.68))
        path.addCurve(to: CGPoint(x: 0.81, y: 0.77),
                      control1: CGPoint(x: 0.90, y: 0.60), control2: CGPoint(x: 0.91, y: 0.69))
        path.addCurve(to: CGPoint(x: 0.20, y: 0.89),
                      control1: CGPoint(x: 0.65, y: 0.90), control2: CGPoint(x: 0.37, y: 0.93))
        path.addQuadCurve(to: CGPoint(x: 0.03, y: 0.64), control: CGPoint(x: 0.04, y: 0.86))
        path.closeSubpath()
    }))

    /// A butterfly wing with a broad upper lobe and a smaller rounded lower lobe.
    public static let butterfly = Self(silhouette: BotSilhouette(unitPath: Path { path in
        path.move(to: CGPoint(x: 0.04, y: 0.65))
        path.addCurve(to: CGPoint(x: 0.75, y: 0.08),
                      control1: CGPoint(x: 0.18, y: 0.36), control2: CGPoint(x: 0.51, y: 0.04))
        path.addCurve(to: CGPoint(x: 0.95, y: 0.41),
                      control1: CGPoint(x: 0.90, y: 0.10), control2: CGPoint(x: 0.99, y: 0.23))
        path.addCurve(to: CGPoint(x: 0.61, y: 0.64),
                      control1: CGPoint(x: 0.91, y: 0.55), control2: CGPoint(x: 0.76, y: 0.63))
        path.addCurve(to: CGPoint(x: 0.80, y: 0.86),
                      control1: CGPoint(x: 0.76, y: 0.66), control2: CGPoint(x: 0.86, y: 0.75))
        path.addCurve(to: CGPoint(x: 0.41, y: 0.94),
                      control1: CGPoint(x: 0.73, y: 0.98), control2: CGPoint(x: 0.57, y: 0.99))
        path.addCurve(to: CGPoint(x: 0.04, y: 0.65),
                      control1: CGPoint(x: 0.28, y: 0.90), control2: CGPoint(x: 0.15, y: 0.75))
        path.closeSubpath()
    }))
}

/// The color fill of a mascot's body.
public enum BotFill: Sendable {
    case solid(Color)

    /// Angles are in degrees. Zero runs left to right and 90 runs top to bottom.
    case linearGradient(start: Color, end: Color, angle: Double)

    /// The solid color or the start color of a gradient.
    public var primaryColor: Color {
        switch self {
        case .solid(let color), .linearGradient(let color, _, _): color
        }
    }
}

/// The outline used for each eye before its expression and animation are applied.
public enum BotEyeShape: String, CaseIterable, Sendable {
    case capsule
    case round
    case oval
    case roundedSquare
    case diamond
}

/// The body, colors, and resting eye layout of a mascot.
public struct BotStyle: Sendable {
    public var silhouette: BotSilhouette
    public var wings: BotWings?
    public var bodyFill: BotFill
    /// Reads the primary fill color. Assigning a color applies a solid fill.
    public var bodyColor: Color {
        get { bodyFill.primaryColor }
        set { bodyFill = .solid(newValue) }
    }
    public var eyeColor: Color
    public var eyeShape: BotEyeShape
    /// The distance between the eye centers, as a fraction of the body's size.
    public var eyeSpacing: Double
    public var eyeWidth: Double
    public var eyeHeight: Double
    /// The vertical adjustment from the body's center, in body-size units. Negative moves up.
    public var eyeVerticalOffset: Double

    /// Eye width and height are fractions of the body's size. A `nil` vertical offset uses the
    /// silhouette's recommended eye position.
    public init(
        silhouette: BotSilhouette,
        bodyColor: Color,
        eyeColor: Color = .white,
        eyeSpacing: Double = 0.29,
        eyeWidth: Double = 0.12,
        eyeHeight: Double = 0.22,
        eyeVerticalOffset: Double? = nil,
        eyeShape: BotEyeShape = .capsule,
        wings: BotWings? = nil
    ) {
        self.init(
            silhouette: silhouette,
            bodyFill: .solid(bodyColor),
            eyeColor: eyeColor,
            eyeSpacing: eyeSpacing,
            eyeWidth: eyeWidth,
            eyeHeight: eyeHeight,
            eyeVerticalOffset: eyeVerticalOffset,
            eyeShape: eyeShape,
            wings: wings
        )
    }

    /// Eye width and height are fractions of the body's size. A `nil` vertical offset uses the
    /// silhouette's recommended eye position.
    public init(
        silhouette: BotSilhouette,
        bodyFill: BotFill,
        eyeColor: Color = .white,
        eyeSpacing: Double = 0.29,
        eyeWidth: Double = 0.12,
        eyeHeight: Double = 0.22,
        eyeVerticalOffset: Double? = nil,
        eyeShape: BotEyeShape = .capsule,
        wings: BotWings? = nil
    ) {
        self.silhouette = silhouette
        self.wings = wings
        self.bodyFill = bodyFill
        self.eyeColor = eyeColor
        self.eyeShape = eyeShape
        self.eyeSpacing = eyeSpacing
        self.eyeWidth = eyeWidth
        self.eyeHeight = eyeHeight
        self.eyeVerticalOffset = eyeVerticalOffset ?? silhouette.preferredEyeVerticalOffset
    }

    public static let orbit = Self(
        silhouette: .orbit,
        bodyColor: Color(red: 140.0 / 255, green: 104.0 / 255, blue: 244.0 / 255),
        eyeColor: Color(red: 1, green: 0.97, blue: 1),
        eyeVerticalOffset: -0.025
    )

    public static let pebble = Self(
        silhouette: .pebble,
        bodyColor: Color(red: 89.0 / 255, green: 217.0 / 255, blue: 173.0 / 255),
        eyeColor: Color(red: 0.07, green: 0.21, blue: 0.19),
        eyeSpacing: 0.32,
        eyeWidth: 0.13,
        eyeHeight: 0.17,
        eyeVerticalOffset: 0.015
    )

    public static let spark = Self(
        silhouette: .spark,
        bodyColor: Color(red: 1, green: 192.0 / 255, blue: 114.0 / 255),
        eyeColor: Color(red: 0.33, green: 0.15, blue: 0.19),
        eyeSpacing: 0.27,
        eyeWidth: 0.10,
        eyeHeight: 0.17,
        eyeVerticalOffset: 0
    )

    public static let droplet = Self(
        silhouette: .droplet,
        bodyColor: Color(red: 66.0 / 255, green: 131.0 / 255, blue: 215.0 / 255),
        eyeColor: Color(red: 0.95, green: 0.98, blue: 1),
        eyeSpacing: 0.25,
        eyeWidth: 0.11,
        eyeHeight: 0.17,
        eyeVerticalOffset: 0.045
    )

    public static let dome = Self(
        silhouette: .dome,
        bodyColor: Color(red: 0.96, green: 0.56, blue: 0.52),
        eyeColor: Color(red: 0.27, green: 0.11, blue: 0.15),
        eyeHeight: 0.20
    )

    public static let doubleDome = Self(
        silhouette: .doubleDome,
        bodyColor: Color(red: 0.56, green: 0.65, blue: 0.98),
        eyeColor: Color(red: 0.12, green: 0.14, blue: 0.34),
        eyeSpacing: 0.34,
        eyeHeight: 0.18,
        eyeShape: .oval
    )

    public static let bean = Self(
        silhouette: .bean,
        bodyColor: Color(red: 0.75, green: 0.83, blue: 0.43),
        eyeColor: Color(red: 0.18, green: 0.23, blue: 0.08),
        eyeSpacing: 0.27,
        eyeWidth: 0.12,
        eyeHeight: 0.12,
        eyeShape: .round
    )

    public static let rosette = Self(
        silhouette: .rosette,
        bodyColor: Color(red: 0.91, green: 0.56, blue: 0.79),
        eyeColor: Color(red: 0.30, green: 0.12, blue: 0.22),
        eyeSpacing: 0.26,
        eyeHeight: 0.15,
        eyeShape: .roundedSquare
    )

    public static let ghost = Self(
        silhouette: .ghost,
        bodyColor: Color(red: 0.67, green: 0.89, blue: 0.97),
        eyeColor: Color(red: 0.12, green: 0.22, blue: 0.32),
        eyeSpacing: 0.25,
        eyeWidth: 0.11,
        eyeHeight: 0.20
    )
}
