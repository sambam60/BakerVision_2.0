//
//  ContentView.swift
//  BakerVision
//
//  Created by Sam Smith on 16/09/2025.
//

import SwiftUI
import AVFoundation
import ApplicationServices

struct ContentView: View {
    @StateObject private var handTracker = HandTracker()
    @StateObject private var timerManager = TimerManager()
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HeaderView(handTracker: handTracker)
            
            // Main Content
            if hasRequiredPermissions() {
                // Tab Content
                TabView(selection: $selectedTab) {
                    TutorialView()
                        .tabItem {
                            Image(systemName: "hand.raised")
                            Text("Tutorial")
                        }
                        .tag(0)
                    
                    TimerView(timerManager: timerManager)
                        .tabItem {
                            Image(systemName: "timer")
                            Text("Timers")
                        }
                        .tag(1)
                    
                    OptionsView(handTracker: handTracker)
                        .tabItem {
                            Image(systemName: "gear")
                            Text("Options")
                        }
                        .tag(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Permission Setup Screen
                PermissionSetupView(handTracker: handTracker)
            }
        }
        .frame(minWidth: 1000, minHeight: 600)
        .background(Color.black)
        .onAppear {
            print("ContentView appeared - checking Info.plist...")
            if let cameraUsage = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String {
                print("Camera usage description found: \(cameraUsage)")
            } else {
                print("ERROR: NSCameraUsageDescription not found in Info.plist!")
            }
            
            print("Requesting permissions...")
            handTracker.requestPermissions()
        }
    }
    
    private func hasRequiredPermissions() -> Bool {
        return AVCaptureDevice.authorizationStatus(for: .video) == .authorized && AXIsProcessTrusted()
    }
}

struct PermissionSetupView: View {
    @ObservedObject var handTracker: HandTracker
    
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 80))
                .foregroundColor(.white)
            
            Text("Welcome to BakerVision")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(.white)
            
            Text("BakerVision needs permission to access your camera and control your mouse to enable hand gesture tracking.\n\nClick 'Grant Permissions' to request access automatically.")
                .font(.system(size: 18))
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            VStack(spacing: 20) {
                PermissionRequirement(
                    icon: "camera.fill",
                    title: "Camera Access",
                    description: "Automatically requested - allows hand gesture detection",
                    isGranted: AVCaptureDevice.authorizationStatus(for: .video) == .authorized
                )
                
                PermissionRequirement(
                    icon: "cursorarrow.click",
                    title: "Accessibility Access",
                    description: "Automatically requested - allows mouse control",
                    isGranted: AXIsProcessTrusted()
                )
            }
            .padding(.horizontal, 40)
            
            VStack(spacing: 12) {
                Button(action: {
                    print("Manual permission request triggered")
                    handTracker.requestPermissions()
                }) {
                    Text("Request Permissions")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(8)
                }
                
                Button(action: {
                    print("Testing camera access directly...")
                    let status = AVCaptureDevice.authorizationStatus(for: .video)
                    print("Direct camera status check: \(status.rawValue)")
                    
                    if status == .notDetermined {
                        print("Triggering direct camera permission request...")
                        AVCaptureDevice.requestAccess(for: .video) { granted in
                            DispatchQueue.main.async {
                                print("Direct camera permission result: \(granted)")
                            }
                        }
                    }
                }) {
                    Text("Test Camera Access")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.7))
                        .cornerRadius(6)
                }
            }
            
            Text("If automatic permission requests don't work, you can grant permissions manually in System Preferences > Security & Privacy > Privacy")
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PermissionRequirement: View {
    let icon: String
    let title: String
    let description: String
    let isGranted: Bool
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(.white)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.7))
            }
            
            Spacer()
            
            Image(systemName: isGranted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 20))
                .foregroundColor(isGranted ? .green : .white.opacity(0.5))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.1))
        .cornerRadius(8)
    }
}

struct HeaderView: View {
    @ObservedObject var handTracker: HandTracker
    
    var body: some View {
        HStack {
            Text("BakerVision")
                .font(.custom("Apple Garamond", size: 24))
                .foregroundColor(.white)
                .padding(.leading, 27)
            
            Spacer()
            
            // Permission status indicator
            HStack(spacing: 8) {
                PermissionIndicator(
                    title: "Camera",
                    isGranted: AVCaptureDevice.authorizationStatus(for: .video) == .authorized
                )
                
                PermissionIndicator(
                    title: "Accessibility",
                    isGranted: AXIsProcessTrusted()
                )
                
                // Debug gesture indicator
                if handTracker.isTracking {
                    Text("Gesture: \(gestureDisplayName(handTracker.currentGesture))")
                        .foregroundColor(.white)
                        .font(.system(size: 12))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.3))
                        .cornerRadius(4)
                }
            }
            .padding(.trailing, 16)
            
            Button(action: {
                handTracker.requestPermissions()
            }) {
                Text("Check Permissions")
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.8))
                    .cornerRadius(4)
            }
            .padding(.trailing, 8)
            
            Button(action: {
                handTracker.toggleTracking()
            }) {
                Text(handTracker.isTracking ? "Stop Tracking" : "Start Tracking")
                    .foregroundColor(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .cornerRadius(4)
            }
            .disabled(!canStartTracking())
            .padding(.trailing, 16)
        }
        .padding(.vertical, 8)
        .background(Color.black)
    }
    
    private func canStartTracking() -> Bool {
        return AVCaptureDevice.authorizationStatus(for: .video) == .authorized && AXIsProcessTrusted()
    }
    
    private func gestureDisplayName(_ gesture: HandTracker.HandGesture) -> String {
        switch gesture {
        case .none:
            return "None"
        case .moveMouse:
            return "Move Mouse"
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

struct PermissionIndicator: View {
    let title: String
    let isGranted: Bool
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isGranted ? .green : .red)
                .font(.system(size: 12))
            
            Text(title)
                .foregroundColor(.white)
                .font(.system(size: 12))
        }
    }
}

#Preview {
    ContentView()
}
