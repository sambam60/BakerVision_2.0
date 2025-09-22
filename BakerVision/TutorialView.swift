//
//  TutorialView.swift
//  BakerVision
//
//  Created by Sam Smith on 16/09/2025.
//

import SwiftUI

struct TutorialView: View {
    @State private var selectedGesture: GestureType = .moveMouse
    
    enum GestureType: String, CaseIterable {
        case moveMouse = "Moving Mouse"
        case leftClick = "Left Click"
        case rightClick = "Right Click"
        case doubleClick = "Double Click"
        case scrollUp = "Scroll Up/Down"
    }
    
    var body: some View {
        HStack(spacing: 0) {
            // Sidebar
            VStack(alignment: .leading, spacing: 8) {
                ForEach(GestureType.allCases, id: \.self) { gesture in
                    Button(action: {
                        selectedGesture = gesture
                    }) {
                        Text(gesture.rawValue)
                            .foregroundColor(selectedGesture == gesture ? .black : .white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(selectedGesture == gesture ? Color.white : Color.clear)
                            .cornerRadius(4)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .frame(width: 200)
            .padding()
            .background(Color.black)
            
            // Content
            VStack(spacing: 20) {
                // Hand image
                Image("Hand")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 200, height: 200)
                
                // Gesture title
                Text(selectedGesture.rawValue)
                    .font(.system(size: 36, weight: .medium))
                    .foregroundColor(.white)
                
                // Steps
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(gestureSteps(for: selectedGesture), id: \.self) { step in
                        HStack(alignment: .top) {
                            Text(step)
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                                .background(Color.black)
                                .cornerRadius(6)
                        }
                    }
                }
                
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
            .background(Color.black)
        }
    }
    
    private func gestureSteps(for gesture: GestureType) -> [String] {
        switch gesture {
        case .moveMouse:
            return [
                "Step 1: Raise only your index finger",
                "Step 2: Move your hand to control the cursor",
                "Step 3: Keep other fingers closed"
            ]
        case .leftClick:
            return [
                "Step 1: Raise thumb and index finger",
                "Step 2: Bring them close together",
                "Step 3: Keep other fingers closed"
            ]
        case .rightClick:
            return [
                "Step 1: Raise index and middle fingers",
                "Step 2: Bring them close together",
                "Step 3: Keep other fingers closed"
            ]
        case .doubleClick:
            return [
                "Step 1: Raise thumb, index, and middle fingers",
                "Step 2: Bring thumb and index close together",
                "Step 3: Keep other fingers closed"
            ]
        case .scrollUp:
            return [
                "Step 1: Scroll Up: Raise only thumb",
                "Step 2: Scroll Down: Raise only pinky",
                "Step 3: Keep other fingers closed"
            ]
        }
    }
}

#Preview {
    TutorialView()
}
