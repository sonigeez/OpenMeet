import Foundation
import AVFoundation
import ScreenCaptureKit

enum RecordingMode: String {
    case mixed = "mixed"           // Mix both streams into one file
    case separate = "separate"     // Keep as separate tracks
}

enum AudioFormat: String {
    case wav = "wav"
    case m4a = "m4a"
    case mp3 = "mp3"
}

class AudioRecordingEngine: NSObject {

    // MARK: - Properties
    private var micEngine: AVAudioEngine?
    private var systemEngine: AVAudioEngine?

    private var micFile: AVAudioFile?
    private var systemFile: AVAudioFile?
    private var mixedFile: AVAudioFile?

    private var isRecording = false
    private var recordingMode: RecordingMode = .mixed
    private var audioFormat: AudioFormat = .m4a

    private var micInputNode: AVAudioInputNode?
    private var systemAudioTap: AVAudioNode?

    private var recordingStartTime: Date?
    private var outputDirectory: URL?

    // Audio level monitoring
    private var micLevelTimer: Timer?
    private var systemLevelTimer: Timer?
    private var levelUpdateCallback: ((Float, Float) -> Void)?

    private var micAveragePower: Float = 0.0
    private var systemAveragePower: Float = 0.0

    // Screen capture for system audio
    private var streamOutput: CaptureEngineStreamOutput?
    private var stream: SCStream?

    // MARK: - Initialization
    override init() {
        super.init()
        setupOutputDirectory()
    }

    private func setupOutputDirectory() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        outputDirectory = documentsPath.appendingPathComponent("Recordings", isDirectory: true)

