// Places real windows with the plugin's own coordinate code (rect.swift is cut
// from FlutterWindow.swift by run.sh) and checks which screen they land on.
import AppKit

func pump(_ seconds: Double) {
  RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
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
let display = CGVirtualDisplay(descriptor: descriptor)
let settings = CGVirtualDisplaySettings()
settings.hiDPI = 0
settings.modes = [CGVirtualDisplayMode(width: 2560, height: 1440, refreshRate: 60)]
guard display.apply(settings) else { fail("could not create the second screen") }
pump(3)
guard NSScreen.screens.count >= 2 else { fail("the second screen did not appear") }
if CGDisplayBounds(display.displayID).height == height {
  fail("both screens have the same height, so this test proves nothing")
}

// Give the second screen the keyboard focus. This is what breaks NSScreen.main.
let focus = makeWindow()
let second = NSScreen.screens.first { displayID($0) == display.displayID }!
focus.setFrameOrigin(NSPoint(x: second.frame.midX, y: second.frame.midY))
focus.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
pump(2)
print("screens:", NSScreen.screens.map { $0.frame })
print("focus is on the second screen:", displayID(NSScreen.main) == display.displayID)

for id in [primary, display.displayID] {
  // The same input as tryMoveToScreenAndSetFullscreen in common.dart.
  let bounds = CGDisplayBounds(id)
  var rect = NSRect(x: bounds.minX + 30, y: bounds.minY + 30, width: 600, height: 400)
  // The same conversion as "setFrame" in FlutterMultiWindowPlugin.swift.
  rect.topLeft.x = rect.origin.x
  rect.topLeft.y = rect.origin.y

  let window = makeWindow()
  window.setFrame(rect, display: false, animate: true)
  window.makeKeyAndOrderFront(nil)
  pump(1)
  let expectedY = height - (bounds.minY + 30) - 400
  print("display \(id): asked for y=\(rect.origin.y), correct y=\(expectedY), window \(window.frame)")
  if rect.origin.y != expectedY { fail("wrong coordinates") }
  if displayID(window.screen) != id { fail("the window is on another screen") }
}
print("PASS")
