import XCTest
@testable import Zachetka

/// Сводка по предмету, текущая оценка, прогноз
final class SubjectStatsTests: XCTestCase {

    func testEmptySubjectHasZeroStats() {
        let s = makeSubject(works: []).stats
        XCTAssertEqual(s.earned, 0)
        XCTAssertEqual(s.maxTotal, 0)
        XCTAssertEqual(s.gradedMax, 0)
        XCTAssertEqual(s.remaining, 0)
        XCTAssertEqual(s.gradedCount, 0)
        XCTAssertEqual(s.totalCount, 0)
        XCTAssertEqual(s.lost, 0)
        XCTAssertEqual(s.bestPossible, 0)
        XCTAssertEqual(s.percent, 0)
    }

    func testPartiallyGradedSubject() {
        let subject = makeSubject(works: [
            makeWork(10, earned: 8),
            makeWork(10, earned: 5),
            makeWork(20),
            makeWork(10, earned: 10)
        ])
        let s = subject.stats
        XCTAssertEqual(s.earned, 23)
        XCTAssertEqual(s.maxTotal, 50)
        XCTAssertEqual(s.gradedMax, 30)
        XCTAssertEqual(s.remaining, 20)
        XCTAssertEqual(s.gradedCount, 3)
        XCTAssertEqual(s.totalCount, 4)
        XCTAssertEqual(s.lost, 7)
        XCTAssertEqual(s.bestPossible, 43)
        XCTAssertEqual(s.percent, 0.46, accuracy: 0.0001)
    }

    func testZeroPointsCountAsGradedWork() {
        let s = makeSubject(works: [makeWork(10, earned: 0), makeWork(10)]).stats
        XCTAssertEqual(s.gradedCount, 1)
        XCTAssertEqual(s.earned, 0)
        XCTAssertEqual(s.lost, 10)
        XCTAssertEqual(s.remaining, 10)
    }

    func testFullyGradedSubjectHasNothingRemaining() {
        let s = makeSubject(works: [makeWork(40, earned: 30), makeWork(60, earned: 55)]).stats
        XCTAssertEqual(s.remaining, 0)
        XCTAssertEqual(s.earned, 85)
        XCTAssertEqual(s.lost, 15)
        XCTAssertEqual(s.bestPossible, 85)
    }

    func testPercentIsCappedAtOneAndLostIsNeverNegative() {
        let s = makeSubject(works: [makeWork(10, earned: 12)]).stats
        XCTAssertEqual(s.percent, 1)
        XCTAssertEqual(s.lost, 0)
    }

    func testTemplateSubjectStartsWithFullRemainder() {
        var subject = Subject(name: "Шаблон")
        subject.works = Subject.templateWorks()
        let s = subject.stats
        XCTAssertEqual(s.maxTotal, 100)
        XCTAssertEqual(s.remaining, 100)
        XCTAssertEqual(s.earned, 0)
        XCTAssertEqual(s.totalCount, 8)
        XCTAssertEqual(s.gradedCount, 0)
    }

    // MARK: Текущая оценка

    func testCurrentGradeIsNilUntilSomethingIsGraded() {
        XCTAssertNil(makeSubject(works: []).currentGrade)
        XCTAssertNil(makeSubject(works: [makeWork(100)]).currentGrade)
    }

    func testCurrentGradeFollowsEarnedPoints() {
        func grade(_ earned: Double) -> Int? {
            return makeSubject(works: [makeWork(100, earned: earned)]).currentGrade
        }
        XCTAssertEqual(grade(49), 2)
        XCTAssertEqual(grade(50), 3)
        XCTAssertEqual(grade(70), 4)
        XCTAssertEqual(grade(85), 5)
    }

    func testCurrentGradeUsesSubjectScale() {
        let scale = GradeScale(satisfactory: 30, good: 45, excellent: 60, automatic: 40)
        let subject = makeSubject(scale: scale, works: [makeWork(100, earned: 46)])
        XCTAssertEqual(subject.currentGrade, 4)
    }

    func testUngradedWorksDoNotAffectCurrentGrade() {
        let subject = makeSubject(works: [makeWork(50, earned: 50), makeWork(50)])
        XCTAssertEqual(subject.currentGrade, 3)
    }

    // MARK: Прогноз

    func testForecastKeepsCurrentPercentage() throws {
        // 40 из 50 это 80%, значит за оставшиеся 50 ждём ещё 40: итого 80
        let subject = makeSubject(works: [makeWork(50, earned: 40), makeWork(50)])
        XCTAssertEqual(try XCTUnwrap(subject.forecastPoints), 80, accuracy: 0.0001)
    }

    func testForecastForHalfPace() throws {
        let subject = makeSubject(works: [makeWork(10, earned: 5), makeWork(30)])
        XCTAssertEqual(try XCTUnwrap(subject.forecastPoints), 20, accuracy: 0.0001)
    }

    func testForecastWithZeroEarnedIsZero() throws {
        let subject = makeSubject(works: [makeWork(10, earned: 0), makeWork(10)])
        XCTAssertEqual(try XCTUnwrap(subject.forecastPoints), 0, accuracy: 0.0001)
    }

    func testForecastIsNilWhenThereIsNothingToExtrapolate() {
        XCTAssertNil(makeSubject(works: []).forecastPoints)
        XCTAssertNil(makeSubject(works: [makeWork(10)]).forecastPoints)              // ничего не оценено
        XCTAssertNil(makeSubject(works: [makeWork(10, earned: 7)]).forecastPoints)   // всё уже оценено
    }
}

/// Цели: автомат и оценки
final class GoalsTests: XCTestCase {

