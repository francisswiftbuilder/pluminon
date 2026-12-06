import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct RepositoryTabsView: View {
	@Environment(\.windowTabCoordinator) private var coordinator
	@Bindable var viewModel: RepositoryTabsViewModel
	let accountViewModel: GitAccountViewModel
	let windowViewModel: RepositoryWindowViewModel
	@Binding var repositoryID: RepositoryTab.ID?
	@State private var browserSource: RepositoryWelcomeContainerView.Source? = .remote
	@State private var savedRepositoryAlert: String?

	var body: some View {
		let workspaceToolbar = repositoryWorkspaceToolbar
		let title = repositoryTab?.repository.name ?? "New Tab"
		let activityDescription = workspaceToolbar?.activityDescription

		NavigationSplitView {
			sidebar
				.navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 300)
		} detail: {
			if let repositoryTab {
				WorkspaceView(
					workspace: repositoryTab.workspace,
					windowViewModel: windowViewModel,
					repositoryID: repositoryTab.id
				)
			} else {
				RepositoryWelcomeContainerView(
					source: browserSource ?? .remote,
					accountViewModel: accountViewModel,
					repositories: viewModel.tabs.map(\.repository),
					isWorking: viewModel.isAddingRepository,
					onOpenRepository: presentRepositoryImporter,
					onOpenSavedRepository: openSavedRepository,
					onRemoveSavedRepository: removeSavedRepository,
					onCloneRepository: windowViewModel.didPresentCloneDestinationImporter,
					onCancel: viewModel.didRequestCancelAddingRepository
				)
			}
		}
		.navigationTitle(title)
		.task {
			restoreRepositoryWindows()
		}
		.onChange(of: repositoryID) { _, id in
			activateRepository(id)
		}
		.onChange(of: windowViewModel.sidebarSelection) { _, selection in
			activateSidebarSelection(selection)
		}
		.toolbar {
			ToolbarItem(placement: .navigation) {
				repositoryTitle(
					title,
					status: activityDescription ?? workspaceToolbar?.idleStatusDescription,
					isWorking: activityDescription != nil
				)
				.id(title)
				.padding(.leading, 8)
			}
			.sharedBackgroundVisibility(.hidden)

			if let workspaceToolbar {
				if let branchName = workspaceToolbar.branchName {
					ToolbarItem(placement: .principal) {
						Text(branchName)
							.font(.headline)
							.lineLimit(1)
							.truncationMode(.middle)
							.frame(maxWidth: 240)
					}
					.sharedBackgroundVisibility(.hidden)
				}

				workspaceToolbar
			}
		}
		.toolbarRole(.editor)
		.toolbar(removing: .title)
		.fileImporter(
			isPresented: folderImporterPresentation,
			allowedContentTypes: [.folder],
			allowsMultipleSelection:
				windowViewModel.folderImportRequest?.allowsMultipleSelection ?? false
		) { handleFolderImport($0) }
		.modifier(RepositoryErrorAlertModifier(message: repositoryAlertMessage))
	}

	private var repositoryAlertMessage: Binding<String?> {
		Binding(
			get: { savedRepositoryAlert ?? viewModel.alertMessage },
			set: { message in
				if savedRepositoryAlert != nil {
					savedRepositoryAlert = message
				} else {
					viewModel.alertMessage = message
				}
			})
	}

	private func repositoryTitle(_ title: String, status: String?, isWorking: Bool) -> some View {
		HStack(spacing: 6) {
			Group {
				if isWorking {
					ProgressView()
						.controlSize(.small)
				} else {
					Image(systemName: "folder")
						.foregroundStyle(.secondary)
				}
			}
			.frame(width: 18, height: 18)
			.accessibilityHidden(true)

			VStack(alignment: .leading, spacing: 2) {
				Text(title)
					.font(.headline)

				if let status {
					Text(status)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
			.lineLimit(1)
			.truncationMode(.middle)
			.frame(maxWidth: 240, alignment: .leading)
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(Text(title))
		.accessibilityValue(Text(status ?? ""))
		.accessibilityAddTraits(.isHeader)
	}

	@ViewBuilder
	private var sidebar: some View {
		if let repositoryTab {
			let workspace = repositoryTab.workspace
			RepositorySidebar(
				viewModel: workspace.viewModel,
				windowViewModel: windowViewModel,
				changesViewModel: workspace.changesViewModel,
				operationViewModel: workspace.operationViewModel,
				referencesViewModel: workspace.referencesViewModel,
				remotesViewModel: workspace.remotesViewModel,
				stashesViewModel: workspace.stashesViewModel,
				repositoryID: repositoryTab.id
			)
		} else {
			List(selection: $browserSource) {
				Label("Local", systemImage: "folder")
					.tag(RepositoryWelcomeContainerView.Source.local)
				Label("Remote", systemImage: "network")
					.tag(RepositoryWelcomeContainerView.Source.remote)
			}
			.listStyle(.sidebar)
		}
	}

	private func presentNewBranch() {
		repositoryTab?.workspace.referencesViewModel.didPresentNewBranch()
	}

	private func presentRepositoryImporter() {
		windowViewModel.didPresentRepositoryImporter()
	}

	private func handleFolderImport(_ result: Result<[URL], any Error>) {
		guard let request = windowViewModel.consumeFolderImportRequest() else { return }

		switch result {
		case .success(let urls):
			switch request {
			case .openRepository:
				viewModel.didChooseRepositories(
					urls,
					actions: .init(didOpenRepository: showRepository)
				)
			case .clone(let remoteURL):
				guard let url = urls.first else { return }
				viewModel.didRequestCloneRepository(
					from: remoteURL,
					into: url,
					actions: .init(didOpenRepository: showRepository)
				)
			}
		case .failure(let error):
			guard isUserCancellation(error) == false else { return }
			viewModel.alertMessage = error.localizedDescription
		}
	}

	private func isUserCancellation(_ error: any Error) -> Bool {
		let error = error as NSError
		return error.domain == NSCocoaErrorDomain && error.code == NSUserCancelledError
	}

	private var repositoryTab: RepositoryTab? {
		viewModel.tab(id: repositoryID)
	}

	private var repositoryWorkspaceToolbar: RepositoryWorkspaceToolbar? {
		guard let workspace = (repositoryTab ?? viewModel.selectedTab)?.workspace else { return nil }
		return RepositoryWorkspaceToolbar(
			viewModel: workspace.viewModel,
			operationViewModel: workspace.operationViewModel,
			referencesViewModel: workspace.referencesViewModel,
			syncViewModel: workspace.syncViewModel,
			remotesViewModel: workspace.remotesViewModel,
			allowsRepositoryActions: repositoryTab != nil,
			onCreateBranch: presentNewBranch
		)
	}

	private var folderImporterPresentation: Binding<Bool> {
		Binding(
			get: { windowViewModel.isFolderImporterPresented },
			set: { isPresented in
				if !isPresented {
					windowViewModel.didDismissFolderImporter()
				}
			}
		)
	}

	private func restoreRepositoryWindows() {
		guard let coordinator else { return }
		guard
			let restoration = viewModel.requestWindowRestoration(
				currentRepositoryID: repositoryID
			)
		else {
			activateRepository(repositoryID)
			return
		}

		repositoryID = restoration.primaryRepositoryID
		if repositoryID == nil, !viewModel.tabs.isEmpty { browserSource = .local }
		activateRepository(repositoryID)
		coordinator.restoreRepositoryWindows(restoration)
	}

	private func activateRepository(_ id: RepositoryTab.ID?) {
		Task { @MainActor in
			await Task.yield()
			guard repositoryID == id else { return }
			guard let id, viewModel.tab(id: id) != nil else {
				windowViewModel.selectSidebarItem(nil)
				return
			}

			if windowViewModel.sidebarSelection?.repositoryID != id {
				windowViewModel.selectSidebarItem(
					viewModel.defaultSidebarSelection(repositoryID: id)
				)
			}
		}
	}

	private func activateSidebarSelection(_ selection: RepositorySidebarSelection?) {
		guard let selection else { return }
		if selection != viewModel.defaultSidebarSelection(repositoryID: selection.repositoryID) {
			viewModel.didActivateSidebarSelection(selection)
		}
		if selection.repositoryID != repositoryID {
			openRepository(selection.repositoryID)
		}
	}

	private func openRepository(_ id: RepositoryTab.ID) {
		guard id != repositoryID else {
			activateRepository(id)
			return
		}
		coordinator?.openNewTab(repositoryID: id, from: nil)
	}

	private func openSavedRepository(_ id: RepositoryTab.ID) {
		do {
			try viewModel.openSavedRepository(id, actions: .init(didOpenRepository: showRepository))
		} catch {
			savedRepositoryAlert = error.localizedDescription
		}
	}

	private func removeSavedRepository(_ id: RepositoryTab.ID) {
		viewModel.didRequestRemoveRepository(id)
		if viewModel.tab(id: id) == nil { coordinator?.closeRepositoryWindows(id) }
	}

	private func showRepository(_ id: RepositoryTab.ID) {
		guard coordinator?.focusRepositoryIfOpen(id) != true else { return }
		if repositoryID == nil {
			repositoryID = id
		} else {
			openRepository(id)
		}
	}

}
