//
//  TimerView.swift
//  BakerVision
//
//  Created by Sam Smith on 16/09/2025.
//

import SwiftUI

struct TimerView: View {
    @ObservedObject var timerManager: TimerManager
    
    var body: some View {
        VStack(spacing: 20) {
            // Add Timer Button
            Button(action: {
                timerManager.addTimer()
            }) {
                Text("Add Timer")
                    .foregroundColor(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white)
                    .cornerRadius(4)
            }
            .disabled(timerManager.timers.count >= 3)
            
            // Timer List
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(Array(timerManager.timers.enumerated()), id: \.element.id) { index, timer in
                        TimerRowView(
                            timer: timer,
                            index: index,
                            timerManager: timerManager
                        )
                    }
                }
                .padding()
            }
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .padding()
    }
}

struct TimerRowView: View {
    let timer: TimerManager.TimerItem
    let index: Int
    @ObservedObject var timerManager: TimerManager
    
    @State private var hours: String = "00"
    @State private var minutes: String = "00"
    @State private var seconds: String = "00"
    
    var body: some View {
        VStack(spacing: 12) {
            // Time Input Fields
            HStack(spacing: 8) {
                TimeInputField(
                    title: "HH",
                    value: $hours,
                    range: 0...23
                )
                
                Text(":")
                    .foregroundColor(.white)
                    .font(.title2)
                
                TimeInputField(
                    title: "MM",
                    value: $minutes,
                    range: 0...59
                )
                
                Text(":")
                    .foregroundColor(.white)
                    .font(.title2)
                
                TimeInputField(
                    title: "SS",
                    value: $seconds,
                    range: 0...59
                )
            }
            
            // Timer Display
            Text(timer.isRunning ? timer.formattedTime : "00:00:00")
                .font(.system(size: 24, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
                .padding()
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
            
            // Control Buttons
            HStack(spacing: 12) {
                Button(action: {
                    let h = Int(hours) ?? 0
                    let m = Int(minutes) ?? 0
                    let s = Int(seconds) ?? 0
                    timerManager.updateTimer(at: index, hours: h, minutes: m, seconds: s)
                    timerManager.startTimer(at: index)
                }) {
                    Text("Start")
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .cornerRadius(4)
                }
                .disabled(timer.isRunning)
                
                Button(action: {
                    timerManager.stopTimer(at: index)
                }) {
                    Text("Stop")
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .cornerRadius(4)
                }
                .disabled(!timer.isRunning)
                
                Button(action: {
                    timerManager.removeTimer(at: index)
                }) {
                    Text("Remove")
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .cornerRadius(4)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
        .onAppear {
            hours = String(format: "%02d", timer.hours)
            minutes = String(format: "%02d", timer.minutes)
            seconds = String(format: "%02d", timer.seconds)
        }
    }
}

struct TimeInputField: View {
    let title: String
    @Binding var value: String
    let range: ClosedRange<Int>
    
    var body: some View {
        TextField(title, text: $value)
            .textFieldStyle(PlainTextFieldStyle())
            .multilineTextAlignment(.center)
            .font(.system(size: 16, weight: .medium, design: .monospaced))
            .foregroundColor(.white)
            .padding(8)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(6)
            .frame(width: 50)
            .onChange(of: value) { _, newValue in
                // Validate input
                if let intValue = Int(newValue) {
                    if intValue < range.lowerBound {
                        value = String(format: "%02d", range.lowerBound)
                    } else if intValue > range.upperBound {
                        value = String(format: "%02d", range.upperBound)
                    } else {
                        value = String(format: "%02d", intValue)
                    }
                } else if !newValue.isEmpty {
                    value = String(format: "%02d", range.lowerBound)
                }
            }
    }
}

#Preview {
    TimerView(timerManager: TimerManager())
}
