// Renders pages of the interface in an offscreen WKWebView (the engine Stremio's
// macOS shell uses) and saves PNG snapshots, to check the layout in WebKit
// without screen-recording permission. Each page gets 9 seconds to load, as a
// guest with empty storage. Set DIAG to a JavaScript expression to print its value.
// Usage: swift desktop/webkit-snapshot.swift <outdir> <url> <name> [<url> <name> ...]
import AppKit
import WebKit

let args = CommandLine.arguments
let outDir = URL(fileURLWithPath: args[1])
var jobs: [(String, String)] = []
var i = 2
while i + 1 < args.count { jobs.append((args[i], args[i + 1])); i += 2 }

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

final class Runner: NSObject, WKNavigationDelegate {
    let window: NSWindow
    let web: WKWebView
    var queue: [(String, String)]

    init(jobs: [(String, String)]) {
        queue = jobs
        let frame = NSRect(x: -3000, y: -3000, width: 1440, height: 900)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")
        web = WKWebView(frame: frame, configuration: config)
        window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        super.init()
        window.contentView = web
        window.orderFrontRegardless()
        web.navigationDelegate = self
    }

    func next() {
        guard !queue.isEmpty else { exit(0) }
        let (url, name) = queue.removeFirst()
        web.evaluateJavaScript("location.href = \(String(reflecting: url)); true") { _, _ in }
        if web.url == nil { web.load(URLRequest(url: URL(string: url)!)) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 9) { self.snap(name) }
    }

    func snap(_ name: String) {
        web.evaluateJavaScript((ProcessInfo.processInfo.environment["DIAG"] ?? "JSON.stringify({hash: location.hash})")) { result, error in
            print(name, result ?? error ?? "")
        }
        // The offscreen window counts as hidden, so CSS animations never advance
        web.evaluateJavaScript("document.getAnimations().forEach(a => { try { a.finish() } catch (e) {} }); true") { _, _ in }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.capture(name) }
    }

    func capture(_ name: String) {
        web.takeSnapshot(with: nil) { image, error in
            if let image, let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: self.outDir(name))
            } else {
                print("snapshot failed", name, error ?? "")
            }
            self.next()
        }
    }

    func outDir(_ name: String) -> URL { outDirURL.appendingPathComponent("\(name).png") }
}

let outDirURL = outDir
let runner = Runner(jobs: jobs)
DispatchQueue.main.async { runner.next() }
app.run()
