import SwiftUI

/// A SwiftUI mascot with body states, expressions, and one-shot body and eye gestures.
public struct BotView: View {
    private let style: BotStyle
    private let appearance: PoseAppearance
    private let gaze: BotGaze?
    private let intensity: Double
    private let isAnimated: Bool
    private let eyeAction: BotEyeAction?
    private let bodyAction: BotBodyAction?
    private let idleMotion: Double
    private let blinkSpeed: Double
    private let isFrozen: Bool
    private let animationPreview: BotAnimationPreview?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate = Date()
    @State private var stateEnteredAt: Date?
    @State private var phase = Double.random(in: 0..<(2 * .pi))
    @State private var displayedAppearance: PoseAppearance
    @State private var displayedGaze: BotGaze?
    @State private var blinkClock: BotBlinkClock
    @State private var frozen: FrozenPresentation?
    @State private var pausedDuration: TimeInterval = 0
    @State private var poseTransition: PoseTransition?
    @State private var gazeTransition: GazeTransition?
    @State private var eyePlayback: EyePlayback?
    @State private var bodyPlayback: BodyPlayback?
    /// Set while a transition or gesture plays: frames come at full rate, then drop back to
    /// `restingFrameInterval` once the mascot only breathes and blinks.
    @State private var livelyToken: UUID?

    /// At rest the mascot moves slowly (breath, sway, blinks): half the frames look the same and
    /// cost half as much, which adds up with several mascots on screen.
    private static let restingFrameInterval: TimeInterval = 1 / 30
    private static let livelyFrameInterval: TimeInterval = 1 / 60
    /// Longer than any gesture or transition.
    private static let livelyHold: Duration = .seconds(2.5)

    /// - Parameters:
    ///   - style: The silhouette, palette, and eye layout.
    ///   - state: The movement and default expression that the mascot should display.
    ///     Use `.loading` to transform the mascot into a three-dot indicator.
    ///   - gaze: A target in normalized view coordinates. Use `nil` for the state's ambient gaze.
    ///   - intensity: Speech movement strength, from 0 to 1.
    ///   - isAnimated: Set to false to display still poses, such as in a style picker.
    ///   - expression: An optional override for the state’s automatic eye expression.
    ///   - eyeAction: A one-shot animation. Supply a new action to replay it, or nil to clear it.
    ///   - bodyAction: A one-shot body gesture. Supply a new action to replay it, or nil to stop it.
    ///   - idleMotion: Ambient body and gaze movement in `.idle` and `.resting`, from 0 to 1.
    ///   - blinkSpeed: Automatic blink speed, from 0 (off) to 2 (twice normal speed).
    ///   - isFrozen: Hold the displayed mascot and stop driving animation frames until released.
    ///   - animationPreview: Sample the actions over a still state pose at the supplied time.
    ///     Frozen and reduced-motion presentations take precedence over gesture playback.
    public init(
        style: BotStyle = .orbit,
        state: BotState = .idle,
        gaze: BotGaze? = nil,
        intensity: Double = 0.65,
        isAnimated: Bool = true,
        expression: BotExpression = .automatic,
        eyeAction: BotEyeAction? = nil,
        bodyAction: BotBodyAction? = nil,
        idleMotion: Double = 0.5,
        blinkSpeed: Double = 1,
        isFrozen: Bool = false,
        animationPreview: BotAnimationPreview? = nil
    ) {
        let appearance = PoseAppearance(state: state, expression: expression)
        self.style = style
        self.appearance = appearance
        _displayedAppearance = State(initialValue: appearance)
        _displayedGaze = State(initialValue: gaze)
        _blinkClock = State(initialValue: BotBlinkClock(speed: blinkSpeed))
        self.gaze = gaze
        self.intensity = intensity
        self.isAnimated = isAnimated
        self.eyeAction = eyeAction
        self.bodyAction = bodyAction
        self.idleMotion = idleMotion
        self.blinkSpeed = blinkSpeed
        self.isFrozen = isFrozen
        self.animationPreview = animationPreview
    }

