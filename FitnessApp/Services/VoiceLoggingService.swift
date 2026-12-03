import Foundation
import Speech
import AVFoundation
import SwiftUI

@MainActor
public final class VoiceLoggingService: NSObject, ObservableObject {
    public static let shared = VoiceLoggingService()
    
    @Published public var liveTranscript: String = ""
    @Published public var isListening: Bool = false
    @Published public var isAuthorized: Bool = false
    @Published public var audioLevel: Float = 0.0 // For pulsing Ember listening animation
    @Published public var parsedResult: VoiceParsedResult? = nil
    @Published public var statusMessage: String = "Tap to speak"
    
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    override private init() {
        super.init()
        checkAuthorization()
    }
    
    public func checkAuthorization() {
        #if targetEnvironment(simulator)
        self.isAuthorized = true
        #else
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor in
                self?.isAuthorized = (authStatus == .authorized)
            }
        }
        #endif
    }
    
    public func requestPermissions(completion: @escaping (Bool) -> Void) {
        #if targetEnvironment(simulator)
        self.isAuthorized = true
        completion(true)
        #else
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor in
                let authorized = (authStatus == .authorized)
                self?.isAuthorized = authorized
                completion(authorized)
            }
        }
        #endif
    }
    
    public func startListening() {
        guard !isListening else { return }
        liveTranscript = ""
        parsedResult = nil
        statusMessage = "Listening..."
        
        #if targetEnvironment(simulator)
        // Simulator has no hardware microphone stream
        isListening = true
        statusMessage = "Listening (Use Simulator Test Bar below to simulate speech)"
        #else
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            guard let recognitionRequest = recognitionRequest else {
                statusMessage = "Unable to create speech request"
                return
            }
            recognitionRequest.shouldReportPartialResults = true
            
            // Strictly on-device privacy guarantee
            if #available(iOS 13, *), speechRecognizer?.supportsOnDeviceRecognition == true {
                recognitionRequest.requiresOnDeviceRecognition = true
            }
            
            let inputNode = audioEngine.inputNode
            recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
                guard let self = self else { return }
                
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    self.liveTranscript = text
                    self.parsedResult = VoiceCommandParser.parse(rawTranscript: text)
                }
                
                if error != nil || (result?.isFinal ?? false) {
                    self.stopListening()
                }
            }
            
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                self?.recognitionRequest?.append(buffer)
                
                // Compute audio meter level for Ember wave animation
                let channelData = buffer.floatChannelData?[0]
                let frames = buffer.frameLength
                if let channelData = channelData, frames > 0 {
                    var sum: Float = 0
                    for i in 0..<Int(frames) {
                        sum += abs(channelData[i])
                    }
                    let avg = sum / Float(frames)
                    Task { @MainActor in
                        self?.audioLevel = min(1.0, avg * 10.0)
                    }
                }
            }
            
            audioEngine.prepare()
            try audioEngine.start()
            isListening = true
            HapticFeedbackManager.shared.lightImpact()
        } catch {
            statusMessage = "Microphone unavailable: \(error.localizedDescription)"
            isListening = false
        }
        #endif
    }
    
    public func stopListening() {
        guard isListening else { return }
        isListening = false
        
        #if !targetEnvironment(simulator)
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
        
        if liveTranscript.isEmpty {
            statusMessage = "Didn't catch that. Tap mic to try again."
        } else {
            statusMessage = "Ready to review"
            parsedResult = VoiceCommandParser.parse(rawTranscript: liveTranscript)
        }
        audioLevel = 0.0
    }
    
    // MARK: - Simulator & Direct Text Simulation
    public func simulateVoiceInput(text: String) {
        liveTranscript = text
        isListening = false
        parsedResult = VoiceCommandParser.parse(rawTranscript: text)
        statusMessage = "Recognized: '\(text)'"
        HapticFeedbackManager.shared.success()
    }
}
