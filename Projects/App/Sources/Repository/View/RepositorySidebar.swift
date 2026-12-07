import FeatureRepositoryChanges
import FeatureRepositoryOperations
import FeatureRepositoryReferences
import FeatureRepositoryRemotes
import FeatureRepositorySidebar
import FeatureRepositorySidebarInterface
import FeatureRepositoryStashes
import SharedRepositoryStateInterface
import SwiftUI

struct RepositorySidebar: View {
	let navigation: WorkspaceNavigation
	let changesViewModel: ChangesViewModel
	let operationViewModel: RepositoryOperationViewModel
	let referencesViewModel: RepositoryReferencesViewModel
	let remotesViewModel: RemotesViewModel
	let stashesViewModel: StashesViewModel

	var body: some View {
		List(selection: selectedItemBinding) {
			RepositoryNavigationRows(
				content: .init(
					changeCount: changesViewModel.changes.count, branches: referencesViewModel.branches,
					tags: referencesViewModel.tags, remotes: remotesViewModel.remotes,
					remoteBranches: remotesViewModel.remoteBranches, stashes: stashesViewModel.stashes
				),
				actions: .init(
					select: navigation.selectSidebarItem,
					createBranch: { referencesViewModel.didPresentNewBranch() },
					addRemote: remotesViewModel.didPresentAddRemote,
					isExpanded: { navigation.expandedGroups.contains($0) },
					setExpanded: { navigation.setSidebarGroup($0, isExpanded: $1) }
				)
			)
		}
		.listStyle(.sidebar)
		.contextMenu(forSelectionType: RepositorySidebarSelection.self) { selections in
			sidebarContextMenu(for: selections)
		} primaryAction: { selections in
			performPrimaryAction(for: selections)
		}
	}

	private var selectedItemBinding: Binding<RepositorySidebarSelection?> {
		Binding(
			get: { navigation.sidebarSelection },
			set: { navigation.requestSidebarSelection($0) }
		)
	}