    public var body: some View {
        content
        .aspectRatio(1, contentMode: .fit)
        .onChange(of: isFrozen, initial: true) { previous, shouldFreeze in
            if shouldFreeze {
                freeze(initially: previous == shouldFreeze)
            } else {
                thaw()
            }
        }
        .onChange(of: appearance) { _, target in
            guard !isFrozen, target != displayedAppearance else { return }
            updateAppearance(to: target, at: animationDate(at: Date()))
        }
        .onChange(of: gaze) { _, target in
            guard !isFrozen, target != displayedGaze else { return }
            let now = animationDate(at: Date())
            let direction = currentGaze(at: now)
            displayedGaze = target
            if motionEnabled {
                gazeTransition = GazeTransition(from: direction, start: now)
                liven()
            }
        }
        .onChange(of: blinkSpeed) { _, speed in
            let elapsed = animationDate(at: Date()).timeIntervalSince(startDate)
            blinkClock.setSpeed(speed, at: elapsed)
        }
        .onChange(of: eyeAction?.id, initial: true) {
            guard !isFrozen, animationPreview == nil else { return }
            updateEyeAction()
        }
        .onChange(of: bodyAction?.id, initial: true) {
            guard !isFrozen, animationPreview == nil else { return }
            updateBodyAction()
        }
        .onChange(of: animationPreview != nil) { _, isPreviewing in
            guard isPreviewing else { return }
            eyePlayback = nil
            bodyPlayback = nil
        }
        .onChange(of: motionEnabled) { _, enabled in
            guard !enabled else { return }
            poseTransition = nil
            gazeTransition = nil
            eyePlayback = nil
            bodyPlayback = nil
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Mascot"))
        .accessibilityValue(Text(accessibilityDescription(for: frozen?.appearance ?? appearance)))
    }

    private var motionEnabled: Bool { isAnimated && !reduceMotion }

    private var frameInterval: TimeInterval {
        let atRest = displayedAppearance.state == .idle || displayedAppearance.state == .resting
        return atRest && livelyToken == nil ? Self.restingFrameInterval : Self.livelyFrameInterval
    }

    /// Full frame rate for a while, for a transition or gesture that just started.
    private func liven() {
        guard motionEnabled else { return }
        let token = UUID()
        livelyToken = token
        Task { @MainActor in
            try? await Task.sleep(for: Self.livelyHold)
            if livelyToken == token { livelyToken = nil }
        }
    }

    @ViewBuilder private var content: some View {
        if let frozen {
            canvas(for: frozen.frame)
        } else if let animationPreview {
            canvas(for: previewPresentation(at: animationPreview.elapsed))
        } else {
            TimelineView(.animation(minimumInterval: frameInterval, paused: !motionEnabled || isFrozen)) { timeline in
                canvas(for: presentation(at: animationDate(at: timeline.date)))
            }
        }
    }

    private func accessibilityDescription(for appearance: PoseAppearance) -> String {
        let state = appearance.state.rawValue.capitalized
        guard appearance.state != .loading, appearance.expression != .automatic else { return state }
        return "\(state), \(appearance.expression.rawValue.capitalized)"
    }

    private func animationDate(at date: Date) -> Date {
        (frozen?.date ?? date).addingTimeInterval(-pausedDuration)
    }

    private func presentation(at date: Date) -> BotPresentation {
        let body = bodyPose(at: date)
        let pose = animatedPose(at: date, body: body)
        let isSettlingAfterFreeze = poseTransition?.fitBody == true && (poseTransition?.progress(at: date) ?? 1) < 1
        return BotPresentation(
            style: style,
            pose: pose,
            gaze: currentGaze(at: date),
            loading: loadingFrame(at: date, for: pose),
            fitBody: body != BotBodyPose() || isSettlingAfterFreeze,
            time: motionEnabled ? date.timeIntervalSince(startDate) : 0
        )
    }

    private func previewPresentation(at elapsed: TimeInterval) -> BotPresentation {
        let still = BotMotion.pose(
            for: appearance.state,
            elapsed: 0,
            phase: 0,
            intensity: intensity,
            reduceMotion: true,
            expression: appearance.expression
        )
        let showsGestures = motionEnabled && appearance.state != .loading
        let body = BotBodyMotion.pose(for: showsGestures ? bodyAction?.animation : nil, elapsed: elapsed)
        var pose = body.applying(to: still, hasWings: style.wings != nil)
        if showsGestures, let animation = eyeAction?.animation {
            pose = BotMotion.apply(animation, to: pose, elapsed: elapsed)
        }
        let loading = appearance.state == .loading
            ? BotLoadingMotion.frame(progress: 1, elapsed: 0, reduceMotion: true)
            : nil
        return BotPresentation(
            style: style, pose: pose, gaze: BotGazeAim(gaze), loading: loading,
            fitBody: body != BotBodyPose()
        )
    }

    private func freeze(initially: Bool) {
        let now = Date()
        if let animationPreview {
            frozen = FrozenPresentation(
                frame: previewPresentation(at: animationPreview.elapsed),
                appearance: appearance,
                date: now
            )
        } else if initially {
            let pose = BotMotion.pose(
                for: appearance.state,
                elapsed: 0,
                phase: phase,
                intensity: intensity,
                reduceMotion: true,
                expression: appearance.expression
            )
            let loading = pose.loadingProgress > 0
                ? BotLoadingMotion.frame(progress: pose.loadingProgress, elapsed: 0, reduceMotion: true)
                : nil
            frozen = FrozenPresentation(
                frame: BotPresentation(style: style, pose: pose, gaze: BotGazeAim(gaze), loading: loading, fitBody: false),
                appearance: appearance,
                date: now
            )
        } else {
            frozen = FrozenPresentation(
                frame: presentation(at: animationDate(at: now)),
                appearance: displayedAppearance,
                date: now
            )
        }
    }

    private func thaw() {
        guard let frozen else { return }
        let now = Date()
        pausedDuration += max(0, now.timeIntervalSince(frozen.date))
        self.frozen = nil

        let date = animationDate(at: now)
        eyePlayback = nil
        bodyPlayback = nil
        updateAppearance(to: appearance, at: date, from: frozen.frame)
        displayedGaze = gaze
        gazeTransition = motionEnabled ? GazeTransition(from: frozen.frame.gaze, start: date) : nil
        liven()
    }

    private func updateAppearance(to target: PoseAppearance, at now: Date, from snapshot: BotPresentation? = nil) {
        defer { displayedAppearance = target }

        let changingState = displayedAppearance.state != target.state
        guard motionEnabled else {
            if changingState { stateEnteredAt = now }
            return
        }
        guard snapshot != nil || displayedAppearance.state != .loading || target.state != .loading else { return }

        let enteringLoading = target.state == .loading
        var source = snapshot?.pose ?? (enteringLoading
            ? animatedPose(at: now, body: bodyPose(at: now))
            : pose(at: now, for: displayedAppearance))
        // Start from the visible orientation without unwinding completed revolutions.
        source.yaw = source.yaw.remainder(dividingBy: 360)
        let targetLoadingProgress = enteringLoading ? 1.0 : 0.0
        let distance = abs(targetLoadingProgress - source.loadingProgress)
        let duration: TimeInterval
        let loading: LoadingTransition?

        if !enteringLoading, displayedAppearance.state == .loading, source.loadingProgress == 1,
           let frame = snapshot?.loading ?? loadingFrame(at: now, for: source) {
            duration = BotLoadingMotion.returnDuration
            loading = .reassemble(from: frame)
        } else {
            let poseDuration = changingState && target.state == .surprised ? 0.18 : 0.32
            duration = max(poseDuration, distance * BotLoadingMotion.transitionDuration)
            if let snapshot {
                loading = snapshot.loading.map { .blend(from: $0) }
            } else if let active = poseTransition, active.loading != nil, active.progress(at: now) < 1,
               let frame = loadingFrame(at: now, for: source) {
                loading = .blend(from: frame)
            } else {
                loading = nil
            }
        }

        if changingState {
            // When returning from the dots, let the face become visible before its reaction.
            let delay = target.state == .surprised ? duration * source.loadingProgress * 0.78 : 0
            stateEnteredAt = now.addingTimeInterval(delay)
        }
        liven()
        poseTransition = PoseTransition(
            from: source,
            start: now,
            duration: duration,
            loading: loading,
            fitBody: snapshot?.fitBody ?? false
        )

        if enteringLoading {
            eyePlayback = nil
            bodyPlayback = nil
        }
    }

    private func updateBodyAction() {
        guard motionEnabled, appearance.state != .loading else {
            bodyPlayback = nil
            return
        }

        let now = animationDate(at: Date())
        let animation = bodyAction?.animation
        var source = bodyPose(at: now)
        source.yaw = source.yaw.remainder(dividingBy: 360)
        source.pitch = source.pitch.remainder(dividingBy: 360)
        bodyPlayback = animation == nil && source == BotBodyPose()
            ? nil
            : BodyPlayback(animation: animation, from: source, start: now)
        if bodyPlayback != nil { liven() }
    }

    private func updateEyeAction() {
        guard motionEnabled, appearance.state != .loading else {
            eyePlayback = nil
            return
        }
        let now = animationDate(at: Date())
        let animation = eyeAction?.animation
        let source = eyeGesture(at: now)
        eyePlayback = animation == nil && source == BotPose()
            ? nil
            : EyePlayback(animation: animation, from: source, start: now)
        if eyePlayback != nil { liven() }
    }

    private func eyeGesture(at date: Date) -> BotPose {
        guard motionEnabled, let eyePlayback else { return BotPose() }
        return BotMotion.eyeGesture(
            for: eyePlayback.animation,
            elapsed: date.timeIntervalSince(eyePlayback.start),
            from: eyePlayback.from
        )
    }

    private func bodyPose(at date: Date) -> BotBodyPose {
        guard motionEnabled, let bodyPlayback else { return BotBodyPose() }
        return BotBodyMotion.pose(
            for: bodyPlayback.animation,
            elapsed: date.timeIntervalSince(bodyPlayback.start),
            from: bodyPlayback.from
        )
    }

    private func animatedPose(at date: Date, body: BotBodyPose) -> BotPose {
        let base = pose(at: date, for: motionEnabled ? displayedAppearance : appearance)
        let pose = body.applying(to: base, hasWings: style.wings != nil)
        guard eyePlayback != nil else { return pose }
        return BotMotion.applyingEyeGesture(eyeGesture(at: date), to: pose)
    }

    private func pose(at date: Date, for target: PoseAppearance) -> BotPose {
        let elapsed = date.timeIntervalSince(startDate)
        let target = BotMotion.pose(
            for: target.state,
            elapsed: elapsed,
            phase: phase,
            intensity: intensity,
            reduceMotion: !motionEnabled,
            expression: target.expression,
            idleMotion: idleMotion,
            blinkSpeed: blinkClock.speed,
            blinkElapsed: blinkClock.elapsed(at: elapsed),
            hasWings: style.wings != nil,
            stateElapsed: date.timeIntervalSince(stateEnteredAt ?? startDate)
        )

        guard motionEnabled, let poseTransition else { return target }
        let progress = poseTransition.progress(at: date)
        guard progress < 1 else { return target }

        let eased = progress * progress * (3 - 2 * progress)
        var pose = poseTransition.from.interpolated(to: target, progress: eased)
        let contraction = target.loadingProgress - poseTransition.from.loadingProgress
        pose.offsetY += BotLoadingMotion.hopOffset(
            transitionProgress: progress,
            contraction: contraction
        )
        pose.yaw += BotLoadingMotion.yawAngle(
            transitionProgress: progress,
            contraction: contraction
        )
        return pose
    }

    private func currentGaze(at date: Date) -> BotGazeAim {
        let target = BotGazeAim(motionEnabled ? displayedGaze : gaze)
        guard motionEnabled, let gazeTransition else { return target }
        let progress = min(1, max(0, date.timeIntervalSince(gazeTransition.start) / 0.18))
        let eased = 1 - pow(1 - progress, 3)
        return gazeTransition.from.interpolated(to: target, progress: eased)
    }

    private func loadingFrame(at date: Date, for pose: BotPose) -> BotLoadingFrame? {
        let ordinary = pose.loadingProgress > 0
            ? BotLoadingMotion.frame(
                progress: pose.loadingProgress,
                elapsed: date.timeIntervalSince(startDate),
                reduceMotion: !motionEnabled,
                mascotOffsetY: pose.offsetY
            )
            : nil

        guard motionEnabled, let poseTransition, let loading = poseTransition.loading else { return ordinary }
        let progress = poseTransition.progress(at: date)
        guard progress < 1 else { return ordinary }

        switch loading {
        case .reassemble(let source):
            return BotLoadingMotion.reassembly(progress: progress, from: source)
        case .blend(let source):
            let eased = progress * progress * (3 - 2 * progress)
            return source.interpolated(to: ordinary ?? BotLoadingMotion.mascotFrame, progress: eased)
        }
    }

    private func canvas(for frame: BotPresentation) -> some View {
        Canvas { context, size in
            BotRenderer(style: frame.style).draw(
                in: context,
                size: size,
                pose: frame.pose,
                gaze: frame.gaze,
                loading: frame.loading,
                fitBody: frame.fitBody,
                time: frame.time
            )
        }
    }
}

private struct BotRenderer {
    let style: BotStyle

