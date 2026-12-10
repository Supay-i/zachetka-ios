import XCTest
@testable import Zachetka

/// Пороги баллов и перевод баллов в оценку
final class GradeScaleTests: XCTestCase {

    func testDefaultScaleValues() {
        let scale = GradeScale()
        XCTAssertEqual(scale.satisfactory, 50)
        XCTAssertEqual(scale.good, 65)
        XCTAssertEqual(scale.excellent, 85)
        XCTAssertEqual(scale.automatic, 60)
        XCTAssertTrue(scale.isValid)
    }

    func testGradeBoundaries() {
        let scale = GradeScale()
        let expected: [(Double, Int)] = [
            (0, 2), (49.9, 2),
            (50, 3), (64.9, 3),
            (65, 4), (84.9, 4),
            (85, 5), (100, 5), (120, 5)
        ]
        for (points, grade) in expected {
            XCTAssertEqual(scale.grade(for: points), grade, "для \(points) баллов")
        }
    }

    func testCustomScaleChangesBoundaries() {
        let scale = GradeScale(satisfactory: 30, good: 45, excellent: 60, automatic: 40)
        XCTAssertEqual(scale.grade(for: 29), 2)
        XCTAssertEqual(scale.grade(for: 30), 3)
        XCTAssertEqual(scale.grade(for: 45), 4)
        XCTAssertEqual(scale.grade(for: 60), 5)
        XCTAssertTrue(scale.isValid)
    }

    func testThresholdsMustGrow() {
        XCTAssertFalse(GradeScale(satisfactory: 50, good: 50, excellent: 85, automatic: 60).isValid)
        XCTAssertFalse(GradeScale(satisfactory: 70, good: 65, excellent: 85, automatic: 60).isValid)
        XCTAssertFalse(GradeScale(satisfactory: 50, good: 65, excellent: 65, automatic: 60).isValid)
        XCTAssertFalse(GradeScale(satisfactory: 50, good: 65, excellent: 60, automatic: 60).isValid)
    }

    func testThresholdsMustBePositive() {
        XCTAssertFalse(GradeScale(satisfactory: 0, good: 65, excellent: 85, automatic: 60).isValid)
        XCTAssertFalse(GradeScale(satisfactory: -5, good: 65, excellent: 85, automatic: 60).isValid)
        XCTAssertFalse(GradeScale(satisfactory: 50, good: 65, excellent: 85, automatic: 0).isValid)
    }

    func testAutomaticMayBeAnywhereAboveZero() {
        // «Автомат» не обязан лежать между оценками: у преподавателя он может быть любым
        XCTAssertTrue(GradeScale(satisfactory: 50, good: 65, excellent: 85, automatic: 40).isValid)
        XCTAssertTrue(GradeScale(satisfactory: 50, good: 65, excellent: 85, automatic: 90).isValid)
    }
}
