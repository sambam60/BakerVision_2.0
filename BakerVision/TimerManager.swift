//
//  TimerManager.swift
//  BakerVision
//
//  Created by Sam Smith on 16/09/2025.
//

import SwiftUI
import Combine
import AVFoundation

class TimerManager: ObservableObject {
    @Published var timers: [TimerItem] = []
    private var audioPlayer: AVAudioPlayer?
    
    struct TimerItem: Identifiable {
        let id = UUID()
        var hours: Int = 0
        var minutes: Int = 0
        var seconds: Int = 0
        var isRunning: Bool = false
        var remainingTime: TimeInterval = 0
        var endTime: Date?
        
        var totalSeconds: Int {
            return hours * 3600 + minutes * 60 + seconds
        }
        
        var formattedTime: String {
            let remainingHours = Int(remainingTime) / 3600
            let remainingMinutes = (Int(remainingTime) % 3600) / 60
            let remainingSeconds = Int(remainingTime) % 60
            
            return String(format: "%02d:%02d:%02d", remainingHours, remainingMinutes, remainingSeconds)
        }
    }
    
    init() {
        setupAudio()
    }
    
    private func setupAudio() {
        // Load timer completion sound
        guard let soundURL = Bundle.main.url(forResource: "jbl_begin", withExtension: "caf") else {
            print("Timer sound file not found")
            return
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: soundURL)
            audioPlayer?.prepareToPlay()
        } catch {
            print("Failed to setup audio player: \(error)")
        }
    }
    
    func addTimer() {
        guard timers.count < 3 else { return }
        
        let newTimer = TimerItem()
        timers.append(newTimer)
    }
    
    func removeTimer(at index: Int) {
        guard index < timers.count else { return }
        
        stopTimer(at: index)
        timers.remove(at: index)
    }
    
    func startTimer(at index: Int) {
        guard index < timers.count else { return }
        
        let timer = timers[index]
        guard timer.totalSeconds > 0 else { return }
        
        timers[index].isRunning = true
        timers[index].remainingTime = TimeInterval(timer.totalSeconds)
        timers[index].endTime = Date().addingTimeInterval(TimeInterval(timer.totalSeconds))
        
        startTimerCountdown(at: index)
    }
    
    func stopTimer(at index: Int) {
        guard index < timers.count else { return }
        
        timers[index].isRunning = false
        timers[index].remainingTime = 0
        timers[index].endTime = nil
    }
    
    private func startTimerCountdown(at index: Int) {
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self,
                  index < self.timers.count,
                  self.timers[index].isRunning else {
                timer.invalidate()
                return
            }
            
            let currentTime = Date()
            if let endTime = self.timers[index].endTime {
                let remaining = endTime.timeIntervalSince(currentTime)
                
                if remaining <= 0 {
                    // Timer completed
                    self.timers[index].isRunning = false
                    self.timers[index].remainingTime = 0
                    self.timers[index].endTime = nil
                    self.playTimerCompletionSound()
                    timer.invalidate()
                } else {
                    self.timers[index].remainingTime = remaining
                }
            }
        }
    }
    
    private func playTimerCompletionSound() {
        audioPlayer?.play()
    }
    
    func updateTimer(at index: Int, hours: Int, minutes: Int, seconds: Int) {
        guard index < timers.count else { return }
        
        timers[index].hours = max(0, min(23, hours))
        timers[index].minutes = max(0, min(59, minutes))
        timers[index].seconds = max(0, min(59, seconds))
    }
}
