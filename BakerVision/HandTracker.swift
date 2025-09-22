//
//  HandTracker.swift
//  BakerVision
//
//  Created by Sam Smith on 16/09/2025.
//

import SwiftUI
import Combine
import AVFoundation
import Vision
import CoreGraphics
import ApplicationServices

class HandTracker: NSObject, ObservableObject {
    @Published var isTracking = false
    @Published var currentGesture: HandGesture = .none
    
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput?
    private var handPoseRequest: VNDetectHumanHandPoseRequest?
    
    // Mouse control properties
    private var previousLocation: CGPoint = .zero
    private var currentLocation: CGPoint = .zero
    private let smoothingFactor: CGFloat = 7.0
    private let frameReduction: CGFloat = 380.0
    private let clickProximityThreshold: CGFloat = 0.06
    
    // Screen dimensions
    private var screenSize: CGSize {
        return NSScreen.main?.frame.size ?? CGSize(width: 1920, height: 1080)
    }
    
    // Audio feedback
    private var audioPlayer: AVAudioPlayer?
    
    enum HandGesture {
        case none
        case moveMouse      // Index finger only
        case leftClick      // Thumb + Index
        case rightClick     // Index + Middle
        case doubleClick     // Thumb + Index + Middle
        case scrollUp       // Thumb only
        case scrollDown     // Pinky only
    }
    
    override init() {
        super.init()
        setupHandPoseRequest()
        setupAudio()
    }
    
    private func setupHandPoseRequest() {
        handPoseRequest = VNDetectHumanHandPoseRequest { [weak self] request, error in
            guard let self = self else { return }
            
            if let error = error {
                print("Hand pose detection error: \(error)")
                return
            }
            
            self.processHandPoseResults(request.results as? [VNHumanHandPoseObservation])
        }
        
        handPoseRequest?.maximumHandCount = 1
    }
    
    private func setupAudio() {
        // Load audio files for feedback
        // Audio files are now included in the bundle
    }
    
    func requestPermissions() {
        requestCameraPermission()
        requestAccessibilityPermission()
    }
    
    private func requestCameraPermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        print("Current camera permission status: \(status.rawValue)")
        
