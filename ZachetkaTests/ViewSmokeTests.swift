import XCTest
import SwiftUI
import UIKit
@testable import Zachetka

/// Дымовые тесты экранов: каждый экран выводится в окно с пустыми и с заполненными данными.
/// Проверяется, что при отрисовке ничего не падает (графики, пустые списки, удалённые записи).
@MainActor
final class ViewSmokeTests: XCTestCase {

    // MARK: Помощники

    /// Хранилище на временном файле. Файл удаляется после теста.
    private func makeStore(withDemoData: Bool) -> AppStore {
        let url = makeTempFileURL()
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        let store = AppStore(fileURL: url, scheduler: MockScheduler())
        if withDemoData {
            store.addDemoData()
        }
        return store
    }

    private func render<V: View>(_ view: V, store: AppStore,
                                 file: StaticString = #filePath, line: UInt = #line) {
        let host = UIHostingController(rootView: view.environmentObject(store))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        XCTAssertGreaterThan(host.view.bounds.width, 0, "экран не отрисовался", file: file, line: line)
        XCTAssertGreaterThan(host.view.bounds.height, 0, "экран не отрисовался", file: file, line: line)
        window.isHidden = true
    }

    // MARK: Вкладки

    func testRootViewWithDemoData() {
        render(RootView(), store: makeStore(withDemoData: true))
    }

    func testRootViewWithoutData() {
        render(RootView(), store: makeStore(withDemoData: false))
    }

    func testSubjectsViewWithDemoData() {
        render(SubjectsView(), store: makeStore(withDemoData: true))
    }

    func testSubjectsViewEmptyState() {
        render(SubjectsView(), store: makeStore(withDemoData: false))
    }

    func testDeadlinesViewWithDemoData() {
        render(DeadlinesView(), store: makeStore(withDemoData: true))
    }

    func testDeadlinesViewEmptyState() {
        render(DeadlinesView(), store: makeStore(withDemoData: false))
    }

    func testStatsViewWithDemoData() {
        render(StatsView(), store: makeStore(withDemoData: true))
    }

    func testStatsViewEmptyState() {
        render(StatsView(), store: makeStore(withDemoData: false))
    }

    func testStatsViewWithSubjectsButNoGrades() {
        let store = makeStore(withDemoData: false)
        var subject = Subject(name: "Новый")
        subject.works = Subject.templateWorks()
        store.addSubject(subject)
        render(StatsView(), store: store)
    }

    func testSettingsView() {
        render(SettingsView(), store: makeStore(withDemoData: true))
    }

    func testStipendViewWithDemoData() {
        render(NavigationStack { StipendView() }, store: makeStore(withDemoData: true))
    }

    func testStipendViewWithoutData() {
        render(NavigationStack { StipendView() }, store: makeStore(withDemoData: false))
    }

    // MARK: Экран предмета и формы

    func testSubjectDetailViewForEveryDemoSubject() {
        let store = makeStore(withDemoData: true)
        for subject in store.subjects {
            render(NavigationStack { SubjectDetailView(subjectID: subject.id) }, store: store)
        }
    }

    func testSubjectDetailViewForDeletedSubject() {
        let store = makeStore(withDemoData: false)
        render(NavigationStack { SubjectDetailView(subjectID: UUID()) }, store: store)
    }

    func testSubjectDetailViewForSubjectWithoutWorks() {
        let store = makeStore(withDemoData: false)
        let subject = Subject(name: "Пустой")
        store.addSubject(subject)
        render(NavigationStack { SubjectDetailView(subjectID: subject.id) }, store: store)
    }

    func testPointsEntryViewForGradedAndUngradedWork() throws {
        let store = makeStore(withDemoData: true)
        let subject = try XCTUnwrap(store.subjects.first)
        let graded = try XCTUnwrap(subject.works.first { $0.earnedPoints != nil })
        let ungraded = try XCTUnwrap(subject.works.first { $0.earnedPoints == nil })

        render(PointsEntryView(subjectID: subject.id, workID: graded.id), store: store)
        render(PointsEntryView(subjectID: subject.id, workID: ungraded.id), store: store)
    }

    func testPointsEntryViewForUnknownWork() throws {
        let store = makeStore(withDemoData: true)
        let subject = try XCTUnwrap(store.subjects.first)
        render(PointsEntryView(subjectID: subject.id, workID: UUID()), store: store)
    }

    func testWorkEditViewForNewAndExistingWork() throws {
        let store = makeStore(withDemoData: true)
        let subject = try XCTUnwrap(store.subjects.first)
        let withDeadline = try XCTUnwrap(subject.works.first { $0.deadline != nil })

        render(WorkEditView(initial: nil) { _ in }, store: store)
        render(WorkEditView(initial: withDeadline) { _ in }, store: store)
    }

    func testSubjectFormViewForNewAndExistingSubject() throws {
        let store = makeStore(withDemoData: true)
        let subject = try XCTUnwrap(store.subjects.first)

        render(SubjectFormView(initial: nil, defaultScale: GradeScale()) { _, _ in }, store: store)
        render(SubjectFormView(initial: subject, defaultScale: subject.scale) { _, _ in }, store: store)
    }

    // MARK: Мелкие компоненты

    func testComponentsRender() {
        let store = makeStore(withDemoData: false)
        render(ProgressRing(progress: 0.4, color: .blue), store: store)
        render(ProgressRing(progress: 3, color: .green), store: store)    // больше единицы не ломает кольцо
        render(ProgressRing(progress: -1, color: .red), store: store)
        render(GradeBadge(grade: nil), store: store)
        render(GradeBadge(grade: 5), store: store)
        render(StatTile(title: "Предметов", value: "4"), store: store)
        render(EmptyStateView(systemImage: "books.vertical", title: "Пусто", message: "Добавьте что-нибудь",
                              primaryTitle: "Добавить", primaryAction: {},
                              secondaryTitle: "Пример", secondaryAction: {}), store: store)
    }
}

/// Мелкие функции оформления
final class ThemeTests: XCTestCase {

    func testPaletteWrapsAroundAndHandlesNegativeIndex() {
        XCTAssertEqual(Palette.color(0), Palette.colors[0])
        XCTAssertEqual(Palette.color(Palette.colors.count), Palette.colors[0])
        XCTAssertEqual(Palette.color(Palette.colors.count + 2), Palette.colors[2])
        XCTAssertEqual(Palette.color(-1), Palette.colors[Palette.colors.count - 1])
    }

    func testGradeColors() {
        XCTAssertEqual(gradeColor(5), Color.green)
        XCTAssertEqual(gradeColor(4), Color.blue)
        XCTAssertEqual(gradeColor(3), Color.orange)
        XCTAssertEqual(gradeColor(2), Color.red)
        XCTAssertEqual(gradeColor(1), Color.red)
    }

    func testEveryStatusHasIconAndColor() {
        for status in [GoalStatus.reached, .possible, .impossible] {
            XCTAssertFalse(status.icon.isEmpty)
            _ = status.color
        }
        for overall in [StipendOverall.noData, .achieved, .possible, .lost] {
            XCTAssertFalse(overall.icon.isEmpty)
            _ = overall.color
        }
    }
}