    func draw(
        in context: GraphicsContext,
        size: CGSize,
        pose: BotPose,
        gaze: BotGazeAim,
        loading: BotLoadingFrame?,
        fitBody: Bool,
        time: TimeInterval
    ) {
        let diameter = min(size.width, size.height) * 0.75
        guard diameter.isFinite, diameter > 0 else { return }

        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        if let loading {
            drawDots(loading.dots, in: context, center: center, diameter: diameter)
        }

        let bodyOpacity = loading?.mascotOpacity ?? 1
        guard bodyOpacity > 0 else { return }

        let bodyScale = loading?.mascotScale ?? 1
        let bodyStretch = loading?.bodyStretch ?? 1
        let bodyOffsetY = pose.offsetY + (loading?.bodyOffsetY ?? 0)
        let yaw = pose.yaw + (loading?.bodyYaw ?? 0)
        let turn = yaw == 0 ? BotTurn.front : BotTurn(degrees: yaw)
        let tip = pose.pitch == 0 ? BotTurn.front : BotTurn(degrees: pose.pitch)
        let backShade = max(turn.backShade, tip.backShade)
        let bodyCenter = CGPoint(x: center.x + diameter * pose.offsetX, y: center.y + diameter * bodyOffsetY)
        var mascot = context
        mascot.opacity *= bodyOpacity
        mascot.translateBy(x: bodyCenter.x, y: bodyCenter.y)
        mascot.rotate(by: .degrees(pose.rotation))
        mascot.scaleBy(x: pose.scaleX * bodyScale * bodyStretch, y: pose.scaleY * bodyScale / bodyStretch)

        let wingSpread = style.wings == nil ? 0 : self.wingSpread(at: bodyScale)
        let headDiameter = diameter * (1 - 0.36 * wingSpread)
        let headOffset = diameter * 0.045 * wingSpread
        let bounds = CGRect(
            x: -headDiameter / 2, y: -headDiameter / 2 + headOffset, width: headDiameter, height: headDiameter
        )
        let outline = style.silhouette.path(in: bounds, time: time)
        // A flip about the horizontal axis foreshortens the height, and turns the body upside down
        // while its back faces the viewer. It changes sides while thinnest so the swap is barely seen.
        let pitchRadians = pose.pitch * .pi / 180
        let tipScale = pose.pitch == 0
            ? 1
            : (cos(pitchRadians) < 0 ? -1 : 1) * hypot(cos(pitchRadians), 0.25 * sin(pitchRadians))
        let profileTransform = CGAffineTransform(scaleX: turn.widthScale, y: tipScale)
        let silhouette = profileTransform.isIdentity ? outline : outline.applying(profileTransform)
        guard !silhouette.isEmpty else { return }

        let wings = wingPaths(diameter: diameter, spread: wingSpread, flap: pose.wingFlap, profile: profileTransform)
        if fitBody || loading != nil || !wings.isEmpty {
            var rotatedBounds = silhouette.applying(mascot.transform).boundingRect
            for wing in wings {
                rotatedBounds = rotatedBounds.union(wing.applying(mascot.transform).boundingRect)
            }
            let inset = diameter * 0.015
            let fit = min(
                1,
                (bodyCenter.x - inset) / max(1, bodyCenter.x - rotatedBounds.minX),
                (size.width - bodyCenter.x - inset) / max(1, rotatedBounds.maxX - bodyCenter.x),
                (bodyCenter.y - inset) / max(1, bodyCenter.y - rotatedBounds.minY),
                (size.height - bodyCenter.y - inset) / max(1, rotatedBounds.maxY - bodyCenter.y)
            )
            if fit > 0 && fit < 1 { mascot.scaleBy(x: fit, y: fit) }
        }

        if style.silhouette.usesSoftLighting {
            let projectedBounds = silhouette.applying(mascot.transform).boundingRect
            let floor = max(center.y + outline.boundingRect.maxY, projectedBounds.maxY)
            var shadow = context
            shadow.opacity *= bodyOpacity
            shadow.addFilter(.blur(radius: diameter * 0.023))
            let shadowBounds = CGRect(
                x: projectedBounds.midX - projectedBounds.width * 0.44,
                y: floor - diameter * 0.008,
                width: projectedBounds.width * 0.88,
                height: diameter * 0.031
            )
            shadow.fill(Path(ellipseIn: shadowBounds), with: .color(.black.opacity(0.35)))
        }

        if !wings.isEmpty {
            let fill = style.wings?.color.map(BotFill.solid) ?? style.bodyFill
            var wingContext = mascot
            wingContext.opacity *= wingSpread * 0.94
            for wing in wings {
                fillBody(wing, within: wing.boundingRect, in: wingContext, fill: fill)
                if backShade > 0 {
                    wingContext.fill(wing, with: .color(.black.opacity(backShade)))
                }
            }
        }

        if style.silhouette.usesSoftLighting {
            fillSoftBody(silhouette, in: mascot)
        } else {
            fillBody(silhouette, within: bounds.applying(profileTransform), in: mascot)
        }
        if backShade > 0 {
            mascot.fill(silhouette, with: .color(.black.opacity(backShade)))
        }

        let eyesOpacity = loading?.eyesOpacity ?? 1
        guard eyesOpacity > 0 else { return }

        mascot.clip(to: silhouette)
        mascot.opacity *= eyesOpacity
        mascot.translateBy(x: 0, y: headOffset)
        var face = pose
        face.eyeOpen *= loading?.eyeOpenness ?? 1
        drawEyes(
            in: mascot,
            diameter: headDiameter,
            pose: face,
            gaze: gaze,
            turn: turn,
            tip: tip,
            faceOutline: outline.offsetBy(dx: 0, dy: -headOffset)
        )
    }

