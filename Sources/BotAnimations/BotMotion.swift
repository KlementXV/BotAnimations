import Foundation

/// The activity expressed by a bot.
public enum BotState: String, CaseIterable, Sendable {
    case idle
    case listening
    case thinking
    case speaking
    /// Eyes sweep along lines of text, then jump back to start the next one.
    case reading
    case happy
    /// Slumped and droopy, with slow sighs.
    case sad
    /// Startles on entry, then holds a stretched pose with wide eyes.
    case surprised
    case resting
    /// Collapse into a looping three-dot activity indicator.
    case loading
}

/// An eye expression that can accompany any body animation.
public enum BotExpression: String, CaseIterable, Sendable {
    /// Use the expression associated with the current `BotState`.
    case automatic
    case neutral
    case joyful
    case surprised
    case skeptical
    case focused
    case sleepy
    case sad
}

/// A short eye movement that returns to the current expression after playing.
public enum BotEyeAnimation: String, CaseIterable, Sendable {
    case blink
    case doubleBlink
    /// Close the eye on the viewer's left.
    case winkLeft
    /// Close the eye on the viewer's right.
    case winkRight
    case lookAround
    case eyeRoll

    /// Playback length in seconds.
    public var duration: TimeInterval {
        switch self {
        case .blink: 0.225
        case .doubleBlink: 0.475
        case .winkLeft, .winkRight: 0.42
        case .lookAround: 1.08
        case .eyeRoll: 0.82
        }
    }
}

/// A request to play an eye animation once. Use a new action to replay it.
public struct BotEyeAction: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let animation: BotEyeAnimation

    public init(_ animation: BotEyeAnimation, id: UUID = UUID()) {
        self.id = id
        self.animation = animation
    }
}

/// A manually sampled frame of the supplied eye and body actions.
public struct BotAnimationPreview: Equatable, Sendable {
    public let elapsed: TimeInterval

    public init(elapsed: TimeInterval) {
        self.elapsed = elapsed.isFinite ? max(0, elapsed) : 0
    }
}

/// A point for a bot to look at, independent of the view's size.
public struct BotGaze: Equatable, Sendable {
    /// Horizontal direction from −1 (left) to 1 (right).
    public let x: Double
    /// Vertical direction from −1 (up) to 1 (down).
    public let y: Double

    /// Clamps each coordinate to its supported range. Non-finite values resolve to zero.
    public init(x: Double, y: Double) {
        self.x = x.isFinite ? min(max(x, -1), 1) : 0
        self.y = y.isFinite ? min(max(y, -1), 1) : 0
    }

    public static let center = Self(x: 0, y: 0)
}

struct BotPose: Equatable {
    var offsetX = 0.0
    var offsetY = 0.0
    var scaleX = 1.0
    var scaleY = 1.0
    var rotation = 0.0
    var gazeX = 0.0
    var gazeY = 0.0
    var eyeOpen = 1.0
    var eyeWidth = 1.0
    var eyeTilt = 0.0
    var leftEyeOpen = 1.0
    var rightEyeOpen = 1.0
    var leftEyeTilt = 0.0
    var rightEyeTilt = 0.0
    var leftEyeOffsetY = 0.0
    var rightEyeOffsetY = 0.0
    // Positive curvature raises the center of the eyelid.
    var eyeArch = 0.0
    // A one-shot gesture can temporarily take over the caller's gaze target.
    var eyeGazeWeight = 1.0
    var eyeGestureGazeX = 0.0
    var eyeGestureGazeY = 0.0
    var loadingProgress = 0.0
    var yaw = 0.0
    /// Rotation in degrees about the horizontal axis. Positive values tip the top toward the viewer.
    var pitch = 0.0
    // Positive rotation lowers the right wing and is mirrored on the left.
    var wingFlap = 0.0

