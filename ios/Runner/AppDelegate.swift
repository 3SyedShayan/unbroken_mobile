import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let alarmChannelName = "app.unbroken.mobile/alarm_audio"
  private var alarmPlayer: AVAudioPlayer?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: alarmChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "startAlarmLoop":
        self?.startAlarmLoop()
        result(nil)
      case "stopAlarmLoop":
        self?.stopAlarmLoop()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func startAlarmLoop() {
    stopAlarmLoop()

    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, options: [])
      try session.setActive(true)
    } catch {
      // Continue trying to play even if session activation logs an error.
    }

    guard let url = Bundle.main.url(forResource: "unbroken_alarm", withExtension: "caf") else {
      return
    }

    do {
      let player = try AVAudioPlayer(contentsOf: url)
      player.numberOfLoops = -1
      player.volume = 1.0
      player.prepareToPlay()
      player.play()
      alarmPlayer = player
    } catch {
      alarmPlayer = nil
    }
  }

  private func stopAlarmLoop() {
    alarmPlayer?.stop()
    alarmPlayer = nil
    do {
      try AVAudioSession.sharedInstance().setActive(
        false,
        options: .notifyOthersOnDeactivation
      )
    } catch {
      // Ignore deactivation errors if no session was active.
    }
  }

  override func applicationWillTerminate(_ application: UIApplication) {
    stopAlarmLoop()
    super.applicationWillTerminate(application)
  }
}