    private func wingSpread(at bodyScale: Double) -> Double {
        let progress = min(1, max(0, (bodyScale - 0.20) / 0.56))
        return progress * progress * (3 - 2 * progress)
    }

    private func wingPaths(diameter: CGFloat, spread: Double, flap: Double, profile: CGAffineTransform) -> [Path] {
        guard let wings = style.wings, spread > 0 else { return [] }

        let size = wings.size.isFinite ? min(max(wings.size, 0.25), 2) : 1
        let hingeX = wings.hingeX.isFinite ? min(max(wings.hingeX, 0), 0.6) : 0.25
        let hingeY = wings.hingeY.isFinite ? min(max(wings.hingeY, -0.5), 0.5) : -0.025
        let wingDiameter = diameter * size
        let bounds = CGRect(x: 0, y: -0.34 * wingDiameter, width: 0.38 * wingDiameter, height: 0.50 * wingDiameter)
        let outline = wings.silhouette.path(in: bounds)
        guard !outline.isEmpty else { return [] }

        let hinge = CGAffineTransform(translationX: hingeX * diameter, y: hingeY * diameter)
            .rotated(by: Angle.degrees(flap + 36 * (1 - spread)).radians)
            .scaledBy(x: 0.42 + 0.58 * spread, y: 1)
        let right = outline.applying(hinge)
        let left = right.applying(CGAffineTransform(scaleX: -1, y: 1))
        return [left.applying(profile), right.applying(profile)]
    }

