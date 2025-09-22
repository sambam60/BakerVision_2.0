//
//  OptionsView.swift
//  BakerVision
//
//  Created by Sam Smith on 16/09/2025.
//

import SwiftUI
import AVFoundation

struct OptionsView: View {
    @ObservedObject var handTracker: HandTracker
    @State private var cameraIndex = 0
    @State private var availableCameras: [AVCaptureDevice] = []
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Options")
                .font(.title)
                .foregroundColor(.white)
            
            VStack(spacing: 16) {
                // Camera Controls
                VStack(alignment: .leading, spacing: 12) {
                    Text("Camera Settings")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    HStack {
                        Text("Camera:")
                            .foregroundColor(.white)
                        
                        Picker("Camera", selection: $cameraIndex) {
                            ForEach(0..<availableCameras.count, id: \.self) { index in
                                Text("Camera \(index)")
                                    .tag(index)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .foregroundColor(.black)
                        .background(Color.white)
                        .cornerRadius(4)
                    }
                    
                    HStack(spacing: 12) {
                        Button(action: {
                            cycleCamera()
                        }) {
                            Text("Cycle Webcam")
                                .foregroundColor(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.white)
                                .cornerRadius(4)
                        }
                        
                        Button(action: {
                            resetCamera()
                        }) {
                            Text("Reset Webcam")
                                .foregroundColor(.black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.white)
                                .cornerRadius(4)
                        }
                    }
                }
                
                Divider()
                    .background(Color.white)
                
                // Tracking Status
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tracking Status")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    HStack {
                        Text("Status:")
                            .foregroundColor(.white)
                        
                        Text(handTracker.isTracking ? "Active" : "Inactive")
                            .foregroundColor(handTracker.isTracking ? .green : .red)
                            .font(.system(size: 16, weight: .medium))
                    }
                    
                    HStack {
                        Text("Current Gesture:")
                            .foregroundColor(.white)
                        
                        Text(gestureDescription(handTracker.currentGesture))
                            .foregroundColor(.white)
                            .font(.system(size: 16, weight: .medium))
                    }
                }
                
                Divider()
                    .background(Color.white)
                
                // Permissions
                VStack(alignment: .leading, spacing: 12) {
                    Text("Permissions")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    PermissionRow(
                        title: "Camera Access",
                        isGranted: checkCameraPermission()
                    )
                    
                    PermissionRow(
                        title: "Accessibility Access",
                        isGranted: checkAccessibilityPermission()
                    )
                }
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .padding()
        .onAppear {
            loadAvailableCameras()
        }
    }
    
    private func cycleCamera() {
        cameraIndex = (cameraIndex + 1) % max(1, availableCameras.count)
        // Implement camera switching logic
    }
    
    private func resetCamera() {
        cameraIndex = 0
        // Implement camera reset logic
    }
    
    private func loadAvailableCameras() {
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: .unspecified
        )
        availableCameras = discoverySession.devices
    }
    
    private func checkCameraPermission() -> Bool {
        return AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    }
    
    private func checkAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }
    
    private func gestureDescription(_ gesture: HandTracker.HandGesture) -> String {
        switch gesture {
        case .none:
            return "None"
        case .moveMouse:
            return "Mouse Movement"
        case .leftClick:
            return "Left Click"
        case .rightClick:
            return "Right Click"
        case .doubleClick:
            return "Double Click"
        case .scrollUp:
            return "Scroll Up"
        case .scrollDown:
            return "Scroll Down"
        }
    }
}

struct PermissionRow: View {
    let title: String
    let isGranted: Bool
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.white)
            
            Spacer()
            
            Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isGranted ? .green : .red)
        }
    }
}

#Preview {
    OptionsView(handTracker: HandTracker())
}
