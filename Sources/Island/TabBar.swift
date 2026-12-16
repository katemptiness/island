import SwiftUI

/// One moving lens for the whole rail. Only the selected tab shows its title.
struct TabBar: View {
    @Binding var selection: IslandTab
    let tint: Color
    @ObservedObject private var settings = AppSettings.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovered: IslandTab?

    var body: some View {
        let tabs = settings.visibleTabs
        let index = tabs.firstIndex(of: selection) ?? 0
        HStack(spacing: Theme.Spacing.element) {
            ForEach(tabs) { tab in
                tabButton(tab)
            }
        }
        .background(alignment: .leading) {
            TabLens(tint: tint, highlighted: hovered != nil)
                .frame(width: Theme.Tide.lensWidth, height: 32)
                .keyframeAnimator(initialValue: 0.0, trigger: selection) { lens, pulse in
                    lens.scaleEffect(x: 1 + pulse * 0.14, y: 1 - pulse * 0.045)
                        .brightness(pulse * 0.085)
                } keyframes: { _ in
                    CubicKeyframe(reduceMotion ? 0.0 : 1.0, duration: 0.17)
                    CubicKeyframe(0.0, duration: 0.28)
                }
                .offset(x: CGFloat(index) * (Theme.Tide.iconWidth + Theme.Spacing.element))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 5)
        .frame(height: Theme.Tide.tabHeight)
        .background {
            Capsule().fill(.white.opacity(0.035))
                .overlay(Capsule().strokeBorder(.white.opacity(0.065), lineWidth: 0.7))
        }
    }

    private func tabButton(_ tab: IslandTab) -> some View {
        let selected = tab == selection
        return Button {
            withAnimation(reduceMotion ? nil : Theme.Tide.selection) { selection = tab }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: tab.icon)
                    .font(.system(size: 14, weight: .medium))
                if selected {
                    Text(tab.title)
                        .font(Theme.Font.subheadEmphasized)
                        .fixedSize()
                        .transition(.opacity)
                }
            }
            .foregroundStyle(selected || hovered == tab ? .white : Color.white.opacity(0.61))
            .frame(width: selected ? Theme.Tide.lensWidth : Theme.Tide.iconWidth, height: 40)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(tab.title)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .onHover { inside in
            if inside { hovered = tab }
            else if hovered == tab { hovered = nil }
        }
    }
}

private struct TabLens: View {
    let tint: Color
    let highlighted: Bool
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            material
            Capsule().fill(LinearGradient(colors: [.white.opacity(0.22), .clear,
                                                   .white.opacity(0.07)],
                                           startPoint: .top, endPoint: .bottom))
            Capsule().fill(RadialGradient(colors: [tint.opacity(0.8), .clear],
                                          center: UnitPoint(x: 0.28, y: 1.48),
                                          startRadius: 0, endRadius: 47))
            Capsule().strokeBorder(
                LinearGradient(colors: [.white.opacity(0.86), .white.opacity(0.12),
                                        .white.opacity(0.14), .white.opacity(0.77)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 1)
        }
        .opacity(highlighted ? 0.87 : 0.62)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: highlighted)
    }

    @ViewBuilder private var material: some View {
        // build.sh also supports Command Line Tools with a pre-Tahoe SDK.
        #if canImport(SwiftUI, _version: 7.0)
        if #available(macOS 26, *), !opaque {
            Color.clear.glassEffect(.regular, in: Capsule())
        } else {
            fallback
        }
        #else
        fallback
        #endif
    }

    private var fallback: some View {
        Capsule().fill(LinearGradient(colors: [Color(white: 0.38), Color(white: 0.16),
                                               Color(white: 0.25)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
    }
}
