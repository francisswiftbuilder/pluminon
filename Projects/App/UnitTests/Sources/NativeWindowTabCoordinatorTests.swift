import AppKit
import DomainRepositoryTabsInterface
import SwiftUI
import Testing

@testable import Pluminon

@Suite(.serialized)
@MainActor
struct NativeWindowTabCoordinatorTests {
	private let minimumWindowSize = NSSize(width: 760, height: 520)

	private struct CoordinatorProbe: View {
		@Environment(\.windowTabCoordinator) private var coordinator
		let didResolve: @MainActor ((any RepositoryWindowTabCoordinating)?) -> Void

		var body: some View {
			Color.clear.onAppear { didResolve(coordinator) }
		}
	}

	@Test
	func testClosingWindowWithExistingControllerPreservesSavedRepository() {
		let repository = makeRepository()
		let store = SavedRepositoryStoreSpy(repositories: [repository])
		let viewModel = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		let coordinator = makeCoordinator(viewModel: viewModel)
		let window = makeWindow()
		let existingController = NSWindowController(window: window)
		window.windowController = existingController
		coordinator.register(window, repositoryID: repository.id)

		#expect(window.windowController === existingController)
		window.close()

		#expect(store.removedRepositoryIDs.isEmpty)
		#expect(viewModel.tabs.map(\.id) == [repository.id])
	}

	@Test
	func testClosingAllWindowsPreservesRepositoriesForTheNextLaunch() {
		let first = makeRepository(position: 0)
		let second = makeRepository(position: 1)
		let store = SavedRepositoryStoreSpy(repositories: [first, second])
		let coordinator = makeCoordinator(
			viewModel: makeRepositoryTabsViewModel(savedRepositoryStore: store)
		)
		let firstWindow = makeWindow()
		let secondWindow = makeWindow()
		coordinator.register(firstWindow, repositoryID: first.id)
		coordinator.register(secondWindow, repositoryID: second.id)

		firstWindow.close()
		secondWindow.close()

		let restored = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		#expect(restored.tabs.map(\.id) == [first.id, second.id])
		#expect(store.removedRepositoryIDs.isEmpty)
	}

	@Test
	func testClosingLastWindowAllowsRestorationInTheSameProcess() throws {
		let first = makeRepository(position: 0, isSelected: false)
		let selected = makeRepository(position: 1)
		let store = SavedRepositoryStoreSpy(repositories: [first, selected])
		let viewModel = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		let initial = try #require(viewModel.requestWindowRestoration(currentRepositoryID: nil))
		let coordinator = makeCoordinator(viewModel: viewModel)
		let firstWindow = makeWindow()
		let secondWindow = makeWindow()
		coordinator.register(firstWindow, repositoryID: first.id)
		coordinator.register(secondWindow, repositoryID: selected.id)

		firstWindow.close()
		#expect(viewModel.requestWindowRestoration(currentRepositoryID: nil) == nil)
		secondWindow.close()

		#expect(viewModel.requestWindowRestoration(currentRepositoryID: nil) == initial)
		#expect(store.repositories.map(\.id) == [first.id, selected.id])
	}

