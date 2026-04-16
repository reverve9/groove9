import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  var statusItem: NSStatusItem!
  var trackTitle: String = "Groove9"
  var isPlaying: Bool = false
  private var methodChannel: FlutterMethodChannel?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    // 메뉴바 아이콘 설정
    statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let button = statusItem.button {
      button.image = NSImage(systemSymbolName: "headphones", accessibilityDescription: "Groove9")
      button.action = #selector(statusBarClicked(_:))
      button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
    buildMenu()

    // Flutter MethodChannel 설정
    if let controller = mainFlutterWindow?.contentViewController as? FlutterViewController {
      methodChannel = FlutterMethodChannel(
        name: "com.groove9/statusbar",
        binaryMessenger: controller.engine.binaryMessenger
      )
      methodChannel?.setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        switch call.method {
        case "updateTrack":
          if let args = call.arguments as? [String: Any] {
            self.trackTitle = args["title"] as? String ?? "Groove9"
            self.isPlaying = args["isPlaying"] as? Bool ?? false
            self.buildMenu()
          }
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  // 창 닫으면 종료하지 않고 숨기기
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  // Dock 아이콘 클릭 시 창 다시 표시
  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    if !flag {
      mainFlutterWindow?.makeKeyAndOrderFront(self)
    }
    return true
  }

  @objc func statusBarClicked(_ sender: NSStatusBarButton) {
    let event = NSApp.currentEvent!
    if event.type == .rightMouseUp {
      statusItem.menu = buildContextMenu()
      statusItem.button?.performClick(nil)
      statusItem.menu = nil
    } else {
      showWindow()
    }
  }

  func showWindow() {
    mainFlutterWindow?.makeKeyAndOrderFront(self)
    NSApp.activate(ignoringOtherApps: true)
  }

  func buildMenu() {
    // 메뉴바 아이콘 업데이트
    if let button = statusItem.button {
      let symbolName = isPlaying ? "headphones" : "headphones"
      button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Groove9")
    }
  }

  func buildContextMenu() -> NSMenu {
    let menu = NSMenu()

    // 현재 트랙 정보
    let trackItem = NSMenuItem(title: trackTitle, action: nil, keyEquivalent: "")
    trackItem.isEnabled = false
    menu.addItem(trackItem)

    menu.addItem(NSMenuItem.separator())

    // 재생 컨트롤
    let prevItem = NSMenuItem(title: "이전 곡", action: #selector(prevTrack), keyEquivalent: "")
    prevItem.target = self
    menu.addItem(prevItem)

    let playPauseTitle = isPlaying ? "일시정지" : "재생"
    let playItem = NSMenuItem(title: playPauseTitle, action: #selector(togglePlayPause), keyEquivalent: "")
    playItem.target = self
    menu.addItem(playItem)

    let nextItem = NSMenuItem(title: "다음 곡", action: #selector(nextTrack), keyEquivalent: "")
    nextItem.target = self
    menu.addItem(nextItem)

    menu.addItem(NSMenuItem.separator())

    // 창 열기
    let showItem = NSMenuItem(title: "Groove9 열기", action: #selector(showWindowAction), keyEquivalent: "")
    showItem.target = self
    menu.addItem(showItem)

    // 종료
    let quitItem = NSMenuItem(title: "종료", action: #selector(quitApp), keyEquivalent: "q")
    quitItem.target = self
    menu.addItem(quitItem)

    return menu
  }

  @objc func togglePlayPause() {
    methodChannel?.invokeMethod("togglePlayPause", arguments: nil)
  }

  @objc func nextTrack() {
    methodChannel?.invokeMethod("nextTrack", arguments: nil)
  }

  @objc func prevTrack() {
    methodChannel?.invokeMethod("prevTrack", arguments: nil)
  }

  @objc func showWindowAction() {
    showWindow()
  }

  @objc func quitApp() {
    NSApp.terminate(nil)
  }
}