    func interpolated(to target: Self, progress: Double) -> Self {
        let fraction = progress.isFinite ? min(max(progress, 0), 1) : 0
        if fraction == 0 { return self }
        if fraction == 1 { return target }

        func mix(_ start: Double, _ end: Double) -> Double {
            start + (end - start) * fraction
        }

        return Self(
            offsetX: mix(offsetX, target.offsetX),
            offsetY: mix(offsetY, target.offsetY),
            scaleX: mix(scaleX, target.scaleX),
            scaleY: mix(scaleY, target.scaleY),
            rotation: mix(rotation, target.rotation),
            gazeX: mix(gazeX, target.gazeX),
            gazeY: mix(gazeY, target.gazeY),
            eyeOpen: mix(eyeOpen, target.eyeOpen),
            eyeWidth: mix(eyeWidth, target.eyeWidth),
            eyeTilt: mix(eyeTilt, target.eyeTilt),
            leftEyeOpen: mix(leftEyeOpen, target.leftEyeOpen),
            rightEyeOpen: mix(rightEyeOpen, target.rightEyeOpen),
            leftEyeTilt: mix(leftEyeTilt, target.leftEyeTilt),
            rightEyeTilt: mix(rightEyeTilt, target.rightEyeTilt),
            leftEyeOffsetY: mix(leftEyeOffsetY, target.leftEyeOffsetY),
            rightEyeOffsetY: mix(rightEyeOffsetY, target.rightEyeOffsetY),
            eyeArch: mix(eyeArch, target.eyeArch),
            eyeGazeWeight: mix(eyeGazeWeight, target.eyeGazeWeight),
            eyeGestureGazeX: mix(eyeGestureGazeX, target.eyeGestureGazeX),
            eyeGestureGazeY: mix(eyeGestureGazeY, target.eyeGestureGazeY),
            loadingProgress: mix(loadingProgress, target.loadingProgress),
            yaw: mix(yaw, target.yaw),
            pitch: mix(pitch, target.pitch),
            wingFlap: mix(wingFlap, target.wingFlap)
        )
    }
}

/// Keeps the automatic blink phase continuous when its rate changes.
struct BotBlinkClock {
    private(set) var speed: Double
    private var anchorTime: TimeInterval = 0
    private var anchorElapsed: TimeInterval = 0

    init(speed: Double) {
        self.speed = BotMotion.normalizedBlinkSpeed(speed)
    }

    mutating func setSpeed(_ speed: Double, at time: TimeInterval) {
        let nextSpeed = BotMotion.normalizedBlinkSpeed(speed)
        guard nextSpeed != self.speed else { return }

        let time = time.isFinite ? max(anchorTime, time) : anchorTime
        anchorElapsed = elapsed(at: time)
        anchorTime = time
        self.speed = nextSpeed
    }

    func elapsed(at time: TimeInterval) -> TimeInterval {
        guard time.isFinite else { return anchorElapsed }
        let delta = max(0, time - anchorTime)
        return min(anchorElapsed + delta * speed, .greatestFiniteMagnitude)
    }
}

enum BotMotion {
    static func normalizedBlinkSpeed(_ speed: Double) -> Double {
        speed.isFinite ? min(max(speed, 0), 2) : 1
    }

