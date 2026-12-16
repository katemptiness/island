import AppKit
import SwiftUI

/// The same two cubic curves as the Tide sketch, mirrored about the camera.
/// The shoulders fit in the panel's transparent margins, even during a spring.
struct IslandShape: Shape {
    var progress: CGFloat
    var expandedHeight: CGFloat
    let collapsedSize: CGSize
    let expandedWidth: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(progress, expandedHeight) }
        set { (progress, expandedHeight) = (newValue.first, newValue.second) }
    }

    var height: CGFloat {
        collapsedSize.height + (expandedHeight - collapsedSize.height) * min(1, max(0, progress))
    }

    func path(in rect: CGRect) -> Path {
        let p = min(1, max(0, progress))
        let width = min(rect.width, collapsedSize.width +
                        (expandedWidth - collapsedSize.width) * min(1, 1.17 * p))
        let h = min(height, rect.height)
        let left = rect.midX - width / 2
        let right = rect.midX + width / 2
        let top = rect.minY
        let bottom = top + h
        let flare = min(Theme.Tide.shoulder * p, (rect.width - width) / 2)
        let radius = min(width / 4, h * 0.45, 9 + 77 * p)
        let shoulder = min(71 * p, h - radius)

        var path = Path()
        path.move(to: CGPoint(x: left - flare, y: top))
        path.addCurve(to: CGPoint(x: left, y: top + shoulder),
                      control1: CGPoint(x: left - flare * 0.18, y: top),
                      control2: CGPoint(x: left, y: top + shoulder * 0.28))
        path.addLine(to: CGPoint(x: left, y: bottom - radius))
        path.addCurve(to: CGPoint(x: rect.midX, y: bottom),
                      control1: CGPoint(x: left, y: bottom - 7 * p),
                      control2: CGPoint(x: left + radius * 0.35, y: bottom))
        path.addCurve(to: CGPoint(x: right, y: bottom - radius),
                      control1: CGPoint(x: right - radius * 0.35, y: bottom),
                      control2: CGPoint(x: right, y: bottom - 7 * p))
        path.addLine(to: CGPoint(x: right, y: top + shoulder))
        path.addCurve(to: CGPoint(x: right + flare, y: top),
                      control1: CGPoint(x: right, y: top + shoulder * 0.28),
                      control2: CGPoint(x: right + flare * 0.18, y: top))
        path.closeSubpath()
        return path
    }
}

/// Behind-window blending lets the bottom edge pick up the actual desktop.
/// AppKit needs its own material mask, independent of SwiftUI's content clip.
private struct DesktopBlur: NSViewRepresentable, Equatable {
    let size: CGSize
    let outline: Path

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.appearance = NSAppearance(named: .darkAqua)
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        let path = outline.cgPath
        view.maskImage = NSImage(size: size, flipped: true) { _ in
            guard let cg = NSGraphicsContext.current?.cgContext else { return false }
            cg.addPath(path)
            cg.setFillColor(NSColor.black.cgColor)
            cg.fillPath()
            return true
        }
    }
}

/// Only the moving light subscribes to pointer updates. The backdrop, the
/// outline and both blurred strokes stay put as the cursor moves.
final class EdgeGlint: ObservableObject {
    @Published private(set) var position: CGPoint?

    func track(_ point: CGPoint?) {
        guard point != position else { return }
        position = point
    }
}

private struct MovingGlint: View {
    @ObservedObject var glint: EdgeGlint

    var body: some View {
        ZStack {
            if let point = glint.position {
                GlintLight()
                    .position(point)
                    .animation(.spring(Theme.Tide.glint), value: point)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // On exit fade the outgoing light in place. A new light starts at
        // the point of entry, even if the island stayed pinned open.
        .animation(.easeOut(duration: 0.13), value: glint.position != nil)
    }
}

private struct GlintLight: View {
    var body: some View {
        RadialGradient(colors: [.white.opacity(0.83), .clear],
                       center: .center, startRadius: 0, endRadius: 120)
            .frame(width: 240, height: 240)
    }
}

struct IslandSurface: View, Animatable {
    var shape: IslandShape
    let tint: Color
    let glint: EdgeGlint
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var animatableData: IslandShape.AnimatableData {
        get { shape.animatableData }
        set { shape.animatableData = newValue }
    }

    var body: some View {
        GeometryReader { proxy in
            if shape.progress > 0 {
                let size = proxy.size
                let path = shape.path(in: CGRect(origin: .zero, size: size))
                let h = shape.height
                ZStack(alignment: .top) {
                    if !opaque {
                        DesktopBlur(size: size, outline: path).equatable()
                            .allowsHitTesting(false)
                    }
                    shading
                        .frame(height: h)
                    edge(path: path, size: size)
                        .mask(alignment: .top) {
                            LinearGradient(colors: [.clear, .white.opacity(0.52), .white],
                                           startPoint: .top, endPoint: .bottom)
                                .frame(height: h - shape.collapsedSize.height)
                                .padding(.top, shape.collapsedSize.height)
                        }
                }
                .opacity(min(1, shape.progress * 5))
                .transition(.identity)
                .accessibilityHidden(true)
            }
        }
    }

    private var shading: some View {
        let blackEnd = min(1, shape.collapsedSize.height / shape.height)
        return ZStack {
            if opaque { Color(white: 0.11) }
            LinearGradient(stops: [
                .init(color: .black, location: blackEnd),
                .init(color: .black.opacity(0.88), location: max(blackEnd, 0.27)),
                .init(color: .black.opacity(0.47), location: max(blackEnd, 0.63)),
                .init(color: .black.opacity(0.18), location: 1)
            ], startPoint: .top, endPoint: .bottom)
            EllipticalGradient(colors: [tint.opacity(0.70), .clear],
                               center: UnitPoint(x: 0.25, y: 0.81), endRadiusFraction: 0.6)
            // The camera and both shoulders must merge into the bezel.
            LinearGradient(colors: [.black, .clear],
                           startPoint: UnitPoint(x: 0.5, y: blackEnd),
                           endPoint: UnitPoint(x: 0.5, y: max(blackEnd, 0.5)))
        }
    }

    private func edge(path: Path, size: CGSize) -> some View {
        let reflection = LinearGradient(
            colors: [.clear, .white.opacity(0.7), .white.opacity(0.16),
                     .white.opacity(0.08), .white.opacity(0.55), .clear],
            startPoint: .topLeading, endPoint: UnitPoint(x: 1, y: 0.65))
        return ZStack {
            path.stroke(reflection, lineWidth: 10).blur(radius: 6).opacity(0.5)
            path.stroke(reflection, lineWidth: 2)
            Group {
                if reduceMotion {
                    GlintLight().position(x: size.width / 2 - 152, y: shape.height - 28)
                } else {
                    MovingGlint(glint: glint)
                }
            }
            .mask {
                ZStack {
                    path.stroke(.white, lineWidth: 4).blur(radius: 3)
                    path.stroke(.white, lineWidth: 2)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
