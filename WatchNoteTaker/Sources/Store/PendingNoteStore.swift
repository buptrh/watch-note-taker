import Foundation
import Observation

/// Persists pending notes as a JSON file in the watch's local documents directory.
/// Notes are queued here until the phone confirms they've been written to the vault.
@Observable
@MainActor
final class PendingNoteStore {

    private(set) var notes: [PendingNote] = []
    var count: Int { notes.count }

    init() {
        load()
    }

    func add(_ note: PendingNote) {
        // Avoid duplicates by ID
        guard !notes.contains(where: { $0.id == note.id }) else { return }
        notes.append(note)
        persist()
    }

    func remove(id: UUID) {
        notes.removeAll { $0.id == id }
        persist()
    }

    func getAll() -> [PendingNote] {
        notes
    }

    // MARK: - Persistence

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            .appendingPathComponent("pending_notes.json")
    }

    private func persist() {
        do {
            let data = try JSONEncoder().encode(notes)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("[PendingNoteStore] Failed to persist: \(error)")
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            notes = try JSONDecoder().decode([PendingNote].self, from: data)
        } catch {
            print("[PendingNoteStore] Failed to load: \(error)")
            notes = []
        }
    }
}