    static func pose(
        for state: BotState,
        elapsed: TimeInterval,
        phase: Double,
        intensity: Double,
        reduceMotion: Bool,
        expression: BotExpression = .automatic,
        idleMotion: Double = 0.5,
        blinkSpeed: Double = 1,
        blinkElapsed: TimeInterval? = nil,
        hasWings: Bool = false,
        stateElapsed: TimeInterval? = nil
    ) -> BotPose {
        var pose = basePose(for: state)
        if reduceMotion {
            return state == .loading ? pose : applying(expression, to: pose)
        }

        let level = idleMotion.isFinite ? min(max(idleMotion, 0), 1) : 0.5
        let idleMotionScale = state == .idle || state == .resting ? level + 2 * level * level : 1

        let time = elapsed.isFinite ? max(0, elapsed) : 0
        let stagger = phase.isFinite ? phase : 0
        let breath = wave(at: time, frequency: 0.48, phase: stagger)

        switch state {
        case .idle:
            pose.offsetY = 0.012 * breath * idleMotionScale
            pose.scaleX += 0.012 * breath * idleMotionScale
            pose.scaleY -= 0.018 * breath * idleMotionScale
            pose.rotation = 2.2 * wave(at: time, frequency: 0.27, phase: stagger) * idleMotionScale
            pose.gazeX = 0.12 * wave(at: time, frequency: 0.18, phase: stagger) * idleMotionScale
            pose.wingFlap = hasWings ? min(7 * idleMotionScale, 19) * wave(at: time, frequency: 0.85, phase: stagger) : 0

        case .listening:
            let lean = wave(at: time, frequency: 0.68, phase: stagger)
            pose.offsetY -= 0.010 * lean
            pose.scaleX -= 0.014 * breath
            pose.scaleY += 0.023 * breath
            pose.rotation += 2.0 * lean
            pose.eyeOpen += 0.07 * breath
            pose.wingFlap = hasWings ? -4.5 * lean : 0

        case .thinking:
            let search = tanh(2.4 * wave(at: time, frequency: 0.34, phase: stagger))
            pose.offsetX += 0.024 * search
            pose.offsetY += 0.010 * breath
            pose.rotation += 4.5 * search
            pose.gazeX += 0.34 * search
            pose.gazeY -= 0.13 * search
            pose.wingFlap = hasWings ? 3.5 * search : 0

        case .speaking:
            let level = intensity.isFinite ? min(max(intensity, 0), 1) : 0
            let syllable = wave(at: time, frequency: 3.4, phase: stagger)
            let cadence = wave(at: time, frequency: 0.96, phase: stagger)
            let emphasis = (0.55 + 0.45 * syllable) * (0.75 + 0.25 * cadence) * level
            pose.offsetY -= 0.064 * emphasis
            pose.scaleX -= 0.069 * emphasis
            pose.scaleY += 0.122 * emphasis
            pose.rotation += 4.8 * level * cadence
            pose.eyeOpen += 0.28 * emphasis
            pose.eyeWidth += 0.16 * emphasis
            pose.wingFlap = hasWings ? level * (10 * syllable + 7 * cadence) : 0

        case .reading:
            let scan = readingScan(at: time, phase: stagger)
            pose.gazeX = scan.x
            pose.gazeY = scan.y
            // The head follows the eyes a little and nods down at each new line.
            pose.offsetX += 0.012 * scan.x
            pose.offsetY += 0.006 * breath + 0.010 * scan.lineReturn
            pose.rotation += 2.4 * scan.x - 1.5 * scan.lineReturn
            pose.eyeOpen -= 0.05 * scan.lineReturn
            pose.wingFlap = hasWings ? 2.5 * breath + 4 * scan.lineReturn : 0

        case .happy:
            let bounce = pow((1 + wave(at: time, frequency: 1.48, phase: stagger)) / 2, 2)
            pose.offsetY -= 0.105 * bounce
            pose.scaleX -= 0.09 * bounce
            pose.scaleY += 0.14 * bounce
            pose.rotation += 8.0 * wave(at: time, frequency: 0.74, phase: stagger)
            pose.eyeOpen += 0.16 * bounce
            pose.wingFlap = hasWings ? 18 * wave(at: time, frequency: 2.96, phase: stagger) : 0

        case .sad:
            let slowBreath = wave(at: time, frequency: 0.30, phase: stagger)
            let sigh = sighCurve(at: time, phase: stagger)
            pose.offsetY += 0.008 * slowBreath - 0.020 * sigh.inhale + 0.022 * sigh.exhale
            pose.scaleX += 0.010 * slowBreath - 0.015 * sigh.inhale + 0.020 * sigh.exhale
            pose.scaleY -= 0.012 * slowBreath - 0.030 * sigh.inhale + 0.030 * sigh.exhale
            pose.rotation += 2.5 * wave(at: time, frequency: 0.16, phase: stagger) + 2 * sigh.exhale
            pose.gazeX += 0.10 * wave(at: time, frequency: 0.11, phase: stagger + 1)
            pose.gazeY += 0.10 * sigh.exhale - 0.08 * sigh.inhale
            pose.eyeOpen *= 1 - 0.35 * sigh.exhale
            pose.wingFlap = hasWings ? 14 + 3 * slowBreath + 8 * sigh.exhale - 6 * sigh.inhale : 0

        case .surprised:
            let startle = startleCurve(at: stateElapsed ?? time)
            pose.offsetY -= 0.055 * startle.jolt
            pose.scaleX -= 0.040 * startle.jolt + 0.030 * startle.wobble
            pose.scaleY += 0.070 * startle.jolt + 0.045 * startle.wobble
            pose.rotation += -3.5 * startle.jolt + 3 * startle.wobble
            pose.eyeOpen += 0.22 * startle.jolt
            pose.eyeWidth += 0.10 * startle.jolt
            pose.wingFlap = hasWings ? -6 - 22 * startle.jolt + 2 * startle.wobble : 0

        case .resting:
            pose.offsetY += 0.009 * breath * idleMotionScale
            pose.scaleX += 0.016 * breath * idleMotionScale
            pose.scaleY -= 0.015 * breath * idleMotionScale
            pose.rotation += 1.5 * wave(at: time, frequency: 0.26, phase: stagger) * idleMotionScale
            pose.wingFlap = hasWings ? 2 * breath * idleMotionScale : 0

        case .loading:
            return pose
        }

        pose = applying(expression, to: pose)
        let blinkRate = normalizedBlinkSpeed(blinkSpeed)
        if blinkRate > 0 && expression != .sleepy && (state != .resting || expression != .automatic) {
            let blinkTime = blinkElapsed ?? time * blinkRate
            let normalizedTime = blinkTime.isFinite ? max(0, blinkTime) : 0
            pose.eyeOpen *= 1 - 0.90 * blink(at: normalizedTime, phase: stagger)
        }
        return pose
    }