	@ViewBuilder
	private func sidebarContextMenu(
		for selections: Set<RepositorySidebarSelection>
	) -> some View {
		if selections.count == 1, let selection = selections.first {
			switch selection {
			case .branch(let id):
				if let branch = referencesViewModel.branches.first(where: { $0.id == id }) {
					Button("Switch to \(branch.name)", systemImage: "arrow.triangle.branch") {
						switchToBranch(branch)
					}
					.disabled(
						branch.isCurrent || operationViewModel.isLoading || referencesViewModel.isLoading)

					if let currentBranch = referencesViewModel.currentBranch, !branch.isCurrent {
						Button(
							"Merge \(branch.name) into \(currentBranch.name)",
							systemImage: "arrow.triangle.merge"
						) {
							operationViewModel.didRequestMergeBranch(branch, expecting: currentBranch)
						}
						.disabled(referencesViewModel.isLoading || !operationViewModel.canMergeBranch(branch))

						Button(
							"Rebase \(currentBranch.name) onto \(branch.name)",
							systemImage: "arrow.triangle.2.circlepath"
						) {
							operationViewModel.didRequestRebase(onto: branch, expecting: currentBranch)
						}
						.disabled(referencesViewModel.isLoading || !operationViewModel.canRebaseOnto(branch))
					}

					Button("Rename…", systemImage: "pencil") {
						referencesViewModel.didPresentBranchRename(branch)
					}
					.disabled(!referencesViewModel.operationState.isIdle || referencesViewModel.isLoading)

					Divider()

					Button("Delete Branch…", systemImage: "trash", role: .destructive) {
						referencesViewModel.didPresentBranchDeletion(branch)
					}
					.disabled(branch.isCurrent)
				}
			case .stash(let id):
				if let stash = stashesViewModel.stashes.first(where: { $0.id == id }) {
					Button("Apply Stash", systemImage: "arrow.down.doc") {
						navigation.selectSidebarItem(selection)
						stashesViewModel.didRequestApplyStash(stash)
					}

					Button("Pop Stash", systemImage: "arrow.up.doc") {
						navigation.selectSidebarItem(selection)
						stashesViewModel.didRequestPopStash(stash)
					}
					Button("Apply Without Staging", systemImage: "arrow.down.doc") {
						navigation.selectSidebarItem(selection)
						stashesViewModel.didRequestApplyStash(stash, restoreIndex: false)
					}
					Button("Apply and Remove Without Staging", systemImage: "arrow.up.doc") {
						navigation.selectSidebarItem(selection)
						stashesViewModel.didRequestPopStash(stash, restoreIndex: false)
					}

					Divider()

					Button("Delete Stash…", systemImage: "trash", role: .destructive) {
						stashesViewModel.didPresentStashDrop(stash)
					}
				}
			case .remoteBranch(let id):
				if let remoteBranch = remotesViewModel.remoteBranches.first(where: { $0.id == id }) {
					let localBranch = localBranch(tracking: remoteBranch)
					Button(
						"Switch to \(localBranch?.name ?? remoteBranch.name)",
						systemImage: "arrow.triangle.branch"
					) {
						switchToRemoteBranch(remoteBranch)
					}
					.disabled(
						localBranch?.isCurrent == true || remoteBranch.remoteReference == nil
							|| referencesViewModel.isLoading || operationViewModel.isLoading
					)

					Divider()
					Button("Delete Remote Branch…", systemImage: "trash", role: .destructive) {
						remotesViewModel.didPresentBranchDeletion(remoteBranch)
					}
					.disabled(remoteBranch.remoteReference == nil || remoteBranch.pushURLs.isEmpty)
				}
			case .tag(let id):
				if let tag = referencesViewModel.tags.first(where: { $0.id == id }) {
					Button("Delete Tag…", systemImage: "trash", role: .destructive) {
						referencesViewModel.didPresentTagDeletion(tag)
					}
				}
			case .remote(let id):
				if let remote = remotesViewModel.remotes.first(where: { $0.id == id }) {
					Button("Edit URLs…", systemImage: "link") {
						remotesViewModel.didPresentEditor(remote)
					}
					Button("Rename…", systemImage: "pencil") {
						remotesViewModel.didPresentRename(remote)
					}
					Divider()
					Button("Delete Remote…", systemImage: "trash", role: .destructive) {
						remotesViewModel.didPresentDeletion(remote)
					}
				}
			case .section:
				EmptyView()
			}
		}
	}

	private func performPrimaryAction(
		for selections: Set<RepositorySidebarSelection>
	) {
		guard selections.count == 1, let selection = selections.first else { return }

		switch selection {
		case .branch(let id):
			guard let branch = referencesViewModel.branches.first(where: { $0.id == id }) else {
				return
			}
			switchToBranch(branch)
		case .remoteBranch(let id):
			guard
				let remoteBranch = remotesViewModel.remoteBranches.first(where: { $0.id == id })
			else { return }
			switchToRemoteBranch(remoteBranch)
		case .section, .remote, .tag, .stash:
			return
		}
	}

	private func switchToRemoteBranch(_ remoteBranch: GitRemoteBranch) {
		guard !operationViewModel.isLoading, !referencesViewModel.isLoading else { return }
		if let localBranch = localBranch(tracking: remoteBranch) {
			switchToBranch(localBranch)
		} else {
			referencesViewModel.didRequestCreateAndSwitchBranch(from: remoteBranch)
		}
	}

	private func localBranch(tracking remoteBranch: GitRemoteBranch) -> GitBranch? {
		referencesViewModel.branches.first { $0.tracks(remoteBranch) }
	}

	private func switchToBranch(_ branch: GitBranch) {
		navigation.selectSidebarItem(.branch(id: branch.id))
		referencesViewModel.didRequestSwitchBranch(branch)
	}
}
