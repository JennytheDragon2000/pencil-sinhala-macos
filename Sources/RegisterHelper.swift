import Foundation
import Carbon

let args = CommandLine.arguments
let appPath = args.count > 1
    ? args[1]
    : (NSHomeDirectory() as NSString).appendingPathComponent("Library/Input Methods/PencilSinhala.app")

let url = URL(fileURLWithPath: appPath) as CFURL
let regStatus = TISRegisterInputSource(url)
print("TISRegisterInputSource: \(regStatus == noErr ? "OK" : "status \(regStatus)")")

let filter = [kTISPropertyInputSourceID as String: "com.srinath.inputmethod.PencilSinhala"] as CFDictionary
if let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource],
   let source = list.first {
    let enableStatus = TISEnableInputSource(source)
    print("TISEnableInputSource: \(enableStatus == noErr ? "OK" : "status \(enableStatus)")")
} else {
    print("Registered! Enable it in System Settings > Keyboard > Text Input > Input Sources > Edit > + > Sinhala > Pencil Sinhala.")
}