    static func apply(_ animation: BotEyeAnimation, to pose: BotPose, elapsed: TimeInterval) -> BotPose {
        applyingEyeGesture(eyeGesture(for: animation, elapsed: elapsed), to: pose)
    }

    /// Samples an eye gesture as a change relative to the live pose.
    static func eyeGesture(
        for animation: BotEyeAnimation?,
        elapsed: TimeInterval,
        from source: BotPose = .init()
    ) -> BotPose {
        let carryDuration = 0.14
        guard elapsed.isFinite, elapsed > 0 else { return source }
        guard elapsed < (animation?.duration ?? carryDuration) else { return BotPose() }
        let progress = smoothStep(elapsed / carryDuration)
        var result = BotPose()
        guard let animation else { return source.interpolated(to: result, progress: progress) }

        switch animation {
        case .blink, .doubleBlink:
            let first = lidClosure(at: elapsed, closing: 0.067, hold: 0.025, opening: 0.133)
            let second = animation == .doubleBlink
                ? lidClosure(at: elapsed - 0.255, closing: 0.058, hold: 0.022, opening: 0.140)
                : 0
            result.eyeOpen *= 1 - 0.92 * max(first, second)

        case .winkLeft, .winkRight:
            let closure = lidClosure(at: elapsed, closing: 0.10, hold: 0.12, opening: 0.20)
            if animation == .winkLeft {
                result.leftEyeOpen *= 1 - 0.89 * closure
                result.leftEyeTilt += 12 * closure
                result.leftEyeOffsetY -= 0.012 * closure
            } else {
                result.rightEyeOpen *= 1 - 0.89 * closure
                result.rightEyeTilt -= 12 * closure
                result.rightEyeOffsetY -= 0.012 * closure
            }

        case .lookAround:
            let progress = elapsed / animation.duration
            let influence = smoothStep(progress / 0.17) * smoothStep((1 - progress) / 0.20)
            let horizontal = -0.91 * tanh(2.4 * sin(2 * .pi * progress))
            let vertical = -0.31 * sin(.pi * progress)
            result.gazeX = horizontal * influence
            result.gazeY = vertical * influence
            result.eyeGazeWeight = 1 - influence
            result.eyeOpen *= 1 + 0.12 * influence

        case .eyeRoll:
            let progress = elapsed / animation.duration
            let influence = smoothStep(progress / 0.22) * smoothStep((1 - progress) / 0.26)
            let angle = .pi * (1 + smoothStep(progress))
            result.gazeX = 0.75 * cos(angle) * influence
            result.gazeY = 0.96 * sin(angle) * influence
            result.eyeGazeWeight = 1 - influence
            result.eyeOpen *= 1 - 0.22 * influence
        }

        return source == BotPose() ? result : source.interpolated(to: result, progress: progress)
    }