	@Test
	func testClosingAnEmptyLastWindowAllowsSavedRepositoriesToRestore() {
		let repository = makeRepository()
		let viewModel = makeRepositoryTabsViewModel(
			savedRepositoryStore: SavedRepositoryStoreSpy(repositories: [repository]))
		_ = viewModel.requestWindowRestoration(currentRepositoryID: nil)
		let coordinator = makeCoordinator(viewModel: viewModel)
		let window = makeWindow()
		coordinator.register(window, repositoryID: nil)

		window.close()

		#expect(
			viewModel.requestWindowRestoration(currentRepositoryID: nil)?.primaryRepositoryID
				== repository.id)
	}

	@Test
	func testTerminationPreservesRepositoriesAndSelection() {
		let first = makeRepository(position: 0)
		let second = makeRepository(position: 1)
		let store = SavedRepositoryStoreSpy(repositories: [first, second])
		let viewModel = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		let coordinator = makeCoordinator(viewModel: viewModel)
		let firstWindow = makeWindow()
		let secondWindow = makeWindow()
		coordinator.register(firstWindow, repositoryID: first.id)
		coordinator.register(secondWindow, repositoryID: second.id)
		viewModel.didSelectTab(first.id)
		coordinator.prepareForTermination()

		firstWindow.close()
		secondWindow.close()

		let restored = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		#expect(restored.tabs.map(\.id) == [first.id, second.id])
		#expect(restored.selectedTabID == first.id)
		#expect(store.removedRepositoryIDs.isEmpty)
	}

	@Test
	func testClosingDuplicateWindowsPreservesSavedRepository() {
		let repository = makeRepository()
		let store = SavedRepositoryStoreSpy(repositories: [repository])
		let coordinator = makeCoordinator(
			viewModel: makeRepositoryTabsViewModel(savedRepositoryStore: store)
		)
		let firstWindow = makeWindow()
		let secondWindow = makeWindow()
		coordinator.register(firstWindow, repositoryID: repository.id)
		coordinator.register(secondWindow, repositoryID: repository.id)

		firstWindow.close()

		#expect(store.removedRepositoryIDs.isEmpty)
		#expect(store.repositories.map(\.id) == [repository.id])

		secondWindow.close()

		#expect(store.removedRepositoryIDs.isEmpty)
		#expect(store.repositories.map(\.id) == [repository.id])
	}

	@Test
	func testNativeWindowSelectionPersistsRepository() {
		let first = makeRepository(position: 0)
		let second = makeRepository(position: 1)
		let store = SavedRepositoryStoreSpy(repositories: [first, second])
		let viewModel = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		let coordinator = makeCoordinator(viewModel: viewModel)
		let firstWindow = makeWindow()
		let secondWindow = makeWindow()
		defer {
			coordinator.prepareForTermination()
			firstWindow.close()
			secondWindow.close()
		}
		coordinator.register(firstWindow, repositoryID: first.id)
		coordinator.register(secondWindow, repositoryID: second.id)

		NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: firstWindow)

		#expect(viewModel.selectedTabID == first.id)
		#expect(store.selectedRepositoryID == first.id)
	}

	@Test
	func testRestorationWaitsForPrimaryWindowAndPreservesSelectedRepository() throws {
		let first = makeRepository(position: 0, isSelected: false)
		let selected = makeRepository(position: 1)
		let last = makeRepository(position: 2, isSelected: false)
		let store = SavedRepositoryStoreSpy(repositories: [first, selected, last])
		let viewModel = makeRepositoryTabsViewModel(savedRepositoryStore: store)
		let coordinator = makeCoordinator(viewModel: viewModel)
		let existingWindows = Set(NSApp.windows.map(ObjectIdentifier.init))
		defer { closeWindows(openedAfter: existingWindows, using: coordinator) }
		let primaryWindow = makeWindow()
		let restoration = try #require(viewModel.requestWindowRestoration(currentRepositoryID: nil))

		coordinator.restoreRepositoryWindows(restoration)
		coordinator.register(primaryWindow, repositoryID: selected.id)

		#expect(primaryWindow.tabGroup?.windows.count == 3)
		#expect(primaryWindow.tabGroup?.selectedWindow === primaryWindow)
		#expect(viewModel.selectedTabID == selected.id)
		#expect(store.selectionRequestIDs.isEmpty)
	}

	@Test
	func restoredBackgroundTabsLoadWhenSelected() async throws {
		let primary = makeRepository(position: 0)
		let background = makeRepository(position: 1, isSelected: false)
		let model = makeRepositoryTabsViewModel(
			savedRepositoryStore: SavedRepositoryStoreSpy(repositories: [primary, background]))
		let account = AppDIContainer.makeGitAccountViewModel()
		let makeRootView: NativeWindowTabCoordinator.RootViewFactory = { id in
			AnyView(
				RepositoryTabsView(
					viewModel: model, accountViewModel: account,
					windowViewModel: RepositoryWindowViewModel(), repositoryID: id))
		}
		let coordinator = NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: model.didSelectTab,
				didCloseRepository: model.didCloseRepositoryWindow,
				didCloseLastWindow: model.didCloseLastRepositoryWindow),
			makeRootView: makeRootView)
		let existingWindows = Set(NSApp.windows.map(ObjectIdentifier.init))
		defer { closeWindows(openedAfter: existingWindows, using: coordinator) }
		let window = makeWindow()
		let rootView = makeRootView(.constant(primary.id)).environment(
			\.windowTabCoordinator, coordinator)
		window.contentViewController = NSHostingController(rootView: rootView)
		#expect(window.frame.width >= minimumWindowSize.width)
		coordinator.register(window, repositoryID: primary.id)
		window.makeKeyAndOrderFront(nil)
		try await waitForLayout(in: try #require(window.contentView))

		#expect(window.tabGroup?.windows.count == 2)
		#expect(model.tab(id: primary.id)?.hasLoadedContent == true)
		#expect(model.tab(id: background.id)?.hasLoadedContent == false)
		#expect(model.tab(id: background.id)?.workspace.viewModel.isLoading == false)
		#expect(model.tab(id: background.id)?.workspace.viewModel.isLoadingContent == true)

		#expect(coordinator.focusRepositoryIfOpen(background.id))
		#expect(model.tab(id: background.id)?.hasLoadedContent == true)

		model.didRequestRemoveRepository(background.id)
		coordinator.closeRepositoryWindows(background.id)
		#expect(window.tabGroup?.windows == [window])
		#expect(model.tabs.map(\.id) == [primary.id])
	}

	@Test
	func testSingleTabShowsTheTabBarAndCanOpenAnEmptyTab() throws {
		let repository = makeRepository()
		let coordinator = makeCoordinator(
			viewModel: makeRepositoryTabsViewModel(
				savedRepositoryStore: SavedRepositoryStoreSpy(repositories: [repository])
			)
		)
		let existingWindows = Set(NSApp.windows.map(ObjectIdentifier.init))
		defer { closeWindows(openedAfter: existingWindows, using: coordinator) }
		let window = makeWindow()
		coordinator.register(window, repositoryID: repository.id)
		window.makeKeyAndOrderFront(nil)
		let group = try #require(window.tabGroup)

		#expect(group.isTabBarVisible)
		#expect(group.windows == [window])

		let controller = try #require(window.windowController as? RepositoryWindowController)
		controller.newWindowForTab(nil)

		#expect(group.windows.count == 2)
		let newTab = try #require(group.selectedWindow)
		try #require(newTab !== window)
		newTab.close()

		#expect(window.tabGroup?.windows == [window])
		#expect(window.tabGroup?.isTabBarVisible == true)
	}

	@Test
	func testRepositoryBrowserKeepsTheRepositoryWindowChrome() async throws {
		let existingWindows = Set(NSApp.windows.map(ObjectIdentifier.init))
		let repository = makeRepository()
		let viewModel = makeRepositoryTabsViewModel(
			savedRepositoryStore: SavedRepositoryStoreSpy(repositories: [repository]))
		let account = AppDIContainer.makeGitAccountViewModel()
		let makeRootView: NativeWindowTabCoordinator.RootViewFactory = { repositoryID in
			AnyView(
				RepositoryTabsView(
					viewModel: viewModel, accountViewModel: account,
					windowViewModel: RepositoryWindowViewModel(), repositoryID: repositoryID))
		}
		let coordinator = NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: { viewModel.didSelectTab($0) },
				didCloseRepository: { _ in }, didCloseLastWindow: {}),
			makeRootView: makeRootView)
		defer { closeWindows(openedAfter: existingWindows, using: coordinator) }
		let window = makeWindow()
		window.styleMask.insert(.fullSizeContentView)
		window.toolbarStyle = .unified
		let repositoryRoot = makeRootView(.constant(repository.id))
			.environment(\.windowTabCoordinator, coordinator)
		let hostingController = NSHostingController(rootView: repositoryRoot)
		hostingController.sizingOptions = []
		window.contentViewController = hostingController
		#expect(window.frame.width >= minimumWindowSize.width)
		coordinator.register(window, repositoryID: repository.id)
		window.makeKeyAndOrderFront(nil)
		let content = try #require(window.contentView)
		try await waitForLayout(in: content)
		let repositorySidebar = try #require(sidebar(in: content))
		let repositorySidebarWidth = try #require(repositorySidebar.enclosingScrollView).frame.width
		let repositoryToolbarLabels = try #require(window.toolbar).items.map(\.label)
			.filter { !$0.isEmpty }
		let gitActionLabels = ["New Branch", "Refresh", "Fetch", "Pull", "Push"]
		let inspectorLabel = try #require(repositoryToolbarLabels.last)
		#expect(["Show Inspector", "Hide Inspector"].contains(inspectorLabel))

		let controller = try #require(window.windowController as? RepositoryWindowController)
		controller.newWindowForTab(nil)

		let group = try #require(window.tabGroup)
		let browser = try #require(group.selectedWindow)
		try #require(browser !== window)
		#expect(group.windows.count == 2)
		#expect(group.isTabBarVisible)
		#expect(window.styleMask.contains(.fullSizeContentView))
		#expect(browser.styleMask.contains(.fullSizeContentView))
		#expect(browser.toolbarStyle == window.toolbarStyle)
		let browserContent = try #require(browser.contentView)
		try await waitForLayout(in: browserContent)
		#expect(browser.frame.size == window.frame.size)
		let browserSidebar = try #require(sidebar(in: browserContent))
		#expect(browserSidebar.numberOfRows == 2)
		#expect(browserSidebar.enclosingScrollView?.frame.width == repositorySidebarWidth)
		let browserToolbarLabels = try #require(browser.toolbar).items.map(\.label)
			.filter { !$0.isEmpty }
		#expect(browserToolbarLabels.suffix(gitActionLabels.count).elementsEqual(gitActionLabels))
		#expect(browserToolbarLabels + [inspectorLabel] == repositoryToolbarLabels)
		#expect(browserSidebar.selectedRow == 1)

		browser.setContentSize(NSSize(width: 760, height: 520))
		try await waitForLayout(in: browserContent)
		#expect(browserContent.bounds.width == 760)
		#expect(browserSidebar.isHiddenOrHasHiddenAncestor)
		let narrowSearch = try #require(repositorySearchField(in: browserContent))
		#expect(browser.contentLayoutRect.contains(narrowSearch.convert(narrowSearch.bounds, to: nil)))

		browser.setContentSize(NSSize(width: 1_180, height: 520))
		try await waitForLayout(in: browserContent)
		#expect(browserContent.bounds.width == 1_180)
		#expect(!browserSidebar.isHiddenOrHasHiddenAncestor)
		#expect(browserSidebar.selectedRow == 1)
		#expect(browserSidebar.enclosingScrollView?.frame.width == repositorySidebarWidth)
		let searchField = try #require(repositorySearchField(in: browserContent))
		let searchBounds = searchField.convert(searchField.bounds, to: nil)
		let sidebarBounds = browserSidebar.convert(browserSidebar.bounds, to: nil)
		#expect(searchBounds.minX >= sidebarBounds.maxX)
		#expect(searchBounds.maxY <= browser.contentLayoutRect.maxY)

		browserSidebar.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
		try await waitForLayout(in: browserContent)
		#expect(repositorySearchField(in: browserContent) == nil)
		#expect(browserSidebar.isDescendant(of: browserContent))
		#expect(browserSidebar.enclosingScrollView?.frame.width == repositorySidebarWidth)
		#expect(browserSidebar.selectedRow == 0)

		browserSidebar.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
		try await waitForLayout(in: browserContent)
		#expect(repositorySearchField(in: browserContent) != nil)
		#expect(browserSidebar.selectedRow == 1)
		#expect(group.selectedWindow === browser)

		coordinator.register(browser, repositoryID: UUID())
		#expect(browser.styleMask.contains(.fullSizeContentView))
		#expect(browser.toolbarStyle == window.toolbarStyle)
		#expect(browser.tabGroup === group)
	}

	private func waitForLayout(in view: NSView) async throws {
		for _ in 0..<10 {
			view.layoutSubtreeIfNeeded()
			try await Task.sleep(for: .milliseconds(20))
		}
	}

	private func sidebar(in view: NSView) -> NSOutlineView? {
		if let outline = view as? NSOutlineView { return outline }
		return view.subviews.lazy.compactMap { sidebar(in: $0) }.first
	}

	private func repositorySearchField(in view: NSView) -> NSTextField? {
		if let field = view as? NSTextField,
			field.placeholderString == "Search or enter repository URL"
		{
			return field
		}
		return view.subviews.lazy.compactMap { repositorySearchField(in: $0) }.first
	}

	@Test
	func testOpeningExistingRepositoryFocusesItsWindowWithoutCreatingDuplicate() {
		let repository = makeRepository()
		let coordinator = makeCoordinator(
			viewModel: makeRepositoryTabsViewModel(
				savedRepositoryStore: SavedRepositoryStoreSpy(repositories: [repository])
			)
		)
		let window = makeWindow()
		defer {
			coordinator.prepareForTermination()
			window.close()
		}
		coordinator.register(window, repositoryID: repository.id)
		let windowCount = NSApp.windows.count

		coordinator.openNewTab(repositoryID: repository.id, from: window)

		#expect(NSApp.windows.count == windowCount)
	}

	@Test
	func testNewWindowReceivesCoordinatorAndCanOpenAnotherTabWithoutAnAnchor() async throws {
		var receivedCoordinator: (any RepositoryWindowTabCoordinating)?
		let coordinator = NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: { _ in }, didCloseRepository: { _ in }, didCloseLastWindow: {}),
			makeRootView: { _ in
				AnyView(
					CoordinatorProbe { coordinator in
						receivedCoordinator = coordinator
					}
				)
			}
		)
		let existingWindows = Set(NSApp.windows.map(ObjectIdentifier.init))
		defer { closeWindows(openedAfter: existingWindows, using: coordinator) }

		coordinator.openNewTab(repositoryID: UUID(), from: nil)
		let clock = ContinuousClock()
		let deadline = clock.now.advanced(by: .seconds(3))
		while receivedCoordinator == nil, clock.now < deadline {
			try await Task.sleep(for: .milliseconds(10))
		}
		let injectedCoordinator = try #require(receivedCoordinator)

		#expect(injectedCoordinator === coordinator)
		injectedCoordinator.openNewTab(repositoryID: UUID(), from: nil)
		let openedWindows = NSApp.windows.filter { !existingWindows.contains(ObjectIdentifier($0)) }
		#expect(openedWindows.count == 2)
	}

	@Test
	func testMovingAnUpdatedHostingViewRetainsItsCurrentRepository() async throws {
		let initialID = UUID()
		let updatedID = UUID()
		var selectedIDs: [UUID] = []
		let coordinator = NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: { selectedIDs.append($0) }, didCloseRepository: { _ in },
				didCloseLastWindow: {}),
			makeRootView: { _ in AnyView(EmptyView()) })
		let window = makeWindow()
		let controller = NSHostingController(
			rootView: NativeWindowTabConfigurator(repositoryID: initialID)
				.environment(\.windowTabCoordinator, coordinator))
		window.contentViewController = controller
		#expect(window.frame.width >= minimumWindowSize.width)
		defer {
			coordinator.prepareForTermination()
			window.close()
		}
		try await Task.sleep(for: .milliseconds(30))
		controller.rootView = NativeWindowTabConfigurator(repositoryID: updatedID)
			.environment(\.windowTabCoordinator, coordinator)
		controller.view.layoutSubtreeIfNeeded()
		try await Task.sleep(for: .milliseconds(30))
		let observationView = try #require(findObservationView(in: controller.view))

		observationView.viewDidMoveToWindow()
		try await Task.sleep(for: .milliseconds(30))
		NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)

		#expect(selectedIDs.last == updatedID)
	}

	private func findObservationView(in view: NSView) -> WindowObservationView? {
		if let view = view as? WindowObservationView { return view }
		return view.subviews.lazy.compactMap { findObservationView(in: $0) }.first
	}

	@Test
	func testDelayedRegistrationDoesNotReactivateClosedWindow() {
		let repositoryID = UUID()
		var selectedIDs: [UUID] = []
		var closedIDs: [UUID] = []
		let coordinator = NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: { selectedIDs.append($0) },
				didCloseRepository: { closedIDs.append($0) },
				didCloseLastWindow: {}
			),
			makeRootView: { _ in AnyView(EmptyView()) }
		)
		let window = makeWindow()
		coordinator.register(window, repositoryID: repositoryID)
		window.close()
		let selectionCount = selectedIDs.count

		coordinator.register(window, repositoryID: repositoryID)
		NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)

		#expect(selectedIDs.count == selectionCount)
		#expect(closedIDs == [repositoryID])
	}

	private func makeCoordinator(viewModel: RepositoryTabsViewModel) -> NativeWindowTabCoordinator {
		NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: { viewModel.didSelectTab($0) },
				didCloseRepository: { viewModel.didCloseRepositoryWindow($0) },
				didCloseLastWindow: { viewModel.didCloseLastRepositoryWindow() }
			),
			makeRootView: { _ in AnyView(EmptyView()) }
		)
	}

	private func makeWindow() -> NSWindow {
		let window = NSWindow(
			contentRect: NSRect(origin: .zero, size: minimumWindowSize),
			styleMask: [.titled, .closable, .resizable],
			backing: .buffered,
			defer: false
		)
		window.minSize = minimumWindowSize
		window.isReleasedWhenClosed = false
		return window
	}

	private func closeWindows(
		openedAfter existingWindows: Set<ObjectIdentifier>,
		using coordinator: NativeWindowTabCoordinator
	) {
		coordinator.prepareForTermination()
		for window in NSApp.windows where !existingWindows.contains(ObjectIdentifier(window)) {
			window.close()
		}
	}

	private func makeRepository(position: Int = 0, isSelected: Bool = true) -> SavedRepository {
		SavedRepository(
			id: UUID(),
			name: "Repository\(position)",
			url: URL(fileURLWithPath: "/tmp/Repository\(position)", isDirectory: true),
			position: position,
			isSelected: isSelected
		)
	}
}
