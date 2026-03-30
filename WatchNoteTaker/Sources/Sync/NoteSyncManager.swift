import Foundation

/// Sends pending notes to the phone via transferUserInfo and handles confirmations.
/// transferUserInfo is FIFO queued and background-deliverable — no connection check needed.
@MainActor
final class NoteSyncManager {

    private let pendingStore: PendingNoteStore
    private let connector: WatchPhoneConnector

    init(pendingStore: PendingNoteStore, connector: WatchPhoneConnector = .shared) {
        self.pendingStore = pendingStore
        self.connector = connector

        // Wire confirmation callback
        connector.onNoteConfirmationReceived = { [weak self] uuid in
            Task { @MainActor in
                self?.handleConfirmation(noteId: uuid)
            }
        }
    }

    /// Queue a new note for sync. Saves locally and sends immediately via transferUserInfo.
    func queueNote(text: String, date: Date) {
        let note = PendingNote(text: text, date: date)
        pendingStore.add(note)
        sendNote(note)
    }

    /// Resend all pending notes (called on app launch for retry).
    func resendPending() {
        for note in pendingStore.getAll() {
            sendNote(note)
        }
    }

    /// Handle confirmation from phone — remove the note from pending.
    func handleConfirmation(noteId: UUID) {
        pendingStore.remove(id: noteId)
    }

    private func sendNote(_ note: PendingNote) {
        connector.sendPendingNote(id: note.id, text: note.text, date: note.date)
    }
}