    static func applyingEyeGesture(_ gesture: BotPose, to pose: BotPose) -> BotPose {
        var result = pose
        result.eyeOpen *= gesture.eyeOpen
        result.leftEyeOpen *= gesture.leftEyeOpen
        result.rightEyeOpen *= gesture.rightEyeOpen
        result.leftEyeTilt += gesture.leftEyeTilt
        result.rightEyeTilt += gesture.rightEyeTilt
        result.leftEyeOffsetY += gesture.leftEyeOffsetY
        result.rightEyeOffsetY += gesture.rightEyeOffsetY
        result.gazeX = pose.gazeX * gesture.eyeGazeWeight + gesture.gazeX
        result.gazeY = pose.gazeY * gesture.eyeGazeWeight + gesture.gazeY
        result.eyeGestureGazeX = pose.eyeGestureGazeX * gesture.eyeGazeWeight + gesture.gazeX
        result.eyeGestureGazeY = pose.eyeGestureGazeY * gesture.eyeGazeWeight + gesture.gazeY
        result.eyeGazeWeight *= gesture.eyeGazeWeight
        return result
    }

    private static func applying(_ expression: BotExpression, to pose: BotPose) -> BotPose {
        guard expression != .automatic else { return pose }
        var pose = pose
        pose.gazeX *= 0.25
        pose.gazeY *= 0.25
        pose.eyeOpen = 1
        pose.eyeWidth = 1
        pose.eyeTilt = 0

        switch expression {
        case .automatic, .neutral:
            break
        case .joyful:
            pose.gazeY -= 0.13
            pose.eyeOpen = 0.50
            pose.eyeWidth = 1.43
            pose.eyeArch = 0.94
        case .surprised:
            pose.gazeY -= 0.15
            pose.eyeOpen = 1.45
            pose.eyeWidth = 1.19
        case .skeptical:
            pose.gazeX += 0.23
            pose.eyeWidth = 1.12
            pose.leftEyeOpen = 0.53
            pose.rightEyeOpen = 1.17
            pose.leftEyeTilt = -10
            pose.rightEyeTilt = 17
            pose.leftEyeOffsetY = 0.020
            pose.rightEyeOffsetY = -0.034
        case .focused:
            pose.gazeY -= 0.14
            pose.eyeOpen = 0.40
            pose.eyeWidth = 1.28
            pose.eyeTilt = -21
        case .sleepy:
            pose.gazeY += 0.12
            pose.eyeOpen = 0.23
            pose.eyeWidth = 1.22
            pose.eyeArch = -0.69
        case .sad:
            pose.gazeY += 0.42
            pose.eyeOpen = 0.43
            pose.eyeWidth = 1.23
            pose.eyeTilt = 24
            pose.eyeArch = -0.27
        }

        return pose
    }

    private static func basePose(for state: BotState) -> BotPose {
        switch state {
        case .idle:
            BotPose()
        case .listening:
            BotPose(
                offsetY: -0.024,
                scaleX: 0.975,
                scaleY: 1.065,
                rotation: -7,
                gazeY: -0.18,
                eyeOpen: 1.19,
                eyeWidth: 0.94
            )
        case .thinking:
            BotPose(
                offsetX: 0.014,
                scaleX: 0.985,
                scaleY: 1.025,
                rotation: 8,
                gazeX: 0.43,
                gazeY: -0.56,
                eyeOpen: 0.79,
                eyeTilt: -9
            )
        case .speaking:
            BotPose(
                offsetY: -0.015,
                scaleX: 1.015,
                scaleY: 1.025,
                gazeY: -0.05,
                eyeOpen: 0.92,
                eyeWidth: 1.15
            )
        case .reading:
            BotPose(
                offsetY: 0.012,
                scaleX: 1.01,
                scaleY: 0.985,
                rotation: -3,
                gazeX: -0.78,
                gazeY: 0.12,
                eyeOpen: 0.80,
                eyeWidth: 1.06
            )
        case .happy:
            BotPose(
                offsetY: 0.012,
                scaleX: 1.055,
                scaleY: 0.97,
                rotation: -3,
                gazeY: -0.22,
                eyeOpen: 0.59,
                eyeWidth: 1.28,
                eyeTilt: 18
            )
        case .sad:
            BotPose(
                offsetY: 0.035,
                scaleX: 1.05,
                scaleY: 0.93,
                rotation: 6,
                gazeX: -0.08,
                gazeY: 0.40,
                eyeOpen: 0.50,
                eyeWidth: 1.18,
                eyeTilt: 22
            )
        case .surprised:
            BotPose(
                offsetY: -0.040,
                scaleX: 0.93,
                scaleY: 1.10,
                rotation: -4,
                gazeY: -0.12,
                eyeOpen: 1.40,
                eyeWidth: 1.16
            )
        case .resting:
            BotPose(
                offsetY: 0.045,
                scaleX: 1.04,
                scaleY: 0.91,
                rotation: 10,
                gazeY: 0.14,
                eyeOpen: 0.16,
                eyeWidth: 1.12
            )
        case .loading:
            BotPose(loadingProgress: 1)
        }
    }