        try? FileManager.default.createDirectory(at: outputDirectory!, withIntermediateDirectories: true, attributes: nil)
    }

    // MARK: - Permission Checking
    func checkPermissions(completion: @escaping (Bool, String?) -> Void) {
        // Check microphone permission
        let micStatus = AVCaptureDevice.authorizationStatus(for: .audio)

        switch micStatus {
        case .authorized:
            // Check screen recording permission (needed for system audio)
            checkScreenRecordingPermission(completion: completion)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                DispatchQueue.main.async {
                    if granted {
                        self.checkScreenRecordingPermission(completion: completion)
                    } else {
                        completion(false, "Microphone permission denied")
                    }
                }
            }
        case .denied, .restricted:
            completion(false, "Microphone permission denied. Please enable it in System Preferences.")
        @unknown default:
            completion(false, "Unknown microphone permission status")
        }
    }

    private func checkScreenRecordingPermission(completion: @escaping (Bool, String?) -> Void) {
        // For macOS 10.15+, we need screen recording permission to capture system audio
        if #available(macOS 12.3, *) {
            // Try to get available content - this will trigger permission prompt if needed
            SCShareableContent.getWithCompletionHandler { content, error in
                DispatchQueue.main.async {
                    if error != nil {
                        completion(false, "Screen recording permission needed for system audio capture")
                    } else {
                        completion(true, nil)
                    }
                }
            }
        } else {
            // For older macOS versions, we'll use a different approach
            completion(true, nil)
        }
    }

    // MARK: - Recording Control
    func startRecording(mode: String, format: String, completion: @escaping (Bool, String?, [String: Any]?) -> Void) {
        guard !isRecording else {
            completion(false, "Recording already in progress", nil)
            return
        }

        recordingMode = RecordingMode(rawValue: mode) ?? .mixed
        audioFormat = AudioFormat(rawValue: format) ?? .m4a

        checkPermissions { [weak self] granted, error in
            guard let self = self else { return }

            if !granted {
                completion(false, error ?? "Permission denied", nil)
                return
            }

            self.recordingStartTime = Date()

            do {
                try self.setupRecordingEngines()
                self.isRecording = true
                self.startLevelMonitoring()

                let recordingInfo: [String: Any] = [
                    "startTime": ISO8601DateFormatter().string(from: self.recordingStartTime!),
                    "mode": mode,
                    "format": format
                ]

                completion(true, nil, recordingInfo)
            } catch {
                completion(false, "Failed to start recording: \(error.localizedDescription)", nil)
            }
        }
    }

    func stopRecording(completion: @escaping (Bool, String?, [String: Any]?) -> Void) {
        guard isRecording else {
            completion(false, "No recording in progress", nil)
            return
        }

        isRecording = false
        stopLevelMonitoring()

        // Stop engines
        micEngine?.stop()
        systemEngine?.stop()
        stream?.stopCapture()

        // Close files
        micFile = nil
        systemFile = nil
        mixedFile = nil

        let duration = Date().timeIntervalSince(recordingStartTime ?? Date())

        // Get saved file paths
        var filePaths: [String] = []
        if recordingMode == .mixed {
            if let mixedPath = getMixedFilePath() {
                filePaths.append(mixedPath.path)
            }
        } else {
            if let micPath = getMicFilePath() {
                filePaths.append(micPath.path)
            }
            if let sysPath = getSystemFilePath() {
                filePaths.append(sysPath.path)
            }
        }

        let recordingInfo: [String: Any] = [
            "duration": duration,
            "filePaths": filePaths,
            "endTime": ISO8601DateFormatter().string(from: Date())
        ]

        completion(true, nil, recordingInfo)
    }

    // MARK: - Engine Setup
    private func setupRecordingEngines() throws {
        let timestamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")

        if recordingMode == .mixed {
            try setupMixedRecording(timestamp: timestamp)
        } else {
            try setupSeparateRecording(timestamp: timestamp)
        }

        // Start the engines
        try micEngine?.start()

        // Start system audio capture using ScreenCaptureKit
        if #available(macOS 12.3, *) {
            try startSystemAudioCapture()
        }
    }

    private func setupMixedRecording(timestamp: String) throws {
        micEngine = AVAudioEngine()
        guard let engine = micEngine else { return }

        micInputNode = engine.inputNode
        let format = micInputNode!.outputFormat(forBus: 0)

        // Create output file
        let fileName = "recording_\(timestamp).\(audioFormat.rawValue)"
        let fileURL = outputDirectory!.appendingPathComponent(fileName)

        let settings = getAudioSettings(format: audioFormat)
        mixedFile = try AVAudioFile(forWriting: fileURL, settings: settings)

        // Install tap on microphone
        micInputNode?.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, time in
            try? self?.mixedFile?.write(from: buffer)
            self?.updateMicLevel(buffer: buffer)
        }
    }

    private func setupSeparateRecording(timestamp: String) throws {
        // Setup microphone engine
        micEngine = AVAudioEngine()
        guard let engine = micEngine else { return }

        micInputNode = engine.inputNode
        let micFormat = micInputNode!.outputFormat(forBus: 0)

        // Create microphone file
        let micFileName = "mic_\(timestamp).\(audioFormat.rawValue)"
        let micFileURL = outputDirectory!.appendingPathComponent(micFileName)
        let settings = getAudioSettings(format: audioFormat)
        micFile = try AVAudioFile(forWriting: micFileURL, settings: settings)

        // Install tap on microphone
        micInputNode?.installTap(onBus: 0, bufferSize: 4096, format: micFormat) { [weak self] buffer, time in
            try? self?.micFile?.write(from: buffer)
            self?.updateMicLevel(buffer: buffer)
        }

        // System audio will be captured separately via ScreenCaptureKit
    }

    @available(macOS 12.3, *)
    private func startSystemAudioCapture() throws {
        SCShareableContent.getWithCompletionHandler { [weak self] content, error in
            guard let self = self, let content = content, error == nil else {
                print("Failed to get shareable content: \(error?.localizedDescription ?? "unknown")")
                return
            }

            // Configure to capture system audio
            let config = SCStreamConfiguration()
            config.capturesAudio = true
            config.sampleRate = 48000
            config.channelCount = 2

            // Create filter for all display content (to get system audio)
            let filter = SCContentFilter(desktopIndependentWindow: nil)

            // Create stream output handler
            self.streamOutput = CaptureEngineStreamOutput(
                audioFormat: self.audioFormat,
                outputDirectory: self.outputDirectory!,
                recordingMode: self.recordingMode
            ) { level in
                self.systemAveragePower = level
            }

            // Create and start stream
            self.stream = SCStream(filter: filter, configuration: config, delegate: nil)

            do {
                try self.stream?.addStreamOutput(self.streamOutput!, type: .audio, sampleHandlerQueue: .global())
                self.stream?.startCapture()
            } catch {
                print("Failed to start system audio capture: \(error)")
            }
        }
    }

    // MARK: - Audio Settings
    private func getAudioSettings(format: AudioFormat) -> [String: Any] {
        switch format {
        case .wav:
            return [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 48000.0,
                AVNumberOfChannelsKey: 2,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false
            ]
        case .m4a:
            return [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 48000.0,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 192000
            ]
        case .mp3:
            // Note: MP3 encoding requires additional setup
            return [
                AVFormatIDKey: kAudioFormatMPEGLayer3,
                AVSampleRateKey: 48000.0,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 192000
            ]
        }
    }

    // MARK: - Audio Level Monitoring
    private func startLevelMonitoring() {
        levelUpdateCallback?(0, 0)

        micLevelTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.levelUpdateCallback?(self?.micAveragePower ?? 0, self?.systemAveragePower ?? 0)
        }
    }

    private func stopLevelMonitoring() {
        micLevelTimer?.invalidate()
        systemLevelTimer?.invalidate()
        micLevelTimer = nil
        systemLevelTimer = nil
    }

    func setLevelUpdateCallback(_ callback: @escaping (Float, Float) -> Void) {
        levelUpdateCallback = callback
    }

    private func updateMicLevel(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        let channelDataValue = channelData.pointee
        let channelDataValueArray = stride(from: 0, to: Int(buffer.frameLength), by: buffer.stride).map { channelDataValue[$0] }

        let rms = sqrt(channelDataValueArray.map { $0 * $0 }.reduce(0, +) / Float(buffer.frameLength))
        let avgPower = 20 * log10(rms)

        micAveragePower = max(0, min(1, (avgPower + 50) / 50)) // Normalize to 0-1
    }

    // MARK: - File Management
    private func getMixedFilePath() -> URL? {
        return mixedFile?.url
    }

    private func getMicFilePath() -> URL? {
        return micFile?.url
    }

    private func getSystemFilePath() -> URL? {
        return streamOutput?.outputFileURL
    }

    func getRecordingsList() -> [[String: Any]] {
        guard let recordingsDir = outputDirectory else { return [] }

        do {
            let files = try FileManager.default.contentsOfDirectory(at: recordingsDir, includingPropertiesForKeys: [.fileSizeKey, .creationDateKey], options: .skipsHiddenFiles)

            return files.compactMap { url in
                guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
                      let fileSize = attributes[.size] as? Int64,
                      let creationDate = attributes[.creationDate] as? Date else {
                    return nil
                }

                return [
                    "path": url.path,
                    "name": url.lastPathComponent,
                    "size": fileSize,
                    "date": ISO8601DateFormatter().string(from: creationDate),
                    "duration": 0 // Will be calculated if needed
                ] as [String: Any]
            }.sorted { (dict1, dict2) -> Bool in
                guard let date1String = dict1["date"] as? String,
                      let date2String = dict2["date"] as? String,
                      let date1 = ISO8601DateFormatter().date(from: date1String),
                      let date2 = ISO8601DateFormatter().date(from: date2String) else {
                    return false
                }
                return date1 > date2
            }
        } catch {
            print("Error reading recordings: \(error)")
            return []
        }
    }

    func deleteRecording(path: String) -> Bool {
        do {
            try FileManager.default.removeItem(atPath: path)
            return true
        } catch {
            print("Error deleting file: \(error)")
            return false
        }
    }
}

