import AppKit
import SwiftUI

/// A single-window utility: closing the last window quits the app. Without this the process stayed
/// alive with no window (the "New Window" command is removed), and could not be reopened.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Where photos opened from outside go (tests give their own).
    var incoming: IncomingPhotos = .shared

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    /// The photos received in an earlier session are no longer in any list.
    func applicationWillFinishLaunching(_ notification: Notification) {
        incoming.clearFolder()
    }

    /// Photos opened with the app from the Finder (Open With, the Dock icon, the files AirDrop
    /// received) or sent from another app's Share menu through the Share extension: they join the
    /// list of the main window. Implemented here, so that SwiftUI does not open a window per file.
    func application(_ application: NSApplication, open urls: [URL]) {
        incoming.receive(urls)
        application.activate()
    }
}

@main
struct SELPHYCP1500PrintApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings: AppSettings
    @State private var selection = PhotoSelection()
    @State private var validation: ValidationModel
    @State private var updates: UpdateChecker

    init() {
        let settings = AppSettings()
        _settings = State(initialValue: settings)
        _validation = State(initialValue: ValidationModel(settings: settings))
        _updates = State(initialValue: UpdateChecker(settings: settings))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(settings)
                .environment(selection)
                .onAppear { AppTheme.apply(settings.theme) }
                .onChange(of: settings.theme) { AppTheme.apply(settings.theme) }
                .modifier(AutomaticUpdateCheck(updates: updates))
        }
        .defaultSize(width: 1240, height: 780)
        .commands {
            UpdateCommands(updates: updates)
            FileCommands()
            HelpCommands()
            CommandGroup(after: .toolbar) {
                Button(tr("Full-screen view")) {
                    FullScreenController.shared.toggle(settings: settings, selection: selection)
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])
                .disabled(selection.photos.isEmpty || !settings.hasProfile)
            }
        }
        // A window of its own (not a sheet), so that it can stay open next to the preview.
        Window(tr("Colour deviation statistics"), id: StatisticsView.windowID) {
            StatisticsView()
                .environment(settings)
                .environment(selection)
        }
        .defaultSize(width: 920, height: 760)
        .windowResizability(.contentMinSize)
        // Advanced > Print validation assistant: the physical test, step by step (M3.3).
        Window(tr("Print validation assistant"), id: ValidationAssistantView.windowID) {
            // A saved session reopens where it was left, whatever the order of the steps.
            ValidationAssistantView(model: validation, initialStep: validation.resumeStep(profileChosen: settings.hasProfile))
                .environment(settings)
        }
        .defaultSize(width: 1040, height: 760)
        .windowResizability(.contentMinSize)
        .commands { AdvancedCommands() }
        // Software update: a newer release on GitHub, its notes and the download of its zip.
        Window(tr("Software Update"), id: UpdateView.windowID) {
            UpdateView()
                .environment(settings)
                .environment(updates)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        Settings {
            SettingsView()
                .environment(settings)
                .environment(updates)
        }
    }
}

/// What the File menu can do in the main window; nil = not available now.
struct MainWindowActions {
    var addPhotos: () -> Void
    var generate: (() -> Void)?
    var save: (() -> Void)?
    var print: (() -> Void)?
}

extension FocusedValues {
    @Entry var mainWindowActions: MainWindowActions?
}

/// The File menu: the four things the main window is for, with the standard shortcuts.
struct FileCommands: Commands {
    @FocusedValue(\.mainWindowActions) private var actions

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(tr("Add Photos…")) { actions?.addPhotos() }
                .keyboardShortcut("o")
                .disabled(actions == nil)
        }
        CommandGroup(replacing: .saveItem) {
            Button(tr("Generate Corrected Copies")) { actions?.generate?() }
                .keyboardShortcut("r")
                .disabled(actions?.generate == nil)
            Button(tr("Save Corrected Copies…")) { actions?.save?() }
                .keyboardShortcut("s")
                .disabled(actions?.save == nil)
        }
        CommandGroup(replacing: .printItem) {
            Button(tr("Print Corrected Copies…")) { actions?.print?() }
                .keyboardShortcut("p")
                .disabled(actions?.print == nil)
        }
    }
}

/// The Help menu: the user guide and the release notes, on the project's site.
struct HelpCommands: Commands {
    static let guide = URL(string: "https://github.com/mik12358/selphyC1500print/blob/main/Documentation/USER_GUIDE.md")!
    static let changes = URL(string: "https://github.com/mik12358/selphyC1500print/blob/main/CHANGELOG.md")!
    static let issues = URL(string: "https://github.com/mik12358/selphyC1500print/issues")!

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button(tr("SELPHY CP1500 Print User Guide")) { NSWorkspace.shared.open(Self.guide) }
                .keyboardShortcut("?")
            Button(tr("Release Notes")) { NSWorkspace.shared.open(Self.changes) }
            Divider()
            Button(tr("Report a Problem…")) { NSWorkspace.shared.open(Self.issues) }
        }
    }
}

/// The Advanced menu.
struct AdvancedCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandMenu(tr("Advanced")) {
            Button(tr("Print validation assistant…")) { openWindow(id: ValidationAssistantView.windowID) }
        }
    }
}
