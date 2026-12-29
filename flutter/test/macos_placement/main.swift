// Places real windows with the plugin's own coordinate code (rect.swift is cut
// from FlutterWindow.swift by run.sh) and checks which screen they land on.
import AppKit

// Handles events like a running app, so that AppKit sees new screens.
func pump(_ seconds: Double) {
  let end = Date(timeIntervalSinceNow: seconds)
  while Date() < end {
    if let event = NSApp.nextEvent(
      matching: .any, until: Date(timeIntervalSinceNow: 0.05), inMode: .default, dequeue: true)
    {
      NSApp.sendEvent(event)
    }
  }
}

func onlineDisplays() -> [CGDirectDisplayID] {
  var ids = [CGDirectDisplayID](repeating: 0, count: 16)
  var count: UInt32 = 0
  CGGetOnlineDisplayList(16, &ids, &count)
  return Array(ids.prefix(Int(count)))
}

func fail(_ message: String) -> Never {
  print("FAIL \(message)")
  exit(1)
}

func displayID(_ screen: NSScreen?) -> CGDirectDisplayID {
  let key = NSDeviceDescriptionKey("NSScreenNumber")
  return (screen?.deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
}

func makeWindow() -> NSWindow {
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 600, height: 400),
    styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
  window.isReleasedWhenClosed = false
  return window
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.finishLaunching()
print("displays before:", onlineDisplays().map { CGDisplayBounds($0) })

let primary = CGMainDisplayID()
let height = CGDisplayBounds(primary).height
let descriptor = CGVirtualDisplayDescriptor()
descriptor.queue = DispatchQueue.main
descriptor.name = "Placement test"
descriptor.maxPixelsWide = 2560
descriptor.maxPixelsHigh = 1440
descriptor.sizeInMillimeters = CGSize(width: 600, height: 340)
descriptor.productID = 0x1234
descriptor.vendorID = 0x3456
descriptor.serialNum = 1
guard let display = CGVirtualDisplay(descriptor: descriptor) else {
  fail("could not create the second screen")
}
let settings = CGVirtualDisplaySettings()
settings.hiDPI = 0
settings.modes = [CGVirtualDisplayMode(width: 2560, height: 1440, refreshRate: 60)!]
guard display.apply(settings) else { fail("could not create the second screen") }
for _ in 0..<20 where NSScreen.screens.count < 2 { pump(1) }
print("virtual display id:", display.displayID)
print("displays after:", onlineDisplays().map { CGDisplayBounds($0) })
guard NSScreen.screens.count >= 2 else { fail("the second screen did not appear") }
if CGDisplayBounds(display.displayID).height == height {
  fail("both screens have the same height, so this test proves nothing")
}

// Give the second screen the keyboard focus. This is what breaks NSScreen.main.
let focus = makeWindow()
let second = NSScreen.screens.first { displayID($0) == display.displayID }!
focus.setFrameOrigin(NSPoint(x: second.frame.midX, y: second.frame.midY))
func focusSecondScreen() {
  focus.makeKeyAndOrderFront(nil)
  app.activate(ignoringOtherApps: true)
  pump(2)
  if displayID(NSScreen.main) != display.displayID {
    fail("could not focus the second screen, so this test proves nothing")
  }
}
focusSecondScreen()
print("screens:", NSScreen.screens.map { $0.frame })

func place(_ rect: NSRect) -> NSWindow {
  let window = makeWindow()
  window.setFrame(rect, display: false, animate: true)
  window.makeKeyAndOrderFront(nil)
  pump(1)
  return window
}

var ok = true
for (name, id) in [("menu bar screen", primary), ("second screen", display.displayID)] {
  // The same input as tryMoveToScreenAndSetFullscreen in common.dart.
  let bounds = CGDisplayBounds(id)
  let asked = NSRect(x: bounds.minX + 30, y: bounds.minY + 30, width: 600, height: 400)

  // RustDesk 1.5.5, for comparison only.
  focusSecondScreen()
  var old = asked
  old.origin.y = NSScreen.main!.frame.height - asked.minY - asked.height
  let oldWindow = place(old)
  print("\(name), old code: asked y=\(old.minY), got \(oldWindow.frame), right screen: \(displayID(oldWindow.screen) == id)")
  oldWindow.close()

  // The same conversion as "setFrame" in FlutterMultiWindowPlugin.swift.
  focusSecondScreen()
  var rect = asked
  rect.topLeft.x = rect.origin.x
  rect.topLeft.y = rect.origin.y
  let window = place(rect)
  let onScreen = displayID(window.screen) == id
  let exact = rect.minY == height - asked.minY - asked.height && window.frame == rect
  print("\(name), new code: asked y=\(rect.minY), got \(window.frame), right screen: \(onScreen), exact: \(exact)")
  ok = ok && onScreen && exact
  window.close()
}
print(ok ? "PASS" : "FAIL")
exit(ok ? 0 : 1)
