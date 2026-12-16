import SwiftUI

/// The panel stays fixed. The surface and the content clip share the same
/// animated outline, including when a swipe changes height mid-expansion.
struct IslandRootView: View {
    @ObservedObject var model: IslandModel
    let glint: EdgeGlint

    var body: some View {
        let shape = IslandShape(progress: model.isExpanded ? 1 : 0,
                                expandedHeight: model.currentExpandedHeight,
                                collapsedSize: model.collapsedSize,
                                expandedWidth: model.expandedSize.width)
        ZStack(alignment: .top) {
            IslandSurface(shape: shape, tint: model.currentTint, glint: glint)
            if model.isExpanded {
                VStack(spacing: Theme.Spacing.afterTabs) {
                    TabBar(selection: $model.selectedTab, tint: model.currentTint)
                        .padding(.top, model.topInset + Theme.Spacing.belowNotch)
                    content
                        .padding(.horizontal, Theme.Spacing.edge)
                        .padding(.bottom, 16)
                    Spacer(minLength: 0)
                }
                .frame(width: model.expandedSize.width, height: model.currentExpandedHeight, alignment: .top)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .clipShape(shape)
        .environment(\.colorScheme, .dark)
    }

    @ViewBuilder
    private var content: some View {
        switch model.selectedTab {
        case .calendar: CalendarView()
        case .weather: WeatherView(model: model.weather)
        case .music: MusicView(model: model.music)
        case .files: FilesView(model: model.shelf)
        }
    }
}
