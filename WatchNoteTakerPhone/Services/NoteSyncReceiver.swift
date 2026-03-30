import Foundation

/// Receives pending notes from the watch, saves them to the vault, and sends confirmations.
/// Idempotent: duplicate UUIDs are skipped but still confirmed.
@MainActor
final class NoteSyncReceiver: ObservableObject {

    @Published var syncedCount: Int = 0

    private let vaultWriter: VaultWriter
    private let noteStore: any NoteStoring
    private let connector: WatchPhoneConnector
    private let processedKey = "processedNoteUUIDs"

    init(vaultWriter: VaultWriter, noteStore: any NoteStoring, connector: WatchPhoneConnector = .shared) {
        self.vaultWriter = vaultWriter
        self.noteStore = noteStore
        self.connector = connector

        // Wire callback
        connector.onPendingNoteReceived = { [weak self] noteId, text, date in
            Task { @MainActor in
                self?.handlePendingNote(noteId: noteId, text: text, date: date)
            }
        }
    }

    func handlePendingNote(noteId: String, text: String, date: Date) {
        // Always send confirmation (even for duplicates — the watch may not have received it)
        defer { sendConfirmation(noteId: noteId) }

        // Deduplicate
        if isAlreadyProcessed(noteId) { return }

        // Format and save
        let entry = MarkdownFormatter.formatEntry(text: text, at: date)
        do {
            if vaultWriter.hasVaultAccess {
                try vaultWriter.saveToVault(entry: entry, for: date)
            } else {
                try noteStore.save(entry: entry, for: date)
            }
            markProcessed(noteId)
            syncedCount += 1
        } catch {
            print("[NoteSyncReceiver] Failed to save note \(noteId): \(error)")
            // Don't mark as processed — will retry on next delivery
        }
    }

    // MARK: - Deduplication

    private func isAlreadyProcessed(_ noteId: String) -> Bool {
        let processed = UserDefaults.standard.stringArray(forKey: processedKey) ?? []
        return processed.contains(noteId)
    }

    private func markProcessed(_ noteId: String) {
        var processed = UserDefaults.standard.stringArray(forKey: processedKey) ?? []
        processed.append(noteId)
        // Keep only last 500 to prevent unbounded growth
        if processed.count > 500 {
            processed = Array(processed.suffix(500))
        }
        UserDefaults.standard.set(processed, forKey: processedKey)
    }

    private func sendConfirmation(noteId: String) {
        connector.sendNoteConfirmation(id: noteId)
    }
}
