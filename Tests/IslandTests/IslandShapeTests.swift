import SwiftUI
import Testing
@testable import Island

struct IslandShapeTests {
    private let panel = CGRect(x: 0, y: 0, width: 480, height: 430)

    private func shape(_ progress: CGFloat, height: CGFloat = 242) -> IslandShape {
        IslandShape(progress: progress, expandedHeight: height,
                    collapsedSize: CGSize(width: 200, height: 32),
                    expandedWidth: Theme.Tide.width)
    }

    @Test func collapsedShapeMatchesCamera() {
        #expect(shape(0).path(in: panel).boundingRect == CGRect(x: 140, y: 0, width: 200, height: 32))
    }

    @Test func shouldersFlareAtTopAndTaperIntoSides() {
        let path = shape(1).path(in: panel)
        #expect(path.boundingRect == CGRect(x: 4, y: 0, width: 472, height: 242))
        #expect(path.contains(CGPoint(x: 28, y: 1)))
        #expect(!path.contains(CGPoint(x: 28, y: 72)))
        #expect(path.contains(CGPoint(x: 52, y: 72)))
        #expect(!path.contains(CGPoint(x: 52, y: 235)))
        #expect(path.contains(CGPoint(x: 240, y: 241)))
    }

    @Test func animationStaysInsidePanelAndCoversTrigger() {
        for tab in IslandTab.allCases {
            for step in 1...21 {
                let surface = shape(CGFloat(step) / 20, height: tab.expandedHeight)
                let path = surface.path(in: panel)
                #expect(panel.contains(path.boundingRect))
                // SwiftUI rounds fractional path coordinates to Float precision.
                #expect(abs(path.boundingRect.midX - panel.midX) < 0.001)
                #expect(abs(path.boundingRect.maxY - surface.height) < 0.001)
                if step >= 20 {
                    for x: CGFloat in [134, 346] {
                        #expect(path.contains(CGPoint(x: x, y: 40)))
                    }
                }
            }
        }
    }
}