    private func drawDots(_ dots: [BotLoadingDot], in context: GraphicsContext, center: CGPoint, diameter: CGFloat) {
        for dot in dots where dot.opacity > 0 {
            let size = diameter * BotLoadingMotion.dotDiameter * dot.scale
            let bounds = CGRect(
                x: center.x + diameter * dot.offsetX - size / 2,
                y: center.y + diameter * dot.offsetY - size / 2,
                width: size,
                height: size
            )

            var dotContext = context
            dotContext.opacity *= dot.opacity
            fillBody(Path(ellipseIn: bounds), within: bounds, in: dotContext)
        }
    }

    private func fillBody(_ outline: Path, within bounds: CGRect, in context: GraphicsContext, fill: BotFill? = nil) {
        context.fill(outline, with: bodyShading(for: fill ?? style.bodyFill, in: outline.boundingRect))
        context.fill(
            outline,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: .white.opacity(0.20), location: 0),
                    .init(color: .clear, location: 0.46),
                    .init(color: .black.opacity(0.16), location: 1)
                ]),
                startPoint: CGPoint(x: bounds.minX, y: bounds.minY),
                endPoint: CGPoint(x: bounds.maxX, y: bounds.maxY)
            )
        )
    }

    private func fillSoftBody(_ outline: Path, in context: GraphicsContext) {
        let bounds = outline.boundingRect
        let light = CGPoint(x: bounds.minX + bounds.width * 0.32, y: bounds.minY + bounds.height * 0.36)
        let radius = bounds.height
        context.fill(outline, with: bodyShading(for: style.bodyFill, in: bounds))
        context.fill(outline, with: .radialGradient(
            Gradient(colors: [.black.opacity(0), .black.opacity(0.31)]),
            center: light, startRadius: radius * 0.15, endRadius: radius * 0.74
        ))
        context.fill(outline, with: .radialGradient(
            Gradient(colors: [Color(red: 1, green: 0.96, blue: 0.88).opacity(0.62), .white.opacity(0)]),
            center: light, startRadius: 0, endRadius: radius * 0.44
        ))
        context.fill(outline, with: .radialGradient(
            Gradient(colors: [.white.opacity(0.34), .white.opacity(0)]),
            center: CGPoint(x: bounds.midX, y: bounds.maxY + radius * 0.01),
            startRadius: 0, endRadius: radius * 0.24
        ))
    }

    private func bodyShading(for fill: BotFill, in bounds: CGRect) -> GraphicsContext.Shading {
        switch fill {
        case .solid(let color):
            return .color(color)
        case .linearGradient(let start, let end, let angle):
            let degrees = angle.isFinite ? angle.truncatingRemainder(dividingBy: 360) : 0
            let radians = degrees * .pi / 180
            let dx = cos(radians)
            let dy = sin(radians)
            let halfLength = (abs(dx) * bounds.width + abs(dy) * bounds.height) / 2
            return .linearGradient(
                Gradient(colors: [start, end]),
                startPoint: CGPoint(x: bounds.midX - dx * halfLength, y: bounds.midY - dy * halfLength),
                endPoint: CGPoint(x: bounds.midX + dx * halfLength, y: bounds.midY + dy * halfLength)
            )
        }
    }

    private func drawEyes(
        in context: GraphicsContext,
        diameter: CGFloat,
        pose: BotPose,
        gaze: BotGazeAim,
        turn: BotTurn,
        tip: BotTurn,
        faceOutline: Path
    ) {
        let direction = gaze.direction(in: pose)
        let look = CGSize(width: direction.x * diameter * 0.115, height: direction.y * diameter * 0.115)
        let stylingWidth = style.eyeWidth * diameter
        let stylingHeight = style.eyeHeight * diameter
        let eyeSpacing = style.eyeSpacing * diameter
        let eyeVerticalOffset = style.eyeVerticalOffset * diameter
        guard stylingWidth.isFinite, stylingHeight.isFinite, stylingWidth > 0, stylingHeight > 0,
              eyeSpacing.isFinite, eyeVerticalOffset.isFinite else { return }

        let baseSize: CGSize
        switch style.eyeShape {
        case .capsule, .oval:
            baseSize = CGSize(width: stylingWidth, height: stylingHeight)
        case .round, .roundedSquare, .diamond:
            let size = stylingWidth.squareRoot() * stylingHeight.squareRoot()
            baseSize = CGSize(width: size, height: size)
        }

        let width = baseSize.width * pose.eyeWidth
        guard width.isFinite, width > 0 else { return }
        let expressions = [
            (side: -1.0, open: pose.leftEyeOpen, tilt: pose.leftEyeTilt, rise: pose.leftEyeOffsetY),
            (side: 1.0, open: pose.rightEyeOpen, tilt: pose.rightEyeTilt, rise: pose.rightEyeOffsetY)
        ]
        let eyes = expressions.map { eye in
            let openness = pose.eyeOpen * eye.open
            let geometry = BotEyeFitter.Eye(
                offset: CGPoint(x: eye.side * eyeSpacing / 2, y: eye.rise * diameter),
                // Fit at least the open eye so closing it near the edge does not change its position.
                size: CGSize(width: width, height: baseSize.height * max(1, openness)),
                tilt: .degrees(eye.side * pose.eyeTilt + eye.tilt)
            )
            return (geometry: geometry, openness: openness)
        }
        let fitter = BotEyeFitter(face: faceOutline, shape: style.eyeShape)
        guard let placement = fitter.place(
            eyes.map { $0.geometry },
            restingCenter: CGPoint(x: 0, y: eyeVerticalOffset),
            gazeOffset: look,
            preferredCenterY: style.silhouette.preferredEyeCenterY
        ) else { return }

        for (eye, center) in zip(eyes, placement.centers) {
            let height = baseSize.height * eye.openness
            guard height.isFinite, height > 0 else { continue }

            let projection = turn.eye(at: center.x / diameter)
            // The same projection along the vertical axis carries the face over the top during a flip.
            let tipped = tip.eye(at: center.y / diameter)
            guard projection.opacity > 0, tipped.opacity > 0 else { continue }

            var eyeContext = context
            eyeContext.opacity *= projection.opacity * tipped.opacity
            eyeContext.translateBy(x: projection.offsetX * diameter, y: tipped.offsetX * diameter)
            eyeContext.scaleBy(x: projection.widthScale, y: tipped.widthScale)
            eyeContext.rotate(by: eye.geometry.tilt)
            drawEye(
                in: eyeContext,
                width: width * placement.scale,
                height: height * placement.scale,
                arch: pose.eyeArch,
                openness: eye.openness
            )
        }
    }

    private func drawEye(in context: GraphicsContext, width: CGFloat, height: CGFloat, arch: Double, openness: Double) {
        let bounds = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        let archAmount = min(1, abs(arch))
        if archAmount < 1 {
            let outline: Path
            switch style.eyeShape {
            case .capsule:
                outline = Path(roundedRect: bounds, cornerRadius: min(width, height) / 2)
            case .round, .oval:
                outline = Path(ellipseIn: bounds)
            case .roundedSquare:
                outline = Path(roundedRect: bounds, cornerRadius: min(width, height) * 0.25)
            case .diamond:
                outline = Path { path in
                    path.move(to: CGPoint(x: 0, y: bounds.minY))
                    path.addLine(to: CGPoint(x: bounds.maxX, y: 0))
                    path.addLine(to: CGPoint(x: 0, y: bounds.maxY))
                    path.addLine(to: CGPoint(x: bounds.minX, y: 0))
                    path.closeSubpath()
                }
            }
            context.fill(outline, with: .color(style.eyeColor.opacity(1 - archAmount)))
            if style.silhouette.usesSoftLighting && openness > 0.42 {
                let glintSize = min(width, height) * 0.30
                let glint = CGRect(x: -width * 0.24, y: -height * 0.30, width: glintSize, height: glintSize)
                let glintOpacity = min(1, (openness - 0.42) * 2.5) * (1 - archAmount) * 0.86
                context.fill(Path(ellipseIn: glint), with: .color(.white.opacity(glintOpacity)))
            }
        }
        if archAmount > 0 {
            let rise = width * 0.52 * arch * min(1, openness * 3)
            let arc = Path { path in
                path.move(to: CGPoint(x: -width * 0.48, y: rise / 4))
                path.addQuadCurve(to: CGPoint(x: width * 0.48, y: rise / 4), control: CGPoint(x: 0, y: -rise * 0.75))
            }
            let thickness = min(width * 0.19, height * 0.65)
            context.stroke(arc, with: .color(style.eyeColor.opacity(archAmount)), style: StrokeStyle(lineWidth: thickness, lineCap: .round))
        }
    }
}

