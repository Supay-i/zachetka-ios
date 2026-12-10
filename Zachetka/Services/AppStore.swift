import Foundation
import SwiftUI

/// Хранилище данных. Всё сохраняется в файл на самом iPhone, регистрация и интернет не нужны.
final class AppStore: ObservableObject {
    @Published var subjects: [Subject] = [] {
        didSet { changed() }
    }
    @Published var settings = AppSettings() {
        didSet { changed() }
    }

    private let fileURL: URL
    private let scheduler: NotificationScheduling
    private var suppressSave = true

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted]
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    /// Обычно параметры не нужны. В тестах сюда передают временный файл и заглушку уведомлений.
    init(fileURL: URL? = nil, scheduler: NotificationScheduling = NotificationManager.shared) {
        self.scheduler = scheduler
        if let fileURL = fileURL {
            self.fileURL = fileURL
        } else {
            let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.fileURL = dir.appendingPathComponent("zachetka-data.json")
        }

        if let data = try? Data(contentsOf: self.fileURL),
           let snapshot = try? AppStore.decoder.decode(Snapshot.self, from: data) {
            subjects = snapshot.subjects
            settings = snapshot.settings
        }
        suppressSave = false
    }

    // MARK: Сохранение

    private func changed() {
        guard !suppressSave else { return }
        save()
        scheduler.reschedule(subjects: subjects, settings: settings)
    }

    private func save() {
        let snapshot = Snapshot(subjects: subjects, settings: settings)
        if let data = try? AppStore.encoder.encode(snapshot) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    /// Пересоздать уведомления (например, при запуске приложения)
    func rescheduleNotifications() {
        scheduler.reschedule(subjects: subjects, settings: settings)
    }

    // MARK: Предметы

    func subject(_ id: UUID) -> Subject? {
        return subjects.first { $0.id == id }
    }

    func addSubject(_ subject: Subject) {
        subjects.append(subject)
    }

    func updateSubject(_ subject: Subject) {
        guard let index = subjects.firstIndex(where: { $0.id == subject.id }) else { return }
        subjects[index] = subject
    }

    func deleteSubjects(at offsets: IndexSet) {
        subjects.remove(atOffsets: offsets)
    }

    func deleteSubject(id: UUID) {
        subjects.removeAll { $0.id == id }
    }

    // MARK: Работы

    func upsertWork(subjectID: UUID, work: Work) {
        guard let si = subjects.firstIndex(where: { $0.id == subjectID }) else { return }
        if let wi = subjects[si].works.firstIndex(where: { $0.id == work.id }) {
            subjects[si].works[wi] = work
        } else {
            subjects[si].works.append(work)
        }
    }

    func deleteWork(subjectID: UUID, workID: UUID) {
        guard let si = subjects.firstIndex(where: { $0.id == subjectID }) else { return }
        subjects[si].works.removeAll { $0.id == workID }
    }

    /// Вносит (или убирает, если points == nil) баллы за работу
    func setPoints(subjectID: UUID, workID: UUID, points: Double?, now: Date = Date()) {
        guard let si = subjects.firstIndex(where: { $0.id == subjectID }),
              let wi = subjects[si].works.firstIndex(where: { $0.id == workID }) else { return }
        var work = subjects[si].works[wi]
        work.earnedPoints = points
        work.earnedDate = (points == nil) ? nil : now
        subjects[si].works[wi] = work
    }

    // MARK: Данные

    func addDemoData() {
        subjects.append(contentsOf: DemoData.subjects())
        scheduler.requestAuthorization(completion: nil)
    }

    func eraseAll() {
        subjects = []
    }
}
