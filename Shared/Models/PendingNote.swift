import Foundation

struct PendingNote: Identifiable, Codable, Equatable {
    let id: UUID
    let text: String
    let date: Date

    init(text: String, date: Date) {
        self.id = UUID()
        self.text = text
        self.date = date
    }
}