/// Fits both eyes to one face anchor, keeping their relative layout as the gaze moves.
struct BotEyeFitter {
    struct Eye {
        let offset: CGPoint
        let size: CGSize
        let tilt: Angle
    }

    struct Placement {
        let centers: [CGPoint]
        let scale: Double
    }

    let face: Path
    let shape: BotEyeShape

    private static let margin = 1.12
    private static let preferredScale = 0.65
    private static let minimumScale = 0.15
    private static let steps = 10

    func place(
        _ eyes: [Eye],
        restingCenter: CGPoint,
        gazeOffset: CGSize,
        preferredCenterY: Double
    ) -> Placement? {
        guard !face.isEmpty, !eyes.isEmpty else { return nil }
        var points: [CGPoint] = []
        for eye in eyes {
            let outline = Self.outline(of: shape, size: eye.size, tilt: eye.tilt)
            guard !outline.isEmpty else { return nil }
            points.append(eye.offset)
            points.append(contentsOf: outline.map {
                CGPoint(x: eye.offset.x + $0.x * Self.margin, y: eye.offset.y + $0.y * Self.margin)
            })
        }

        func fits(at center: CGPoint, scale: Double) -> Bool {
            points.allSatisfy {
                face.contains(CGPoint(x: center.x + $0.x * scale, y: center.y + $0.y * scale))
            }
        }

        func moved(from start: CGPoint, toward end: CGPoint, scale: Double) -> CGPoint {
            if fits(at: end, scale: scale) { return end }
            func point(at progress: Double) -> CGPoint {
                CGPoint(x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress)
            }
            let progress = Self.largest(from: 0, to: 1) { fits(at: point(at: $0), scale: scale) }
            return point(at: progress)
        }

        let rest: CGPoint
        let scale: Double
        if fits(at: restingCenter, scale: 1) {
            rest = restingCenter
            scale = 1
        } else if let anchor = restingAnchor(near: restingCenter, preferredCenterY: preferredCenterY, fits: {
            fits(at: $0, scale: Self.preferredScale)
        }) {
            // Move a crowded pair toward the face interior before shrinking it below a readable size.
            rest = fits(at: restingCenter, scale: Self.minimumScale)
                ? moved(from: anchor, toward: restingCenter, scale: Self.preferredScale)
                : anchor
            scale = fits(at: rest, scale: 1) ? 1 : Self.largest(from: Self.preferredScale, to: 1) {
                fits(at: rest, scale: $0)
            }
        } else {
            guard let anchor = restingAnchor(near: restingCenter, preferredCenterY: preferredCenterY, fits: {
                fits(at: $0, scale: Self.minimumScale)
            }) else { return nil }
            rest = anchor
            scale = fits(at: rest, scale: 1) ? 1 : Self.largest(from: Self.minimumScale, to: 1) {
                fits(at: rest, scale: $0)
            }
        }

        let target = CGPoint(x: rest.x + gazeOffset.width, y: rest.y + gazeOffset.height)
        let fittedCenter = moved(from: rest, toward: target, scale: scale)
        return Placement(centers: eyes.map {
            CGPoint(x: fittedCenter.x + $0.offset.x * scale, y: fittedCenter.y + $0.offset.y * scale)
        }, scale: scale)
    }

