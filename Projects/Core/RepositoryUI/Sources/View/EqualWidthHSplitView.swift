import AppKit
import SwiftUI

public struct EqualWidthHSplitView<Leading: View, Center: View, Trailing: View>: NSViewRepresentable
{
	private var showsTrailing = true
	private let leading: Leading
	private let center: Center?
	private let trailing: Trailing
	private let proportions: [CGFloat]
	private let minimumWidths: [CGFloat]

	public init(
		proportions: [CGFloat] = [1, 1, 1],
		minimumWidths: [CGFloat] = [180, 260, 200],
		@ViewBuilder leading: () -> Leading,
		@ViewBuilder center: () -> Center,
		@ViewBuilder trailing: () -> Trailing
	) {
		self.leading = leading()
		self.center = center()
		self.trailing = trailing()
		self.proportions = proportions
		self.minimumWidths = minimumWidths
	}

	public init(
		proportions: [CGFloat] = [1, 1],
		minimumWidths: [CGFloat] = [220, 300],
		@ViewBuilder leading: () -> Leading,
		@ViewBuilder trailing: () -> Trailing
	) where Center == EmptyView {
		self.leading = leading()
		self.center = nil
		self.trailing = trailing()
		self.proportions = proportions
		self.minimumWidths = minimumWidths
	}

	public func adaptiveInspector() -> some View {
		AdaptiveInspector(split: self)
	}

	private struct AdaptiveInspector: View {
		let split: EqualWidthHSplitView
		@State private var isCompact = false
		@State private var showsInspector = true
		@State private var presentsInspector = false

		var body: some View {
			let visible = !isCompact && showsInspector
			let minimumWidth = split.normalizedMinimumWidths.reduce(0, +) + 2
			split.withInspector(visible)
				.onGeometryChange(for: Bool.self) { geometry in
					geometry.size.width < minimumWidth
				} action: { compact in
					isCompact = compact
					presentsInspector = false
				}
				.toolbar {
					ToolbarItem(placement: .primaryAction) {
						Button(visible ? "Hide Inspector" : "Show Inspector", systemImage: "sidebar.right") {
							if isCompact { presentsInspector.toggle() } else { showsInspector.toggle() }
						}
						.help(visible ? "Hide Inspector" : "Show Inspector")
						.popover(isPresented: $presentsInspector) {
							split.trailing.frame(width: 320, height: 380)
						}
					}
				}
		}
	}

	private func withInspector(_ visible: Bool) -> Self {
		var copy = self
		copy.showsTrailing = center == nil || visible
		return copy
	}

	public func makeCoordinator() -> Coordinator {
		Coordinator()
	}

	public func makeNSView(context: Context) -> ProportionalSplitView {
		let splitView = ProportionalSplitView()
		splitView.isVertical = true
		splitView.dividerStyle = .thin
		splitView.proportions = normalizedProportions
		splitView.minimumWidths = normalizedMinimumWidths
		splitView.delegate = context.coordinator

		let leadingView = hostingView(rootView: leading)
		let centerView = center.map { hostingView(rootView: $0) }
		let trailingView = hostingView(rootView: trailing)
		context.coordinator.leadingView = leadingView
		context.coordinator.centerView = centerView
		context.coordinator.trailingView = trailingView

		splitView.addSubview(leadingView)
		if let centerView { splitView.addSubview(centerView) }
		if showsTrailing { splitView.addSubview(trailingView) }
		return splitView
	}

	public func updateNSView(_ splitView: ProportionalSplitView, context: Context) {
		context.coordinator.leadingView?.rootView = SplitPaneRootView(content: leading)
		if let center { context.coordinator.centerView?.rootView = SplitPaneRootView(content: center) }
		context.coordinator.trailingView?.rootView = SplitPaneRootView(content: trailing)
		splitView.proportions = normalizedProportions
		splitView.minimumWidths = normalizedMinimumWidths
		if let trailingView = context.coordinator.trailingView,
			showsTrailing != (trailingView.superview != nil)
		{
			if showsTrailing {
				splitView.addSubview(trailingView)
			} else {
				trailingView.removeFromSuperview()
			}
			splitView.resetDistribution()
		}
	}

	private var normalizedProportions: [CGFloat] {
		guard proportions.count == (center == nil ? 2 : 3), proportions.allSatisfy({ $0 > 0 }) else {
			return center == nil ? [1, 1] : [1, 1, 1]
		}
		return showsTrailing ? proportions : Array(proportions.prefix(2))
	}

	private var normalizedMinimumWidths: [CGFloat] {
		guard minimumWidths.count == (center == nil ? 2 : 3), minimumWidths.allSatisfy({ $0 >= 0 })
		else {
			return center == nil ? [220, 300] : [180, 260, 200]
		}
		return showsTrailing ? minimumWidths : Array(minimumWidths.prefix(2))
	}

	private func hostingView<Content: View>(
		rootView: Content
	) -> NSHostingView<SplitPaneRootView<Content>> {
		let view = NSHostingView(rootView: SplitPaneRootView(content: rootView))
		view.setContentHuggingPriority(.defaultLow, for: .horizontal)
		view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
		return view
	}

	public final class Coordinator: NSObject, NSSplitViewDelegate {
		var leadingView: NSHostingView<SplitPaneRootView<Leading>>?
		var centerView: NSHostingView<SplitPaneRootView<Center>>?
		var trailingView: NSHostingView<SplitPaneRootView<Trailing>>?

		public func splitView(_ splitView: NSSplitView, canCollapseSubview subview: NSView) -> Bool {
			false
		}

		public func splitView(
			_ splitView: NSSplitView,
			shouldCollapseSubview subview: NSView,
			forDoubleClickOnDividerAt dividerIndex: Int
		) -> Bool {
			false
		}

		public func splitView(
			_ splitView: NSSplitView,
			constrainMinCoordinate proposedMinimumPosition: CGFloat,
			ofSubviewAt dividerIndex: Int
		) -> CGFloat {
			guard let splitView = splitView as? ProportionalSplitView else {
				return proposedMinimumPosition
			}
			return splitView.minimumPosition(ofDividerAt: dividerIndex)
		}

		public func splitView(
			_ splitView: NSSplitView,
			constrainMaxCoordinate proposedMaximumPosition: CGFloat,
			ofSubviewAt dividerIndex: Int
		) -> CGFloat {
			guard let splitView = splitView as? ProportionalSplitView else {
				return proposedMaximumPosition
			}
			return splitView.maximumPosition(ofDividerAt: dividerIndex)
		}
	}
}
