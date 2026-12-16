import SwiftUI
import Testing
@testable import Island

struct EdgeGlintTests {
    @Test func leavingAndReenteringDoesNotPublishAFallbackPoint() {
        let glint = EdgeGlint()
        var updates: [CGPoint?] = []
        let subscription = glint.$position.sink { updates.append($0) }
        defer { subscription.cancel() }

        let bottom = CGPoint(x: 240, y: 338)
        let side = CGPoint(x: 425, y: 160)
        glint.track(bottom)
        glint.track(bottom)
        glint.track(nil)
        glint.track(nil)
        glint.track(side)
        #expect(updates == [nil, bottom, nil, side])
    }

    @Test(arguments: [60, 120])
    func smoothsSparseSamplesAndSettlesAfterReversal(fps: Int) {
        var x = 160.0
        var velocity = 0.0
        let dt = 1.0 / Double(fps)
        // A 20 Hz stream of pointer positions along the bottom edge.
        for target in [190.0, 220, 250, 280, 250, 220, 190] {
            for _ in 0..<(fps / 20) {
                let previous = x
                Theme.Tide.glint.update(value: &x, velocity: &velocity, target: target, deltaTime: dt)
                #expect(abs(x - previous) < 15)
                #expect((160...280).contains(x))
            }
        }
        for _ in 0..<(fps / 5) {
            Theme.Tide.glint.update(value: &x, velocity: &velocity, target: 190, deltaTime: dt)
            #expect(x >= 190 - 0.01)
        }
        #expect(abs(x - 190) < 0.5)
    }
}