        switch status {
        case .authorized:
            print("Camera permission already granted")
            setupCamera()
        case .notDetermined:
            print("Requesting camera permission...")
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    print("Camera permission request result: \(granted)")
                    if granted {
                        print("Camera permission granted")
                        self.setupCamera()
                    } else {
                        print("Camera permission denied by user")
                        self.showCameraPermissionDeniedAlert()
                    }
                }
            }
        case .denied:
            print("Camera permission previously denied")
            showCameraPermissionDeniedAlert()
        case .restricted:
            print("Camera permission restricted by system")
            showCameraPermissionDeniedAlert()
        @unknown default:
            print("Unknown camera permission status")
            showCameraPermissionDeniedAlert()
        }
    }
    
    private func requestAccessibilityPermission() {
        if !AXIsProcessTrusted() {
            print("Requesting accessibility permission...")
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
            AXIsProcessTrustedWithOptions(options as CFDictionary)
            
            // Check if permission was granted after a short delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if !AXIsProcessTrusted() {
                    print("Accessibility permission denied or not granted")
                    self.showAccessibilityPermissionDeniedAlert()
                } else {
                    print("Accessibility permission granted")
                }
            }
        } else {
            print("Accessibility permission already granted")
        }
    }
    
    private func showCameraPermissionDeniedAlert() {
        showPermissionAlert(
            title: "Camera Access Required",
            message: "BakerVision needs camera access to track your hand gestures.\n\nTo enable camera access:\n1. Go to System Preferences > Security & Privacy > Privacy > Camera\n2. Check the box next to BakerVision\n3. Restart the app"
        )
    }
    
    private func showAccessibilityPermissionDeniedAlert() {
        showPermissionAlert(
            title: "Accessibility Access Required",
            message: "BakerVision needs accessibility access to control your mouse cursor.\n\nTo enable accessibility access:\n1. Go to System Preferences > Security & Privacy > Privacy > Accessibility\n2. Click the lock icon and enter your password\n3. Check the box next to BakerVision\n4. Restart the app"
        )
    }
    
    private func showPermissionAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "Open System Preferences")
        alert.addButton(withTitle: "Cancel")
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy")!)
        }
    }
    
    private func setupCamera() {
        captureSession = AVCaptureSession()
        
        guard let captureSession = captureSession else { 
            print("Failed to create capture session")
            return 
        }
        
        // Configure session preset
        if captureSession.canSetSessionPreset(.high) {
            captureSession.sessionPreset = .high
        } else if captureSession.canSetSessionPreset(.medium) {
            captureSession.sessionPreset = .medium
        } else {
            print("Warning: Using default session preset")
        }
        
        // Add video input
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            print("Failed to get front camera device")
            return
        }
        
        do {
            let videoInput = try AVCaptureDeviceInput(device: videoDevice)
            
            if captureSession.canAddInput(videoInput) {
                captureSession.addInput(videoInput)
                print("Successfully added video input")
            } else {
                print("Cannot add video input to session")
                return
            }
        } catch {
            print("Error creating video input: \(error)")
            return
        }
        
        // Add video output
        videoOutput = AVCaptureVideoDataOutput()
        videoOutput?.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput?.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
        
        if let videoOutput = videoOutput, captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
            print("Successfully added video output")
        } else {
            print("Cannot add video output to session")
            return
        }
        
        // Start session
        DispatchQueue.global(qos: .userInitiated).async {
            if !captureSession.isRunning {
                captureSession.startRunning()
                print("Capture session started")
            }
        }
    }
    
    func toggleTracking() {
        isTracking.toggle()
        
        if isTracking {
            startTracking()
        } else {
            stopTracking()
        }
    }
    
    private func startTracking() {
        guard let captureSession = captureSession else {
            setupCamera()
            return
        }
        
        if !captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                captureSession.startRunning()
            }
        }
    }
    
    private func stopTracking() {
        captureSession?.stopRunning()
    }
    
    private func processHandPoseResults(_ results: [VNHumanHandPoseObservation]?) {
        guard let results = results, !results.isEmpty else {
            DispatchQueue.main.async {
                self.currentGesture = .none
            }
            return
        }
        
        let handObservation = results[0]
        
        // Only process if confidence is high enough
        guard handObservation.confidence > 0.5 else {
            DispatchQueue.main.async {
                self.currentGesture = .none
            }
            return
        }
        
        do {
            let fingers = try detectFingerStates(from: handObservation)
            let gesture = determineGesture(from: fingers)
            
            DispatchQueue.main.async {
                self.currentGesture = gesture
                self.executeGesture(gesture, handObservation: handObservation)
            }
        } catch {
            print("Error processing hand pose: \(error)")
        }
    }
    
    private func detectFingerStates(from observation: VNHumanHandPoseObservation) throws -> [Bool] {
        var fingerStates: [Bool] = []
        
        // Get finger tip landmarks
        let thumbTip = try observation.recognizedPoint(.thumbTip)
        let thumbIP = try observation.recognizedPoint(.thumbIP)
        let indexTip = try observation.recognizedPoint(.indexTip)
        let indexPIP = try observation.recognizedPoint(.indexPIP)
        let middleTip = try observation.recognizedPoint(.middleTip)
        let middlePIP = try observation.recognizedPoint(.middlePIP)
        let ringTip = try observation.recognizedPoint(.ringTip)
        let ringPIP = try observation.recognizedPoint(.ringPIP)
        let littleTip = try observation.recognizedPoint(.littleTip)
        let littlePIP = try observation.recognizedPoint(.littlePIP)
        
        // Check if fingers are up, matching Python/OpenCV logic
        // Thumb uses horizontal comparison (no mirroring)
        let thumbUp = thumbTip.location.x > thumbIP.location.x
        
        // Other fingers use vertical comparison. Based on calibration, "up" corresponds to tip.y > pip.y in Vision space
        let indexUp = indexTip.location.y > indexPIP.location.y
        let middleUp = middleTip.location.y > middlePIP.location.y
        let ringUp = ringTip.location.y > ringPIP.location.y
        let littleUp = littleTip.location.y > littlePIP.location.y
        
        // Debug logging to help understand the detection
        print("Finger states - Thumb: \(thumbUp), Index: \(indexUp), Middle: \(middleUp), Ring: \(ringUp), Little: \(littleUp)")
        
        fingerStates = [thumbUp, indexUp, middleUp, ringUp, littleUp]
        
        return fingerStates
    }
    
    private func determineGesture(from fingerStates: [Bool]) -> HandGesture {
        let thumb = fingerStates[0]
        let index = fingerStates[1]
        let middle = fingerStates[2]
        let ring = fingerStates[3]
        let little = fingerStates[4]
        
        // Thumb + Index both up: Left click (proximity checked in executor)
        if thumb && index && !middle && !ring && !little {
            print("Detected gesture: leftClick (thumb + index up)")
            return .leftClick
        }
        
        // Index + Middle both up: Right click (proximity checked in executor)
        if !thumb && index && middle && !ring && !little {
            print("Detected gesture: rightClick (index + middle up)")
            return .rightClick
        }
        
        // Thumb + Index + Middle all up: Double click
        if thumb && index && middle && !ring && !little {
            print("Detected gesture: doubleClick (thumb + index + middle up)")
            return .doubleClick
        }
        
        // Thumb only up: Scroll up
        if thumb && !index && !middle && !ring && !little {
            print("Detected gesture: scrollUp (thumb up only)")
            return .scrollUp
        }
        
        // Pinky only up: Scroll down
        if !thumb && !index && !middle && !ring && little {
            print("Detected gesture: scrollDown (little up only)")
            return .scrollDown
        }
        
        // Only index finger up: Mouse movement (lowest priority)
        if !thumb && index && !middle && !ring && !little {
            print("Detected gesture: moveMouse (index up only)")
            return .moveMouse
        }
        
        print("Detected gesture: none")
        return .none
    }
    
    private func executeGesture(_ gesture: HandGesture, handObservation: VNHumanHandPoseObservation) {
        switch gesture {
        case .moveMouse:
            executeMouseMovement(handObservation: handObservation)
        case .leftClick:
            executeLeftClick(handObservation: handObservation)
        case .rightClick:
            executeRightClick(handObservation: handObservation)
        case .doubleClick:
            executeDoubleClick(handObservation: handObservation)
        case .scrollUp:
            executeScrollUp()
        case .scrollDown:
            executeScrollDown()
        case .none:
            break
        }
    }
    
    private func executeMouseMovement(handObservation: VNHumanHandPoseObservation) {
        do {
            let indexTip = try handObservation.recognizedPoint(.indexTip)
            let location = indexTip.location
            
            // Convert normalized coordinates to screen coordinates
            let screenX = (1.0 - location.x) * screenSize.width
            let screenY = (1.0 - location.y) * screenSize.height // invert Y to match screen coordinates
            
            // Apply smoothing
            currentLocation = CGPoint(
                x: previousLocation.x + (screenX - previousLocation.x) / smoothingFactor,
                y: previousLocation.y + (screenY - previousLocation.y) / smoothingFactor
            )
            
            // Move mouse cursor
            let moveEvent = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: currentLocation, mouseButton: .left)
            moveEvent?.post(tap: .cghidEventTap)
            
            previousLocation = currentLocation
        } catch {
            print("Error executing mouse movement: \(error)")
        }
    }
    
    private func executeLeftClick(handObservation: VNHumanHandPoseObservation) {
        do {
            let thumbTip = try handObservation.recognizedPoint(.thumbTip)
            let indexTip = try handObservation.recognizedPoint(.indexTip)
            
            let distance = distanceBetween(thumbTip.location, indexTip.location)
            
            // Check if fingertips are close enough for a click
            if distance < clickProximityThreshold { // Threshold for click
                print("Left click executed - thumb and index fingertips close: \(distance)")
                playAudioFeedback(for: .leftClick)
                
                let clickEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: currentLocation, mouseButton: .left)
                clickEvent?.post(tap: .cghidEventTap)
                
                let releaseEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: currentLocation, mouseButton: .left)
                releaseEvent?.post(tap: .cghidEventTap)
            } else {
                print("Left click not executed - fingertips too far apart: \(distance)")
            }
        } catch {
            print("Error executing left click: \(error)")
        }
    }
    
    private func executeRightClick(handObservation: VNHumanHandPoseObservation) {
        do {
            let indexTip = try handObservation.recognizedPoint(.indexTip)
            let middleTip = try handObservation.recognizedPoint(.middleTip)
            
            let distance = distanceBetween(indexTip.location, middleTip.location)
            
            // Check if fingertips are close enough for a click
            if distance < clickProximityThreshold { // Threshold for click
                print("Right click executed - index and middle fingertips close: \(distance)")
                playAudioFeedback(for: .rightClick)
                
                let clickEvent = CGEvent(mouseEventSource: nil, mouseType: .rightMouseDown, mouseCursorPosition: currentLocation, mouseButton: .right)
                clickEvent?.post(tap: .cghidEventTap)
                
                let releaseEvent = CGEvent(mouseEventSource: nil, mouseType: .rightMouseUp, mouseCursorPosition: currentLocation, mouseButton: .right)
                releaseEvent?.post(tap: .cghidEventTap)
            } else {
                print("Right click not executed - fingertips too far apart: \(distance)")
            }
        } catch {
            print("Error executing right click: \(error)")
        }
    }
    
    private func executeDoubleClick(handObservation: VNHumanHandPoseObservation) {
        do {
            let thumbTip = try handObservation.recognizedPoint(.thumbTip)
            let indexTip = try handObservation.recognizedPoint(.indexTip)
            
            let distance = distanceBetween(thumbTip.location, indexTip.location)
            
            // Check if fingertips are close enough for a click
            if distance < clickProximityThreshold { // Threshold for click
                print("Double click executed - thumb and index fingertips close: \(distance)")
                playAudioFeedback(for: .doubleClick)
                
                // Double click
                let click1 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: currentLocation, mouseButton: .left)
                click1?.post(tap: .cghidEventTap)
                
                let release1 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: currentLocation, mouseButton: .left)
                release1?.post(tap: .cghidEventTap)
                
                // Small delay
                usleep(100000) // 100ms
                
                let click2 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: currentLocation, mouseButton: .left)
                click2?.post(tap: .cghidEventTap)
                
                let release2 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: currentLocation, mouseButton: .left)
                release2?.post(tap: .cghidEventTap)
            } else {
                print("Double click not executed - fingertips too far apart: \(distance)")
            }
        } catch {
            print("Error executing double click: \(error)")
        }
    }
    
    private func executeScrollUp() {
        let scrollEvent = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 0, wheel2: 3, wheel3: 0)
        scrollEvent?.post(tap: .cghidEventTap)
    }
    
    private func executeScrollDown() {
        let scrollEvent = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 0, wheel2: -3, wheel3: 0)
        scrollEvent?.post(tap: .cghidEventTap)
    }
    
    private func distanceBetween(_ point1: CGPoint, _ point2: CGPoint) -> CGFloat {
        let dx = point1.x - point2.x
        let dy = point1.y - point2.y
        return sqrt(dx * dx + dy * dy)
    }
    
    private func playAudioFeedback(for gesture: HandGesture) {
        // Match Python app's audio mapping
        // left click -> focus_change_keyboard.caf
        // right click -> focus_change_small.caf
        // double click -> jbl_begin.caf
        // webcam/cycle sound not used here; scroll -> jbl_cancel.caf for feedback
        let resource: (name: String, ext: String)? = {
            switch gesture {
            case .leftClick:
                return ("focus_change_keyboard", "caf")
            case .rightClick:
                return ("focus_change_small", "caf")
            case .doubleClick:
                return ("jbl_begin", "caf")
            case .scrollUp, .scrollDown:
                return ("jbl_cancel", "caf")
            default:
                return nil
            }
        }()
        
        if let r = resource, let url = Bundle.main.url(forResource: r.name, withExtension: r.ext) {
            loadAndPlayAudio(from: url)
        }
    }
    
    private func loadAndPlayAudio(from url: URL) {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
        } catch {
            print("Error playing audio: \(error)")
        }
    }
}

extension HandTracker: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard isTracking else { return }
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            print("Failed to get pixel buffer from sample buffer")
            return
        }
        
        guard let handPoseRequest = handPoseRequest else {
            print("Hand pose request not initialized")
            return
        }
        
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        
        do {
            try handler.perform([handPoseRequest])
        } catch {
            print("Failed to perform hand pose request: \(error)")
        }
    }
    
    func captureOutput(_ output: AVCaptureOutput, didDrop sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        print("Dropped sample buffer - possible performance issue")
    }
}