// MARK: - Stream Output Handler
@available(macOS 12.3, *)
class CaptureEngineStreamOutput: NSObject, SCStreamOutput {
    private var audioFile: AVAudioFile?
    private let audioFormat: AudioFormat
    private let outputDirectory: URL
    private let recordingMode: RecordingMode
    private let levelCallback: (Float) -> Void
    var outputFileURL: URL?

    init(audioFormat: AudioFormat, outputDirectory: URL, recordingMode: RecordingMode, levelCallback: @escaping (Float) -> Void) {
        self.audioFormat = audioFormat
        self.outputDirectory = outputDirectory
        self.recordingMode = recordingMode
        self.levelCallback = levelCallback
        super.init()

        setupAudioFile()
    }

    private func setupAudioFile() {
        let timestamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let fileName = "system_\(timestamp).\(audioFormat.rawValue)"
        outputFileURL = outputDirectory.appendingPathComponent(fileName)

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 48000.0,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 192000
        ]

        do {
            audioFile = try AVAudioFile(forWriting: outputFileURL!, settings: settings)
        } catch {
            print("Failed to create audio file: \(error)")
        }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }

        // Convert CMSampleBuffer to AVAudioPCMBuffer and write to file
        if let audioFile = audioFile {
            do {
                let audioBufferList = AudioBufferList.allocate(maximumBuffers: 1)
                var blockBuffer: CMBlockBuffer?

                CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
                    sampleBuffer,
                    bufferListSizeNeededOut: nil,
                    bufferListOut: audioBufferList.unsafeMutablePointer,
                    bufferListSize: MemoryLayout<AudioBufferList>.size,
                    blockBufferAllocator: nil,
                    blockBufferMemoryAllocator: nil,
                    flags: 0,
                    blockBufferOut: &blockBuffer
                )

                // Calculate audio level
                if let channelData = audioBufferList.unsafePointer.pointee.mBuffers.mData {
                    let frameLength = Int(audioBufferList.unsafePointer.pointee.mBuffers.mDataByteSize) / MemoryLayout<Float>.size
                    let channelDataArray = Array(UnsafeBufferPointer(start: channelData.assumingMemoryBound(to: Float.self), count: frameLength))

                    let rms = sqrt(channelDataArray.map { $0 * $0 }.reduce(0, +) / Float(frameLength))
                    let avgPower = 20 * log10(rms)
                    let normalizedLevel = max(0, min(1, (avgPower + 50) / 50))

                    levelCallback(normalizedLevel)
                }

                // Note: Writing CMSampleBuffer directly to AVAudioFile requires additional conversion
                // This is a simplified version - production code would need proper format conversion

            } catch {
                print("Error processing audio buffer: \(error)")
            }
        }
    }
}
