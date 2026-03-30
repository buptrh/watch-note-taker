import SwiftUI
import AppIntents

@main
struct WatchNoteTakerApp: App {
    @State private var viewModel: RecordingViewModel
    @State private var pendingStore = PendingNoteStore()
    @State private var syncManager: NoteSyncManager?

    init() {
        let recorder = AudioRecorder()
        let engine: any Transcribing
        #if targetEnvironment(simulator)
        engine = SimulatorTranscriptionEngine()
        #else
        engine = TranscriptionEngine()
        #endif
        let store = NoteStore()
        let vm = RecordingViewModel(
            audioRecorder: recorder,
            transcriptionEngine: engine,
            noteStore: store
        )
        vm.preferPhoneRelay = true
        _viewModel = State(initialValue: vm)
    }

    var body: some Scene {
        WindowGroup {
            RecordingView(viewModel: viewModel)
                .onAppear {
                    ActionButtonIntent.viewModel = viewModel

                    // Wire pending note queue (Mode 3: watch-only offline recording)
                    let store = pendingStore
                    let sm = NoteSyncManager(pendingStore: store)
                    syncManager = sm

                    viewModel.onPendingNoteQueue = { text, date in
                        Task { @MainActor in
                            sm.queueNote(text: text, date: date)
                        }
                    }

                    // Update pending count on the view model
                    viewModel.pendingNoteCount = store.count

                    // Activate AFTER all callbacks are registered
                    WatchPhoneConnector.shared.activate()

                    // Resend any pending notes from previous sessions
                    sm.resendPending()
                }
                .task {
                    ActionButtonShortcutsProvider.updateAppShortcutParameters()
                    if !WatchPhoneConnector.shared.isConnected {
                        await viewModel.prewarmModel()
                    }
                }
                .onChange(of: pendingStore.count) { _, newCount in
                    viewModel.pendingNoteCount = newCount
                }
        }
    }
}
