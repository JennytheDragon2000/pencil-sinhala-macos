import Cocoa
import InputMethodKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var server: IMKServer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let info = Bundle.main.infoDictionary
        let connectionName = info?["InputMethodConnectionName"] as? String
            ?? "com.srinath.inputmethod.PencilSinhala_Connection"
        let bundleID = Bundle.main.bundleIdentifier
            ?? "com.srinath.inputmethod.PencilSinhala"

        server = IMKServer(name: connectionName, bundleIdentifier: bundleID)
        if server == nil {
            NSLog("PencilSinhala: Failed to start IMKServer (\(connectionName), \(bundleID))")
        } else {
            NSLog("PencilSinhala: IMKServer started successfully (\(connectionName))")
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