    private func restingAnchor(near rest: CGPoint, preferredCenterY: Double, fits: (CGPoint) -> Bool) -> CGPoint? {
        if fits(rest) { return rest }

        let bounds = face.boundingRect
        let preferredY = bounds.minY + bounds.height * preferredCenterY
        let verticalPositions = [preferredY, bounds.midY, bounds.minY + bounds.height / 4, bounds.maxY - bounds.height / 4]
        let horizontalPositions = [bounds.midX, bounds.minX + bounds.width / 4, bounds.maxX - bounds.width / 4]
        for y in verticalPositions {
            for x in horizontalPositions {
                let center = CGPoint(x: x, y: y)
                if fits(center) { return center }
            }
        }
        return nil
    }

    /// The largest value in the range that passes, assuming `lower` passes.
    private static func largest(from lower: Double, to upper: Double, passes: (Double) -> Bool) -> Double {
        var low = lower
        var high = upper
        for _ in 0..<steps {
            let middle = (low + high) / 2
            if passes(middle) { low = middle } else { high = middle }
        }
        return low
    }

    /// Points along the eye's outline, centered on the origin.
    static func outline(of shape: BotEyeShape, size: CGSize, tilt: Angle) -> [CGPoint] {
        let halfWidth = size.width / 2
        let halfHeight = size.height / 2
        guard halfWidth.isFinite, halfHeight.isFinite, halfWidth > 0, halfHeight > 0 else { return [] }

        var points: [CGPoint] = []
        switch shape {
        case .round, .oval:
            for index in 0..<16 {
                let angle = Double(index) / 16 * 2 * .pi
                points.append(CGPoint(x: halfWidth * cos(angle), y: halfHeight * sin(angle)))
            }
        case .capsule, .roundedSquare:
            let radius = min(halfWidth, halfHeight) * (shape == .capsule ? 1 : 0.5)
            let corners = [(1.0, 1.0), (-1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)]
            for (quadrant, corner) in corners.enumerated() {
                let centerX = corner.0 * (halfWidth - radius)
                let centerY = corner.1 * (halfHeight - radius)
                for step in 0...4 {
                    let angle = (Double(quadrant) + Double(step) / 4) * .pi / 2
                    points.append(CGPoint(x: centerX + radius * cos(angle), y: centerY + radius * sin(angle)))
                }
            }
        case .diamond:
            points = [
                CGPoint(x: 0, y: -halfHeight), CGPoint(x: halfWidth / 2, y: -halfHeight / 2),
                CGPoint(x: halfWidth, y: 0), CGPoint(x: halfWidth / 2, y: halfHeight / 2),
                CGPoint(x: 0, y: halfHeight), CGPoint(x: -halfWidth / 2, y: halfHeight / 2),
                CGPoint(x: -halfWidth, y: 0), CGPoint(x: -halfWidth / 2, y: -halfHeight / 2)
            ]
        }

        let rotation = CGAffineTransform(rotationAngle: tilt.radians)
        return tilt.radians == 0 ? points : points.map { $0.applying(rotation) }
    }
}

