import Cocoa
import FlutterMacOS
import AVFoundation

@NSApplicationMain
class AppDelegate: FlutterAppDelegate {

    private var audioRecordingEngine: AudioRecordingEngine?
    private var audioLevelEventSink: FlutterEventSink?

    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    override func applicationDidFinishLaunching(_ notification: Notification) {
        let controller: FlutterViewController = mainFlutterWindow?.contentViewController as! FlutterViewController

        setupMethodChannel(controller: controller)
        setupEventChannel(controller: controller)

        audioRecordingEngine = AudioRecordingEngine()

        // Setup audio level callback
        audioRecordingEngine?.setLevelUpdateCallback { [weak self] micLevel, systemLevel in
            self?.audioLevelEventSink?([
                "micLevel": micLevel,
                "systemLevel": systemLevel
            ])
        }
    }

    // MARK: - Method Channel Setup
    private func setupMethodChannel(controller: FlutterViewController) {
        let methodChannel = FlutterMethodChannel(
            name: "com.openmeet.audio_recorder/methods",
            binaryMessenger: controller.engine.binaryMessenger
        )

        methodChannel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            guard let self = self else { return }

            switch call.method {
            case "checkPermissions":
                self.checkPermissions(result: result)

            case "startRecording":
                self.startRecording(call: call, result: result)

            case "stopRecording":
                self.stopRecording(result: result)

            case "isRecording":
                result(self.audioRecordingEngine?.isRecording ?? false)

            case "getRecordingsList":
                self.getRecordingsList(result: result)

            case "deleteRecording":
                self.deleteRecording(call: call, result: result)

            case "getOutputDirectory":
                self.getOutputDirectory(result: result)

            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    // MARK: - Event Channel Setup
    private func setupEventChannel(controller: FlutterViewController) {
        let eventChannel = FlutterEventChannel(
            name: "com.openmeet.audio_recorder/audio_levels",
            binaryMessenger: controller.engine.binaryMessenger
        )

        eventChannel.setStreamHandler(AudioLevelStreamHandler(eventSinkCallback: { [weak self] eventSink in
            self?.audioLevelEventSink = eventSink
        }))
    }

    // MARK: - Method Handlers
    private func checkPermissions(result: @escaping FlutterResult) {
        audioRecordingEngine?.checkPermissions { granted, error in
            DispatchQueue.main.async {
                if granted {
                    result(["granted": true])
                } else {
                    result(["granted": false, "error": error ?? "Permission denied"])
                }
            }
        }
    }

    private func startRecording(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let mode = args["mode"] as? String,
              let format = args["format"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Missing mode or format", details: nil))
            return
        }

        audioRecordingEngine?.startRecording(mode: mode, format: format) { success, error, info in
            DispatchQueue.main.async {
                if success {
                    result(["success": true, "info": info ?? [:]])
                } else {
                    result(FlutterError(code: "RECORDING_FAILED", message: error ?? "Failed to start recording", details: nil))
                }
            }
        }
    }

    private func stopRecording(result: @escaping FlutterResult) {
        audioRecordingEngine?.stopRecording { success, error, info in
            DispatchQueue.main.async {
                if success {
                    result(["success": true, "info": info ?? [:]])
                } else {
                    result(FlutterError(code: "STOP_FAILED", message: error ?? "Failed to stop recording", details: nil))
                }
            }
        }
    }

    private func getRecordingsList(result: @escaping FlutterResult) {
        let recordings = audioRecordingEngine?.getRecordingsList() ?? []
        result(recordings)
    }

    private func deleteRecording(call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let path = args["path"] as? String else {
            result(FlutterError(code: "INVALID_ARGUMENTS", message: "Missing path", details: nil))
            return
        }

        let success = audioRecordingEngine?.deleteRecording(path: path) ?? false
        result(["success": success])
    }

    private func getOutputDirectory(result: @escaping FlutterResult) {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let outputDirectory = documentsPath.appendingPathComponent("Recordings", isDirectory: true)
        result(["path": outputDirectory.path])
    }
}

// MARK: - Event Stream Handler
class AudioLevelStreamHandler: NSObject, FlutterStreamHandler {
    private let eventSinkCallback: (FlutterEventSink?) -> Void

    init(eventSinkCallback: @escaping (FlutterEventSink?) -> Void) {
        self.eventSinkCallback = eventSinkCallback
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSinkCallback(events)
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSinkCallback(nil)
        return nil
    }
}
