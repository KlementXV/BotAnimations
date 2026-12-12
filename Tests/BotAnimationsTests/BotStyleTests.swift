import BotAnimations
import SwiftUI
import XCTest

final class BotStyleTests: XCTestCase {
    func testBodyColorProvidesACompatibleSolidFill() {
        var style = BotStyle(silhouette: .orbit, bodyColor: .mint)
        XCTAssertEqual(style.bodyColor, .mint)
        XCTAssertEqual(style.eyeShape, .capsule)

        style.bodyFill = .linearGradient(start: .purple, end: .pink, angle: 90)
        XCTAssertEqual(style.bodyColor, .purple)

        style.bodyColor = .blue
        guard case .solid(let color) = style.bodyFill else {
            return XCTFail("Assigning bodyColor should replace the gradient with a solid fill")
        }
        XCTAssertEqual(color, .blue)
    }

    func testNewSilhouettesFitTheirDrawingRectangle() {
        let rect = CGRect(x: 12, y: 29, width: 120, height: 80)
        let silhouettes: [BotSilhouette] = [
            .egg, .heart, .cloud, .dome, .doubleDome, .bean, .rosette,
            .ghost, .beacon, .sprout, .tuft,
            .roundedRectangle(cornerRadius: 0.3),
            .superellipse(exponent: 2), .superellipse(exponent: 8),
            .star(points: 3, innerRadius: 0.4), .star(points: 12, innerRadius: 0.85),
            .polygon(sides: 3), .polygon(sides: 6), .polygon(sides: 16)
        ]

        for silhouette in silhouettes {
            let path = silhouette.path(in: rect)
            XCTAssertTrue(rect.insetBy(dx: -0.01, dy: -0.01).contains(path.boundingRect))
            XCTAssertTrue(path.contains(CGPoint(x: rect.midX, y: rect.midY)))
        }
    }

    func testFeatheredWingHasAnInsetHinge() {
        XCTAssertNil(BotStyle.orbit.wings)
        let wings = BotWings.feathered
        XCTAssertNil(wings.color)

        let rect = CGRect(x: 11, y: 25, width: 45, height: 60)
        let outline = wings.silhouette.path(in: rect)
        XCTAssertTrue(rect.contains(outline.boundingRect))
        XCTAssertTrue(outline.contains(CGPoint(x: rect.minX + 0.1 * rect.width, y: rect.minY + 0.7 * rect.height)))
        XCTAssertLessThan(outline.boundingRect.minY, rect.minY + 0.15 * rect.height)
        XCTAssertGreaterThan(outline.boundingRect.maxX, rect.minX + 0.9 * rect.width)
    }

    func testPolygonClampsUnsupportedSideCounts() {
        let rect = CGRect(x: 0, y: 0, width: 120, height: 80)
        let triangle = BotSilhouette.polygon(sides: 3, rounding: 0).path(in: rect)
        let manySides = BotSilhouette.polygon(sides: 16, rounding: 0.5).path(in: rect)

        XCTAssertEqual(BotSilhouette.polygon(sides: Int.min, rounding: -.infinity).path(in: rect), triangle)
        XCTAssertEqual(BotSilhouette.polygon(sides: Int.max, rounding: 1).path(in: rect), manySides)
    }

    func testSuperellipseTradesCurvatureForFullerCorners() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let oval = BotSilhouette.superellipse(exponent: 2).path(in: rect)
        let softSquare = BotSilhouette.superellipse(exponent: 8).path(in: rect)
        let nearCorner = CGPoint(x: 89, y: 89)

        XCTAssertFalse(oval.contains(nearCorner))
        XCTAssertTrue(softSquare.contains(nearCorner))
        XCTAssertEqual(BotSilhouette.superellipse(exponent: .nan).path(in: rect), oval)
        XCTAssertEqual(BotSilhouette.superellipse(exponent: 100).path(in: rect), softSquare)
    }

    func testStarClampsItsPointCountAndInnerRadius() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let deep = BotSilhouette.star(points: 3, innerRadius: 0.4).path(in: rect)
        let shallow = BotSilhouette.star(points: 12, innerRadius: 0.85).path(in: rect)
        let standard = BotSilhouette.star(points: 5).path(in: rect)

        XCTAssertEqual(BotSilhouette.star(points: Int.min, innerRadius: 0).path(in: rect), deep)
        XCTAssertEqual(BotSilhouette.star(points: Int.max, innerRadius: 1).path(in: rect), shallow)
        XCTAssertEqual(BotSilhouette.star(points: 5, innerRadius: .infinity).path(in: rect), standard)
    }

    func testSilhouetteEyeCenterCanBeRecommendedForCustomShapes() {
        let standard = BotSilhouette { Path(ellipseIn: $0) }
        let custom = BotSilhouette(preferredEyeCenterY: 0.62) { Path(ellipseIn: $0) }
        let invalid = BotSilhouette(preferredEyeCenterY: .nan) { Path(ellipseIn: $0) }

        XCTAssertEqual(standard.preferredEyeCenterY, 0.5)
        XCTAssertEqual(custom.preferredEyeCenterY, 0.62)
        XCTAssertEqual(invalid.preferredEyeCenterY, 0.5)
        XCTAssertGreaterThan(BotSilhouette.droplet.preferredEyeCenterY, standard.preferredEyeCenterY)
    }

    func testStyleDefaultsToTheSilhouetteEyeOffset() {
        let silhouette = BotSilhouette(preferredEyeCenterY: 0.75) { rect in
            Path(ellipseIn: rect.insetBy(dx: 0, dy: rect.height * 0.25))
        }
        let style = BotStyle(silhouette: silhouette, bodyColor: .mint)
        let explicit = BotStyle(silhouette: silhouette, bodyFill: .solid(.mint), eyeVerticalOffset: -0.1)

        XCTAssertEqual(silhouette.preferredEyeVerticalOffset, 0.125, accuracy: 1e-8)
        XCTAssertEqual(style.eyeVerticalOffset, 0.125, accuracy: 1e-8)
        XCTAssertEqual(explicit.eyeVerticalOffset, -0.1)
        XCTAssertEqual(BotStyle.orbit.eyeVerticalOffset, -0.025)
        XCTAssertEqual(BotSilhouette.star(points: 3).preferredEyeVerticalOffset, 0.02, accuracy: 1e-6)
    }

    func testButterflyWingKeepsTheDefaultHingeAndAllowsCustomization() {
        let rect = CGRect(x: 11, y: 25, width: 45, height: 60)
        let butterfly = BotWings.butterfly
        let feathered = BotWings.feathered

        XCTAssertEqual(butterfly.size, 1)
        XCTAssertEqual(butterfly.hingeX, 0.25)
        XCTAssertEqual(butterfly.hingeY, -0.025)
        XCTAssertTrue(rect.contains(butterfly.silhouette.path(in: rect).boundingRect))
        XCTAssertNotEqual(butterfly.silhouette.path(in: rect), feathered.silhouette.path(in: rect))

        let adjusted = BotWings(silhouette: butterfly.silhouette, size: 1.3, hingeX: 0.2, hingeY: 0.1)
        XCTAssertEqual(adjusted.size, 1.3)
        XCTAssertEqual(adjusted.hingeX, 0.2)
        XCTAssertEqual(adjusted.hingeY, 0.1)
    }
}