private struct PoseAppearance: Equatable {
    let state: BotState
    let expression: BotExpression
}

private struct BotPresentation {
    let style: BotStyle
    let pose: BotPose
    let gaze: BotGazeAim
    let loading: BotLoadingFrame?
    let fitBody: Bool
    /// Seconds of the outline's own motion, such as a ghost's sheet. Zero holds it still.
    var time: TimeInterval = 0
}

private struct FrozenPresentation {
    let frame: BotPresentation
    let appearance: PoseAppearance
    let date: Date
}

private struct PoseTransition {
    let from: BotPose
    let start: Date
    let duration: TimeInterval
    let loading: LoadingTransition?
    let fitBody: Bool

    func progress(at date: Date) -> Double {
        min(1, max(0, date.timeIntervalSince(start) / duration))
    }
}

private enum LoadingTransition {
    case reassemble(from: BotLoadingFrame)
    case blend(from: BotLoadingFrame)
}

private struct GazeTransition {
    let from: BotGazeAim
    let start: Date
}

struct BotGazeAim {
    // Store the target weighted by its influence so releasing it can blend directly into ambient gaze.
    private var x: Double
    private var y: Double
    private var influence: Double

    init(_ target: BotGaze?) {
        x = target?.x ?? 0
        y = target?.y ?? 0
        influence = target == nil ? 0 : 1
    }

    func interpolated(to target: Self, progress: Double) -> Self {
        var aim = self
        aim.x += (target.x - x) * progress
        aim.y += (target.y - y) * progress
        aim.influence += (target.influence - influence) * progress
        return aim
    }

    func direction(in pose: BotPose) -> BotGaze {
        BotGaze(
            x: pose.gazeX * (1 - influence) + pose.eyeGestureGazeX * influence + x * pose.eyeGazeWeight,
            y: pose.gazeY * (1 - influence) + pose.eyeGestureGazeY * influence + y * pose.eyeGazeWeight
        )
    }
}

private struct EyePlayback {
    let animation: BotEyeAnimation?
    let from: BotPose
    let start: Date
}

private struct BodyPlayback {
    let animation: BotBodyAnimation?
    let from: BotBodyPose
    let start: Date
}