    /// A slow breath in, then a longer breath out that lets the body sink, every few seconds.
    private static func sighCurve(at time: TimeInterval, phase: Double) -> (inhale: Double, exhale: Double) {
        let period = 4.6
        let shifted = time + phase / (2 * .pi) * period
        let local = shifted - (shifted / period).rounded(.down) * period
        let inhale = local < 1.0 ? sin(.pi * local / 1.0) : 0
        let exhale = local >= 0.8 && local < 2.2 ? sin(.pi * (local - 0.8) / 1.4) : 0
        return (inhale, exhale)
    }

    /// A sharp jolt after entrance, followed by a damped wobble.
    private static func startleCurve(at time: TimeInterval) -> (jolt: Double, wobble: Double) {
        guard time.isFinite, time > 0, time < 1.0 else { return (0, 0) }
        let rise = 0.14
        let settle = 1 - smoothStep((time - 0.62) / 0.38)
        let jolt = time < rise ? smoothStep(time / rise) : exp(-(time - rise) * 4.5)
        let wobble = exp(-time * 3.2) * sin(2 * .pi * 3.5 * time)
        return (jolt * settle, wobble * settle)
    }

    /// Fixations step from left to right along a line, then the eyes sweep back and drop to the next line.
    private static func readingScan(at time: TimeInterval, phase: Double) -> (x: Double, y: Double, lineReturn: Double) {
        let lineDuration = 2.3
        let linesPerPage = 4.0
        let sweepShare = 0.82
        let fixations = 4.0
        let width = 0.78
        let firstLine = 0.12
        let lineSpacing = 0.14

        let shifted = time + phase / (2 * .pi) * lineDuration
        let line = (shifted / lineDuration).rounded(.down)
        let progress = shifted / lineDuration - line
        let index = line.truncatingRemainder(dividingBy: linesPerPage)
        let lineY = firstLine + lineSpacing * index
        let nextLineY = index + 1 < linesPerPage ? lineY + lineSpacing : firstLine

        guard progress >= sweepShare else {
            let position = progress / sweepShare * fixations
            let fixation = min(position.rounded(.down), fixations - 1)
            let saccade = smoothStep((position - fixation - 0.78) / 0.22)
            let along = (fixation + saccade) / fixations
            return (-width + 2 * width * along, lineY, 0)
        }

        let back = smoothStep((progress - sweepShare) / (1 - sweepShare))
        return (width - 2 * width * back, lineY + (nextLineY - lineY) * back, sin(.pi * back))
    }

    private static func wave(at time: TimeInterval, frequency: Double, phase: Double) -> Double {
        sin((time.truncatingRemainder(dividingBy: 1 / frequency) * frequency) * 2 * .pi + phase)
    }

    private static func blink(at time: TimeInterval, phase: Double) -> Double {
        let interval = 4.25 + 0.42 * cos(phase)
        let firstCenter = 2.50 + 0.69 * sin(phase)
        let position = (time + interval - firstCenter).truncatingRemainder(dividingBy: interval)
        let distance = min(position, interval - position)
        return smoothStep((0.145 - distance) / 0.106)
    }

    private static func smoothStep(_ progress: Double) -> Double {
        let fraction = min(max(progress, 0), 1)
        return fraction * fraction * (3 - 2 * fraction)
    }

    private static func lidClosure(
        at time: TimeInterval,
        closing: TimeInterval,
        hold: TimeInterval,
        opening: TimeInterval
    ) -> Double {
        smoothStep(time / closing) * smoothStep((closing + hold + opening - time) / opening)
    }
}
