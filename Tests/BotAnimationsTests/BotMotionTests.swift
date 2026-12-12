import XCTest
@testable import BotAnimations

final class BotMotionTests: XCTestCase {
    func testGazeClampsEachCoordinate() {
        XCTAssertEqual(BotGaze(x: 2, y: -2), BotGaze(x: 1, y: -1))
        XCTAssertEqual(BotGaze(x: .infinity, y: .nan), .center)
    }

    func testBlinkStartsWithOpenEyesAndIsStaggered() {
        XCTAssertEqual(pose(.idle, at: 0).eyeOpen, 1)
        XCTAssertLessThan(pose(.idle, at: 2.50).eyeOpen, 0.2)
        XCTAssertEqual(pose(.idle, at: 2.50, phase: .pi / 2).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: 2.80).eyeOpen, 1)
    }

    func testZeroIdleMotionKeepsBodyStillAndAllowsExplicitGestures() {
        for state in [BotState.idle, .resting] {
            for expression in [BotExpression.automatic, .surprised] {
                let stationary = pose(state, at: 0, reduceMotion: true, expression: expression)
                XCTAssertEqual(pose(state, at: 0.43, expression: expression, idleMotion: 0), stationary)
                XCTAssertEqual(pose(state, at: 2.50, expression: expression, idleMotion: 0, blinkSpeed: 0), stationary)
            }
        }

        let stationary = pose(.idle, at: 2.50, idleMotion: 0, blinkSpeed: 0)
        XCTAssertLessThan(BotMotion.apply(.blink, to: stationary, elapsed: 0.08).eyeOpen, stationary.eyeOpen)
    }

    func testIdleMotionScalesBreathingRotationAndGaze() {
        for state in [BotState.idle, .resting] {
            let stationary = pose(state, at: 0.43, idleMotion: 0)
            let gentle = pose(state, at: 0.43, idleMotion: 0.25)
            let regular = pose(state, at: 0.43, idleMotion: 0.50)
            let lively = pose(state, at: 0.43, idleMotion: 1)

            XCTAssertLessThan(abs(gentle.rotation - stationary.rotation), abs(regular.rotation - stationary.rotation))
            XCTAssertGreaterThan(abs(lively.rotation - stationary.rotation), abs(regular.rotation - stationary.rotation))
            XCTAssertEqual(lively.offsetY - stationary.offsetY, 3 * (regular.offsetY - stationary.offsetY), accuracy: 1e-12)
        }

        XCTAssertLessThan(abs(pose(.idle, at: 0.43, idleMotion: 0.25).gazeX), abs(pose(.idle, at: 0.43).gazeX))
    }

    func testAutomaticBlinkSpeedChangesCadenceIndependentlyOfIdleMotion() {
        let standardBlink = pose(.idle, at: 2.50).eyeOpen
        XCTAssertLessThan(standardBlink, 0.2)
        XCTAssertEqual(pose(.idle, at: 1.25).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: 1.25, idleMotion: 0, blinkSpeed: 2).eyeOpen, standardBlink)
        XCTAssertEqual(pose(.idle, at: 5, idleMotion: 1, blinkSpeed: 0.5).eyeOpen, standardBlink)

        let noBlink = pose(.idle, at: 2.50, blinkSpeed: 0)
        let blink = pose(.idle, at: 2.50)
        XCTAssertEqual(noBlink.eyeOpen, 1)
        XCTAssertEqual(noBlink.offsetY, blink.offsetY)
        XCTAssertEqual(noBlink.rotation, blink.rotation)
        XCTAssertEqual(noBlink.gazeX, blink.gazeX)
    }

    func testAutomaticBlinkUsesSuppliedTimeAndRespectsSleepAndReducedMotion() {
        XCTAssertLessThan(pose(.idle, at: 0, blinkSpeed: 2, blinkElapsed: 2.50).eyeOpen, 0.2)
        XCTAssertEqual(pose(.idle, at: 1.25, blinkSpeed: 2, blinkElapsed: 0).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: 2.50, blinkSpeed: 0, blinkElapsed: 2.50).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: 1.25, reduceMotion: true, blinkSpeed: 2, blinkElapsed: 2.50).eyeOpen, 1)
        XCTAssertEqual(pose(.resting, at: 1.25, blinkSpeed: 2).eyeOpen, pose(.resting, at: 0).eyeOpen)
        XCTAssertEqual(pose(.idle, at: 1.25, expression: .sleepy, blinkSpeed: 2).eyeOpen, pose(.idle, at: 0, expression: .sleepy).eyeOpen)
    }

    func testAutomaticBlinkSpeedClampsAndFallsBackToDefault() {
        XCTAssertEqual(pose(.idle, at: 2.50, blinkSpeed: -1), pose(.idle, at: 2.50, blinkSpeed: 0))
        XCTAssertEqual(pose(.idle, at: 1.25, blinkSpeed: 3), pose(.idle, at: 1.25, blinkSpeed: 2))
        XCTAssertEqual(pose(.idle, at: 2.50, blinkSpeed: .nan), pose(.idle, at: 2.50))
        XCTAssertEqual(pose(.idle, at: 2.50, blinkSpeed: .infinity), pose(.idle, at: 2.50))
    }

    func testBlinkClockKeepsItsPhaseAcrossSpeedChangesAndPause() {
        var clock = BotBlinkClock(speed: 1)
        XCTAssertEqual(clock.elapsed(at: 2), 2)

        clock.setSpeed(2, at: 2)
        XCTAssertEqual(clock.elapsed(at: 2), 2)
        XCTAssertEqual(clock.elapsed(at: 2.5), 3)

        clock.setSpeed(0, at: 2.5)
        XCTAssertEqual(clock.elapsed(at: 4), 3)

        clock.setSpeed(0.5, at: 4)
        XCTAssertEqual(clock.elapsed(at: 4), 3)
        XCTAssertEqual(clock.elapsed(at: 6), 4)

        clock.setSpeed(.nan, at: 6)
        XCTAssertEqual(clock.speed, 1)
        XCTAssertEqual(clock.elapsed(at: 7), 5)
    }

    func testIdleMotionClampsAndFallsBackToDefault() {
        let sampleTime = 0.43
        let defaultPose = BotMotion.pose(for: .idle, elapsed: sampleTime, phase: 0, intensity: 0.6, reduceMotion: false)

        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: -1), pose(.idle, at: sampleTime, idleMotion: 0))
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: 2), pose(.idle, at: sampleTime, idleMotion: 1))
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: 0.5), defaultPose)
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: .nan), defaultPose)
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: .infinity), defaultPose)
    }

    func testIdleMotionDoesNotAffectOtherStatesOrOverrideReducedMotion() {
        for state in BotState.allCases where state != .idle && state != .resting {
            XCTAssertEqual(pose(state, at: 2.50, idleMotion: 0), pose(state, at: 2.50, idleMotion: 1))
        }

        for state in [BotState.idle, .resting] {
            XCTAssertEqual(pose(state, at: 0, idleMotion: 0), pose(state, at: 2.50, reduceMotion: true, idleMotion: 1))
        }
    }

    func testWingsAnimateOnlyWhenRequestedAndPreserveTheRestOfThePose() {
        for state in BotState.allCases where state != .loading {
            let plain = pose(state, at: 0.07)
            var winged = pose(state, at: 0.07, hasWings: true)

            XCTAssertEqual(plain.wingFlap, 0)
            XCTAssertNotEqual(winged.wingFlap, 0)
            winged.wingFlap = 0
            XCTAssertEqual(winged, plain)
        }
    }

    func testWingMotionRespectsIdleMobilityAndReducedMotion() {
        for state in [BotState.idle, .resting] {
            let gentle = pose(state, at: 0, phase: .pi / 2, idleMotion: 0.25, hasWings: true).wingFlap
            let regular = pose(state, at: 0, phase: .pi / 2, hasWings: true).wingFlap
            let lively = pose(state, at: 0, phase: .pi / 2, idleMotion: 1, hasWings: true).wingFlap

            XCTAssertLessThan(0, gentle)
            XCTAssertLessThan(gentle, regular)
            XCTAssertLessThan(regular, lively)
            XCTAssertLessThanOrEqual(lively, 20)
            XCTAssertEqual(pose(state, at: 0, phase: .pi / 2, idleMotion: 0, hasWings: true).wingFlap, 0)
        }

        XCTAssertEqual(pose(.happy, at: 0.07, reduceMotion: true, hasWings: true).wingFlap, 0)
        XCTAssertEqual(pose(.speaking, at: 0.07, intensity: 0, hasWings: true).wingFlap, 0)
    }

    func testWingsSettleAsTheMascotEntersLoading() {
        let opened = pose(.idle, at: 0, phase: .pi / 2, hasWings: true)
        let loading = pose(.loading, at: 0.07, hasWings: true)

        XCTAssertEqual(opened.wingFlap, 7, accuracy: 1e-12)
        XCTAssertEqual(loading.wingFlap, 0)
        XCTAssertEqual(opened.interpolated(to: loading, progress: 0.5).wingFlap, 3.5, accuracy: 1e-12)
    }

    func testSpeechMovementRespondsToIntensity() {
        let quiet = pose(.speaking, at: 0.20, intensity: 0)
        let loud = pose(.speaking, at: 0.20, intensity: 1)
        XCTAssertEqual(quiet, pose(.speaking, at: 0.80, intensity: 0))
        XCTAssertLessThan(loud.offsetY, quiet.offsetY)
        XCTAssertGreaterThan(loud.scaleY, quiet.scaleY)
        XCTAssertEqual(loud, pose(.speaking, at: 0.20, intensity: 2))
    }

    func testReducedMotionKeepsStatePosesStaticAndDistinct() {
        let states = BotState.allCases
        let stillPoses = states.map { pose($0, at: 0, reduceMotion: true) }
        let laterPoses = states.map { pose($0, at: 2.50, phase: 3, intensity: 1, reduceMotion: true) }
        XCTAssertEqual(stillPoses, laterPoses)
        for (index, pose) in stillPoses.enumerated() {
            XCTAssertFalse(stillPoses.prefix(index).contains(pose))
        }
    }

    func testTransitionPreservesItsEndpoints() {
        let start = pose(.idle, at: 0)
        let end = pose(.thinking, at: 0)
        XCTAssertEqual(start.interpolated(to: end, progress: -1), start)
        XCTAssertEqual(start.interpolated(to: end, progress: 2), end)
        XCTAssertEqual(
            start.interpolated(to: end, progress: 0.5).rotation,
            (start.rotation + end.rotation) / 2,
            accuracy: .ulpOfOne
        )
    }

    func testExpressionsChangeEyesWithoutChangingBodyMotion() {
        let automatic = BotMotion.pose(
            for: .speaking,
            elapsed: 0.18,
            phase: 0,
            intensity: 0.6,
            reduceMotion: false
        )
        let joyful = pose(.speaking, at: 0.18, expression: .joyful)
        XCTAssertEqual(automatic, pose(.speaking, at: 0.18, expression: .automatic))
        XCTAssertEqual(joyful.offsetX, automatic.offsetX)
        XCTAssertEqual(joyful.offsetY, automatic.offsetY)
        XCTAssertEqual(joyful.scaleX, automatic.scaleX)
        XCTAssertEqual(joyful.scaleY, automatic.scaleY)
        XCTAssertEqual(joyful.rotation, automatic.rotation)
        XCTAssertGreaterThan(joyful.eyeArch, 0)
        XCTAssertLessThan(joyful.eyeOpen, automatic.eyeOpen)
        XCTAssertLessThan(pose(.idle, at: 2.50, expression: .joyful).eyeOpen, joyful.eyeOpen)
    }

    func testExplicitExpressionsRemainDistinctWithReducedMotion() {
        let expressions = BotExpression.allCases.filter { $0 != .automatic }
        let initial = expressions.map { pose(.idle, at: 0, reduceMotion: true, expression: $0) }
        let later = expressions.map { pose(.idle, at: 2.50, reduceMotion: true, expression: $0) }
        XCTAssertEqual(initial, later)
        for (index, pose) in initial.enumerated() {
            XCTAssertFalse(initial.prefix(index).contains(pose))
        }
    }

    func testEyeActionsReturnToCurrentPose() {
        for animation in BotEyeAnimation.allCases {
            let initial = pose(.happy, at: 0)
            let later = pose(.happy, at: 1.30)
            XCTAssertEqual(BotMotion.apply(animation, to: initial, elapsed: -0.10), initial)
            XCTAssertNotEqual(BotMotion.apply(animation, to: initial, elapsed: 0.12), initial)
            XCTAssertEqual(BotMotion.apply(animation, to: later, elapsed: 1.30), later)
        }
    }

    func testWinkMovesOnlyTheRequestedEye() {
        let baseline = pose(.idle, at: 0, expression: .skeptical)
        let leftWink = BotMotion.apply(.winkLeft, to: baseline, elapsed: 0.15)
        let rightWink = BotMotion.apply(.winkRight, to: baseline, elapsed: 0.15)

        XCTAssertLessThan(leftWink.leftEyeOpen, baseline.leftEyeOpen)
        XCTAssertEqual(leftWink.rightEyeOpen, baseline.rightEyeOpen)
        XCTAssertEqual(rightWink.leftEyeOpen, baseline.leftEyeOpen)
        XCTAssertLessThan(rightWink.rightEyeOpen, baseline.rightEyeOpen)
    }

    func testInterruptedWinkCarriesItsVisibleEffectIntoTheNextGesture() {
        let baseline = pose(.thinking, at: 0.3, blinkSpeed: 0)
        let source = BotMotion.eyeGesture(for: .winkLeft, elapsed: 0.15)
        let visible = BotMotion.applyingEyeGesture(source, to: baseline)
        let retargeted = BotMotion.eyeGesture(for: .winkRight, elapsed: 0, from: source)
        let halfway = BotMotion.eyeGesture(for: .winkRight, elapsed: 0.07, from: source)
        let cancelled = BotMotion.eyeGesture(for: nil, elapsed: 0.14, from: source)

        XCTAssertEqual(BotMotion.applyingEyeGesture(retargeted, to: baseline), visible)
        XCTAssertGreaterThan(halfway.leftEyeOpen, source.leftEyeOpen)
        XCTAssertLessThan(halfway.leftEyeOpen, 1)
        XCTAssertLessThan(halfway.rightEyeOpen, 1)
        XCTAssertEqual(BotMotion.applyingEyeGesture(cancelled, to: baseline), baseline)
    }

    func testDoubleBlinkOpensBetweenClosures() {
        let baseline = pose(.idle, at: 0)
        XCTAssertLessThan(BotMotion.apply(.doubleBlink, to: baseline, elapsed: 0.08).eyeOpen, 0.2)
        XCTAssertEqual(BotMotion.apply(.doubleBlink, to: baseline, elapsed: 0.24).eyeOpen, 1)
        XCTAssertLessThan(BotMotion.apply(.doubleBlink, to: baseline, elapsed: 0.33).eyeOpen, 0.2)
    }

    func testGazeGesturesTemporarilyTakeOverGaze() {
        let baseline = pose(.idle, at: 0)
        let left = BotMotion.apply(.lookAround, to: baseline, elapsed: 0.27)
        let right = BotMotion.apply(.lookAround, to: baseline, elapsed: 0.81)
        let upward = BotMotion.apply(.eyeRoll, to: baseline, elapsed: 0.41)

        XCTAssertLessThan(left.gazeX, -0.5)
        XCTAssertGreaterThan(right.gazeX, 0.5)
        XCTAssertLessThan(upward.gazeY, -0.8)
        XCTAssertEqual(left.eyeGazeWeight, 0)
        XCTAssertEqual(upward.eyeGazeWeight, 0)
    }

    func testSadSlumpsAndSighs() {
        let neutral = pose(.idle, at: 0, blinkSpeed: 0)
        let samples = stride(from: 0.0, to: 4.6, by: 0.05).map { pose(.sad, at: $0, blinkSpeed: 0) }
        XCTAssertTrue(samples.allSatisfy { $0.offsetY > neutral.offsetY && $0.gazeY > 0.2 })
        XCTAssertTrue(samples.allSatisfy { $0.eyeOpen < neutral.eyeOpen })
        // The sigh lifts the body, then lets it sink lower than before.
        let heights = samples.map(\.offsetY)
        XCTAssertLessThan(heights.min()!, samples[0].offsetY)
        XCTAssertGreaterThan(heights.max()!, samples[0].offsetY)
    }

    func testSurprisedStartlesThenSettles() {
        let jolt = pose(.surprised, at: 0.10, blinkSpeed: 0)
        let settled = pose(.surprised, at: 2.0, blinkSpeed: 0)
        let neutral = pose(.idle, at: 0, blinkSpeed: 0)
        XCTAssertLessThan(jolt.offsetY, settled.offsetY)
        XCTAssertGreaterThan(jolt.eyeOpen, settled.eyeOpen)
        XCTAssertGreaterThan(settled.eyeOpen, neutral.eyeOpen)
        XCTAssertGreaterThan(settled.scaleY, neutral.scaleY)
        XCTAssertEqual(pose(.surprised, at: 2.9, blinkSpeed: 0), settled)
    }

    func testSurprisedReactionUsesTimeSinceEnteringTheState() {
        let initial = BotMotion.pose(
            for: .surprised, elapsed: 0.14, phase: 0,
            intensity: 1, reduceMotion: false, blinkSpeed: 0
        )
        let enteredLater = BotMotion.pose(
            for: .surprised, elapsed: 23, phase: 1.7,
            intensity: 1, reduceMotion: false, blinkSpeed: 0, stateElapsed: 0.14
        )
        XCTAssertEqual(enteredLater, initial)
    }

    func testReadingSweepsEachLineThenReturnsToTheNextOne() {
        let samples = stride(from: 0.0, to: 1.88, by: 0.02).map { pose(.reading, at: $0, blinkSpeed: 0) }
        let horizontal = samples.map(\.gazeX)
        XCTAssertLessThan(horizontal.first!, -0.6)
        XCTAssertGreaterThan(horizontal.max()!, 0.6)
        // Within a line the eyes only move rightward.
        for (previous, next) in zip(horizontal, horizontal.dropFirst()) {
            XCTAssertGreaterThanOrEqual(next, previous - 1e-9)
        }
        XCTAssertTrue(samples.allSatisfy { $0.gazeY > 0 }, "Reading looks down at the text")

        let firstLine = pose(.reading, at: 0.5, blinkSpeed: 0)
        let secondLine = pose(.reading, at: 2.8, blinkSpeed: 0)
        XCTAssertGreaterThan(secondLine.gazeY, firstLine.gazeY)
        XCTAssertLessThan(pose(.reading, at: 2.3, blinkSpeed: 0).gazeX, -0.6)
    }

    func testReadingIsContinuousAcrossLinesAndPages() {
        var previous = pose(.reading, at: 0, blinkSpeed: 0)
        for step in 1...1200 {
            let next = pose(.reading, at: Double(step) / 100, blinkSpeed: 0)
            XCTAssertLessThan(abs(next.gazeX - previous.gazeX), 0.3)
            XCTAssertLessThan(abs(next.gazeY - previous.gazeY), 0.15)
            previous = next
        }
    }

    private func pose(
        _ state: BotState,
        at elapsed: TimeInterval,
        phase: Double = 0,
        intensity: Double = 0.6,
        reduceMotion: Bool = false,
        expression: BotExpression = .automatic,
        idleMotion: Double = 0.5,
        blinkSpeed: Double = 1,
        blinkElapsed: TimeInterval? = nil,
        hasWings: Bool = false
    ) -> BotPose {
        BotMotion.pose(
            for: state,
            elapsed: elapsed,
            phase: phase,
            intensity: intensity,
            reduceMotion: reduceMotion,
            expression: expression,
            idleMotion: idleMotion,
            blinkSpeed: blinkSpeed,
            blinkElapsed: blinkElapsed,
            hasWings: hasWings
        )
    }
}