    private func goal(_ id: String, in subject: Subject,
                      file: StaticString = #filePath, line: UInt = #line) throws -> Goal {
        return try XCTUnwrap(subject.goals.first { $0.id == id }, "нет цели \(id)", file: file, line: line)
    }

    func testGoalsAreSortedByThreshold() {
        let subject = makeSubject(works: [makeWork(100)])
        XCTAssertEqual(subject.goals.map { $0.id }, ["sat", "auto", "good", "exc"])
        XCTAssertEqual(subject.goals.map { $0.points }, [50, 60, 65, 85])
    }

    func testGoalsFollowCustomThresholds() {
        let scale = GradeScale(satisfactory: 50, good: 65, excellent: 85, automatic: 40)
        let subject = makeSubject(scale: scale, works: [makeWork(100)])
        XCTAssertEqual(subject.goals.map { $0.id }, ["auto", "sat", "good", "exc"])
    }

    func testGoalTitles() throws {
        let subject = makeSubject(works: [makeWork(100)])
        XCTAssertEqual(try goal("auto", in: subject).title, "Автомат")
        XCTAssertEqual(try goal("sat", in: subject).title, "Оценка 3")
        XCTAssertEqual(try goal("good", in: subject).title, "Оценка 4")
        XCTAssertEqual(try goal("exc", in: subject).title, "Оценка 5")
    }

    func testReachedAndPossibleGoals() throws {
        // набрано 55, ещё можно получить 45
        let subject = makeSubject(works: [makeWork(55, earned: 55), makeWork(45)])

        let sat = try goal("sat", in: subject)
        XCTAssertEqual(sat.status, .reached)
        XCTAssertEqual(sat.need, 0)
        XCTAssertNil(sat.share)

        let auto = try goal("auto", in: subject)
        XCTAssertEqual(auto.status, .possible)
        XCTAssertEqual(auto.need, 5)
        XCTAssertEqual(try XCTUnwrap(auto.share), 5.0 / 45.0, accuracy: 0.0001)

        let good = try goal("good", in: subject)
        XCTAssertEqual(good.status, .possible)
        XCTAssertEqual(good.need, 10)

        let exc = try goal("exc", in: subject)
        XCTAssertEqual(exc.status, .possible)
        XCTAssertEqual(exc.need, 30)
        XCTAssertEqual(try XCTUnwrap(exc.share), 30.0 / 45.0, accuracy: 0.0001)
    }

    func testGoalBeyondReachIsImpossible() throws {
        // набрано 20, осталось 50: до пятёрки (85) нужно 65, а можно только 50
        let subject = makeSubject(works: [makeWork(20, earned: 20), makeWork(50)])

        XCTAssertEqual(try goal("sat", in: subject).status, .possible)
        XCTAssertEqual(try goal("auto", in: subject).status, .possible)
        XCTAssertEqual(try goal("good", in: subject).status, .possible)

        let exc = try goal("exc", in: subject)
        XCTAssertEqual(exc.status, .impossible)
        XCTAssertEqual(exc.need, 65)
        XCTAssertNil(exc.share)
    }

    func testGoalExactlyAtMaximumIsStillPossible() throws {
        // нужно ровно столько, сколько осталось: надо взять 100% оставшегося
        let subject = makeSubject(works: [makeWork(20, earned: 20), makeWork(45)])
        let good = try goal("good", in: subject)
        XCTAssertEqual(good.need, 45)
        XCTAssertEqual(good.status, .possible)
        XCTAssertEqual(try XCTUnwrap(good.share), 1, accuracy: 0.0001)
    }

    func testGoalExactlyAtThresholdIsReached() throws {
        let subject = makeSubject(works: [makeWork(60, earned: 60)])
        XCTAssertEqual(try goal("auto", in: subject).status, .reached)
        XCTAssertEqual(try goal("sat", in: subject).status, .reached)
        XCTAssertEqual(try goal("good", in: subject).status, .impossible)   // не хватает 5, а осталось 0
    }

    func testTinyShortfallIsTreatedAsReached() throws {
        let subject = makeSubject(works: [makeWork(60, earned: 59.99995)])
        XCTAssertEqual(try goal("auto", in: subject).status, .reached)
    }

    func testEmptySubjectHasNoReachableGoals() {
        let subject = makeSubject(works: [])
        XCTAssertEqual(subject.goals.count, 4)
        for goal in subject.goals {
            XCTAssertEqual(goal.status, .impossible)
            XCTAssertNil(goal.share)
        }
    }

    func testAutomaticGoal() throws {
        let scale = GradeScale(satisfactory: 50, good: 65, excellent: 85, automatic: 72)
        let subject = makeSubject(scale: scale, works: [makeWork(100, earned: 30)])
        let auto = try XCTUnwrap(subject.automaticGoal)
        XCTAssertEqual(auto.id, "auto")
        XCTAssertEqual(auto.points, 72)
        XCTAssertEqual(auto.need, 42)
    }

    func testStatusText() {
        func goal(_ status: GoalStatus, need: Double) -> Goal {
            return Goal(id: "x", title: "X", points: 60, need: need, status: status, share: nil)
        }
        XCTAssertEqual(goal(.reached, need: 0).statusText, "Достигнуто")
        XCTAssertEqual(goal(.possible, need: 5).statusText, "Ещё 5 баллов")
        XCTAssertEqual(goal(.possible, need: 1).statusText, "Ещё 1 балл")
        XCTAssertEqual(goal(.possible, need: 1.5).statusText, "Ещё 1,5 балла")
        XCTAssertEqual(goal(.impossible, need: 30).statusText, "Недостижимо")
    }
}
