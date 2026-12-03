import Foundation
import CoreMotion
import SwiftUI

@MainActor
public final class MotionManager: ObservableObject {
    public static let shared = MotionManager()
    
    private let motion = CMMotionManager()
    @Published public var roll: Double = 0.0 // Left/Right tilt
    @Published public var pitch: Double = 0.0 // Forward/Backward tilt
    @Published public private(set) var isTracking: Bool = false
    
    private var subscriberCount: Int = 0
    
    private init() {
        // Do not auto-start motion updates on init to prevent battery drain
    }
    
    public func startMotionUpdates() {
        subscriberCount += 1
        guard !isTracking else { return }
        
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 1.0 / 60.0
            motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
                guard let self = self, let data = data else { return }
                // Use gravity vector: robust against upright portrait Euler angle singularities
                let targetRoll = -data.gravity.x * 1.5
                let targetPitch = data.gravity.y
                
                self.roll = self.roll * 0.75 + targetRoll * 0.25
                self.pitch = self.pitch * 0.75 + targetPitch * 0.25
            }
            isTracking = true
        } else if motion.isAccelerometerAvailable {
            motion.accelerometerUpdateInterval = 1.0 / 60.0
            motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
                guard let self = self, let data = data else { return }
                let targetRoll = -data.acceleration.x * 1.4
                let targetPitch = data.acceleration.y
                
                self.roll = self.roll * 0.8 + targetRoll * 0.2
                self.pitch = self.pitch * 0.8 + targetPitch * 0.2
            }
            isTracking = true
        }
    }
    
    public func stopMotionUpdates() {
        subscriberCount = max(0, subscriberCount - 1)
        if subscriberCount == 0 {
            if motion.isDeviceMotionActive {
                motion.stopDeviceMotionUpdates()
            }
            if motion.isAccelerometerActive {
                motion.stopAccelerometerUpdates()
            }
            isTracking = false
            roll = 0.0
            pitch = 0.0
        }
    }
    
    public func forceStop() {
        subscriberCount = 0
        if motion.isDeviceMotionActive {
            motion.stopDeviceMotionUpdates()
        }
        if motion.isAccelerometerActive {
            motion.stopAccelerometerUpdates()
        }
        isTracking = false
        roll = 0.0
        pitch = 0.0
    }
}
