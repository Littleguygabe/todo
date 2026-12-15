// Board as a Mac app: runs this repo's server.py on a free localhost port and shows the page in a native window.
// Built by mac/build.sh, which bakes in the repo and python3 paths.
import Cocoa
import WebKit

let info = Bundle.main.infoDictionary ?? [:]
let repo = info["BoardRepo"] as? String ?? ""
let python = info["BoardPython"] as? String ?? "/usr/bin/python3"
let dataFile = ProcessInfo.processInfo.environment["BOARD_DATA"] ?? repo + "/data/board.json"  // BOARD_DATA: test on a copy

// The board fills the window, title bar strip included, so that strip moves the window like a title bar would
final class BoardView: WKWebView {
    static let strip: CGFloat = 28
    override func mouseDown(with e: NSEvent) {
        guard let window, e.locationInWindow.y > window.frame.height - BoardView.strip else { return super.mouseDown(with: e) }
        if e.clickCount == 2 {
            // double-click does what the user chose in System Settings → Desktop & Dock (zoom by default)
            UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") == "Minimize" ? window.performMiniaturize(nil) : window.performZoom(nil)
        } else {
            window.performDrag(with: e)
        }
    }
}

final class App: NSObject, NSApplicationDelegate, WKUIDelegate {
    var window: NSWindow!
    var web: WKWebView!
    let server = Process()
    var quitting = false

    func applicationDidFinishLaunching(_: Notification) {
        buildMenu()
        server.executableURL = URL(fileURLWithPath: python)
        server.arguments = [repo + "/server.py"]
        server.environment = ["DATA_FILE": dataFile, "HOST": "127.0.0.1", "PORT": "0", "PYTHONUNBUFFERED": "1"]
        let out = Pipe()
        server.standardOutput = out
        server.terminationHandler = { _ in
            DispatchQueue.main.async { if !self.quitting { self.fail("The board's server stopped.") } }
        }
        do { try server.run() } catch { return fail("Couldn't start \(python): \(error.localizedDescription)") }
        // shortcut: the server outlives the app if the app is force-killed; it only holds a random localhost port
        DispatchQueue.global().async {
            var line = Data()
            while !line.contains(10) {  // read up to the first newline: "Board on http://localhost:PORT"
                let chunk = out.fileHandleForReading.availableData
                if chunk.isEmpty { return }  // the server exited; terminationHandler reports it
                line.append(chunk)
            }
            let port = String(decoding: line, as: UTF8.self).split(separator: "\n")[0].split(separator: ":").last.map(String.init) ?? ""
            DispatchQueue.main.async { self.show(port: port.trimmingCharacters(in: .whitespaces)) }
        }
    }

    func show(port: String) {
        let config = WKWebViewConfiguration()
        config.preferences.isElementFullscreenEnabled = true
        config.applicationNameForUserAgent = "BoardApp"  // lets the page say "in use in the Mac app"
        web = BoardView(frame: .zero, configuration: config)
        web.uiDelegate = self
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 820),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.title = "Board"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentView = web
        window.center()
        window.setFrameAutosaveName("Board")
        window.makeKeyAndOrderFront(nil)
        web.load(URLRequest(url: URL(string: "http://127.0.0.1:\(port)/")!))
    }

    // links in notes (the page sets <base target="_blank">) open in the default browser
    func webView(_: WKWebView, createWebViewWith _: WKWebViewConfiguration, for action: WKNavigationAction,
                 windowFeatures _: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { NSWorkspace.shared.open(url) }
        return nil
    }

    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool { true }

    // the page saves 300ms after a change: send any save still waiting before the server goes
    func applicationShouldTerminate(_: NSApplication) -> NSApplication.TerminateReply {
        guard let web, !quitting else { return .terminateNow }
        quitting = true
        let flush = "if (saveTimer) { clearTimeout(saveTimer); saveTimer = null; await fetch('/api/board', { method: 'PUT', body: JSON.stringify(board), headers: { 'X-Window': me } }); }"
        web.callAsyncJavaScript(flush, in: nil, in: .page) { _ in NSApp.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }

    func applicationWillTerminate(_: Notification) { quitting = true; if server.isRunning { server.terminate() } }

    func fail(_ message: String) {
        quitting = true
        let alert = NSAlert()
        alert.messageText = "Board can't run"
        alert.informativeText = message + "\n\nRebuild it with mac/build.sh if the repo or python3 moved."
        alert.runModal()
        NSApp.terminate(nil)
    }

    func buildMenu() {
        let bar = NSMenu()
        func add(_ title: String, _ items: [(String, Selector?, String)]) {
            let menu = NSMenu(title: title)
            for (name, action, key) in items {
                if name == "-" { menu.addItem(.separator()); continue }
                let item = menu.addItem(withTitle: name, action: action, keyEquivalent: key)
                if key == "f" { item.keyEquivalentModifierMask = [.command, .control] }
                if key == "Z" { item.keyEquivalentModifierMask = [.command, .shift]; item.keyEquivalent = "z" }
            }
            bar.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = menu
        }
        add("Board", [("About Board", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""), ("-", nil, ""),
                      ("Hide Board", #selector(NSApplication.hide(_:)), "h"), ("-", nil, ""),
                      ("Quit Board", #selector(NSApplication.terminate(_:)), "q")])
        // the page gets each key first, so its own ⌘Z, ⌘A and ⌘E still win; these cover text being edited
        add("Edit", [("Undo", Selector(("undo:")), "z"), ("Redo", Selector(("redo:")), "Z"), ("-", nil, ""),
                     ("Cut", #selector(NSText.cut(_:)), "x"), ("Copy", #selector(NSText.copy(_:)), "c"),
                     ("Paste", #selector(NSText.paste(_:)), "v"), ("Select All", #selector(NSText.selectAll(_:)), "a")])
        add("View", [("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f")])
        add("Window", [("Minimise", #selector(NSWindow.performMiniaturize(_:)), "m"), ("Close", #selector(NSWindow.performClose(_:)), "w")])
        NSApp.mainMenu = bar
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
