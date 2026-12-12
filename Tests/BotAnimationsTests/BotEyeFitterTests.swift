import SwiftUI
import XCTest
@testable import BotAnimations

final class BotEyeFitterTests: XCTestCase {
    private let styles: [BotStyle] = [
        .orbit, .pebble, .spark, .droplet,
        .dome, .doubleDome, .bean, .rosette,
        .ghost,
        .beacon, .sprout, .tuft
    ]

    func testEyesAtRestAreUnchanged() {
        for style in styles {
            let fitter = BotEyeFitter(face: face(for: style.silhouette), shape: style.eyeShape)
            let eyes = eyes(for: style)
            let rest = CGPoint(x: 0, y: style.eyeVerticalOffset * 100)
            let placement = fitter.place(
                eyes, restingCenter: rest, gazeOffset: .zero,
                preferredCenterY: style.silhouette.preferredEyeCenterY
            )
            XCTAssertEqual(placement?.centers, eyes.map { CGPoint(x: $0.offset.x, y: rest.y) })
            XCTAssertEqual(placement?.scale, 1)
        }
    }

    func testExtremeGazeKeepsBothEyesInsideAndTheirSpacingFixed() throws {
        for style in styles {
            let face = face(for: style.silhouette)
            let fitter = BotEyeFitter(face: face, shape: style.eyeShape)
            let eyes = eyes(for: style, tilt: .degrees(8))
            let rest = CGPoint(x: 0, y: style.eyeVerticalOffset * 100)
            let targets = [CGSize(width: -40, height: 0), CGSize(width: 40, height: 0),
                           CGSize(width: 0, height: -40), CGSize(width: 0, height: 40)]
            for target in targets {
                let placement = try XCTUnwrap(fitter.place(
                    eyes, restingCenter: rest, gazeOffset: target,
                    preferredCenterY: style.silhouette.preferredEyeCenterY
                ))
                XCTAssertEqual(placement.scale, 1)
                XCTAssertEqual(placement.centers[1].x - placement.centers[0].x, style.eyeSpacing * 100, accuracy: 1e-8)
                assertFits(placement, eyes: eyes, fitter: fitter)
            }
        }
    }

    func testOversizedEyesAndTheirSpacingShrinkTogether() throws {
        let fitter = BotEyeFitter(face: face(for: .orbit), shape: .oval)
        let eyes = [-1.0, 1.0].map {
            BotEyeFitter.Eye(offset: CGPoint(x: $0 * 24, y: 0), size: CGSize(width: 46, height: 76), tilt: .zero)
        }
        let placement = try XCTUnwrap(fitter.place(eyes, restingCenter: .zero, gazeOffset: .zero, preferredCenterY: 0.5))
        XCTAssertLessThan(placement.scale, 1)
        XCTAssertGreaterThan(placement.scale, 0.3)
        XCTAssertEqual(placement.centers[1].x - placement.centers[0].x, 48 * placement.scale, accuracy: 1e-8)
        assertFits(placement, eyes: eyes, fitter: fitter)
    }

    func testInvalidRestingCenterUsesTheSilhouettesPreferredHeight() throws {
        let face = Path(CGRect(x: -50, y: 10, width: 100, height: 50))
        let fitter = BotEyeFitter(face: face, shape: .capsule)
        let eyes = eyes(for: .orbit)
        let placement = try XCTUnwrap(fitter.place(eyes, restingCenter: .zero, gazeOffset: .zero, preferredCenterY: 0.6))
        XCTAssertEqual(placement.scale, 1)
        XCTAssertEqual(placement.centers.map(\.y), [40, 40])
        assertFits(placement, eyes: eyes, fitter: fitter)
    }

    func testHighEyesOnDropletMoveInwardBeforeShrinkingTooFar() throws {
        let fitter = BotEyeFitter(face: face(for: .droplet), shape: .capsule)
        let eyes = [-21.0, 21.0].map {
            BotEyeFitter.Eye(offset: CGPoint(x: $0, y: 0), size: CGSize(width: 19, height: 28), tilt: .zero)
        }
        let placement = try XCTUnwrap(fitter.place(
            eyes, restingCenter: CGPoint(x: 0, y: -20),
            gazeOffset: CGSize(width: 11.5, height: -11.5), preferredCenterY: BotSilhouette.droplet.preferredEyeCenterY
        ))

        XCTAssertGreaterThanOrEqual(placement.scale, 0.65)
        XCTAssertGreaterThan(placement.centers[0].y, -20)
        XCTAssertEqual(placement.centers[1].x - placement.centers[0].x, 42 * placement.scale, accuracy: 1e-8)
        assertFits(placement, eyes: eyes, fitter: fitter)
    }

    private func face(for silhouette: BotSilhouette) -> Path {
        silhouette.path(in: CGRect(x: -50, y: -50, width: 100, height: 100))
    }

    private func eyes(for style: BotStyle, tilt: Angle = .zero) -> [BotEyeFitter.Eye] {
        [-1.0, 1.0].map {
            BotEyeFitter.Eye(
                offset: CGPoint(x: $0 * style.eyeSpacing * 50, y: 0),
                size: CGSize(width: style.eyeWidth * 100, height: style.eyeHeight * 100),
                tilt: tilt
            )
        }
    }

    private func assertFits(_ placement: BotEyeFitter.Placement, eyes: [BotEyeFitter.Eye], fitter: BotEyeFitter) {
        for (eye, center) in zip(eyes, placement.centers) {
            let outline = BotEyeFitter.outline(of: fitter.shape, size: eye.size, tilt: eye.tilt)
            for point in outline {
                let edge = CGPoint(x: center.x + point.x * placement.scale, y: center.y + point.y * placement.scale)
                XCTAssertTrue(fitter.face.contains(edge), "Eye leaves the face at \(edge)")
            }
        }
    }
}
