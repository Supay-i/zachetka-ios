import XCTest
@testable import Zachetka

/// Формат файла с данными. Если он изменится, у пользователей пропадут сохранённые баллы,
/// поэтому его стоит охранять тестами.
final class ModelCodingTests: XCTestCase {

    private func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    func testSnapshotRoundTrip() throws {
        var settings = AppSettings()
        settings.stipendTarget = .excellent
        settings.notificationsEnabled = false
        settings.reminderHour = 18
        settings.defaultScale = GradeScale(satisfactory: 30, good: 45, excellent: 60, automatic: 40)
        let snapshot = Snapshot(subjects: DemoData.subjects(today: makeDate(2026, 11, 12)), settings: settings)

        let data = try makeEncoder().encode(snapshot)
        let decoded = try makeDecoder().decode(Snapshot.self, from: data)

        XCTAssertEqual(decoded.subjects, snapshot.subjects)
        XCTAssertEqual(decoded.settings, snapshot.settings)
    }

    func testRawValuesStayStable() {
        // эти строки записаны в файлы пользователей, менять их нельзя
        XCTAssertEqual(WorkKind.allCases.map { $0.rawValue },
                       ["lab", "test", "homework", "attendance", "exam", "other"])
        XCTAssertEqual(StipendTarget.good.rawValue, "good")
        XCTAssertEqual(StipendTarget.excellent.rawValue, "excellent")
    }

    func testReadsFileWrittenByFirstVersion() throws {
        let json = """
        {
          "subjects": [
            {
              "id": "11111111-1111-1111-1111-111111111111",
              "name": "Физика",
              "colorIndex": 2,
              "scale": { "satisfactory": 50, "good": 65, "excellent": 85, "automatic": 60 },
              "works": [
                {
                  "id": "22222222-2222-2222-2222-222222222222",
                  "title": "Лабораторная 1",
                  "kind": "lab",
                  "maxPoints": 10,
                  "earnedPoints": 8,
                  "earnedDate": "2026-11-01T09:00:00Z"
                },
                {
                  "id": "33333333-3333-3333-3333-333333333333",
                  "title": "Экзамен",
                  "kind": "exam",
                  "maxPoints": 20,
                  "deadline": "2026-12-20T00:00:00Z",
                  "reminderDaysBefore": 3
                }
              ]
            }
          ],
          "settings": {
            "stipendTarget": "excellent",
            "notificationsEnabled": false,
            "reminderHour": 18,
            "defaultScale": { "satisfactory": 50, "good": 65, "excellent": 85, "automatic": 60 }
          }
        }
        """
        let snapshot = try makeDecoder().decode(Snapshot.self, from: Data(json.utf8))

        XCTAssertEqual(snapshot.settings.stipendTarget, .excellent)
        XCTAssertFalse(snapshot.settings.notificationsEnabled)
        XCTAssertEqual(snapshot.settings.reminderHour, 18)

        let subject = try XCTUnwrap(snapshot.subjects.first)
        XCTAssertEqual(subject.name, "Физика")
        XCTAssertEqual(subject.colorIndex, 2)
        XCTAssertEqual(subject.id, UUID(uuidString: "11111111-1111-1111-1111-111111111111"))
        XCTAssertEqual(subject.works.count, 2)

        let graded = subject.works[0]
        XCTAssertEqual(graded.kind, .lab)
        XCTAssertEqual(graded.earnedPoints, 8)
        XCTAssertEqual(graded.earnedDate, ISO8601DateFormatter().date(from: "2026-11-01T09:00:00Z"))
        XCTAssertNil(graded.deadline)
        XCTAssertNil(graded.reminderDaysBefore)

        let upcoming = subject.works[1]
        XCTAssertEqual(upcoming.kind, .exam)
        XCTAssertNil(upcoming.earnedPoints)
        XCTAssertEqual(upcoming.deadline, ISO8601DateFormatter().date(from: "2026-12-20T00:00:00Z"))
        XCTAssertEqual(upcoming.reminderDaysBefore, 3)
    }

    func testUnknownWorkKindFailsToDecode() {
        let json = """
        {"id":"22222222-2222-2222-2222-222222222222","title":"Х","kind":"unknown","maxPoints":10}
        """
        XCTAssertThrowsError(try makeDecoder().decode(Work.self, from: Data(json.utf8)))
    }
}
