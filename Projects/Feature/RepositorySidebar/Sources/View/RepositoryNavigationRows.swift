import FeatureRepositorySidebarInterface
import SharedRepositoryStateInterface
import SwiftUI

public struct RepositoryNavigationRows: View {
	let content: RepositorySidebarContent
	let actions: RepositorySidebarActions

	public init(content: RepositorySidebarContent, actions: RepositorySidebarActions) {
		self.content = content
		self.actions = actions
	}

	public var body: some View {
		Section("Repository") {
			sectionRow(.changes, badgeCount: content.changeCount)
			sectionRow(.history)
			sectionRow(.tree)
			sectionRow(.stashes, badgeCount: content.stashes.count)
			sectionRow(.remotes, badgeCount: content.remotes.count)
		}

		Section(isExpanded: expansion(for: .branches)) {
			ForEach(content.branches) { branch in
				BranchSidebarRow(branch: branch)
					.tag(RepositorySidebarSelection.branch(id: branch.id))
			}
		} header: {
			Text("Branches").contextMenu {
				Button("New Branch…", systemImage: "plus") {
					actions.createBranch()
				}
			}
		}

		Section(isExpanded: expansion(for: .remotes)) {
			ForEach(content.remoteBranches) { branch in
				RemoteBranchSidebarRow(branch: branch, showsRemoteName: content.remotes.count > 1)
					.tag(RepositorySidebarSelection.remoteBranch(id: branch.id))
					.help(remoteBranchHelp(branch))
			}
		} header: {
			HStack {
				Text("Remote Branches")
				if content.remotes.contains(where: { $0.fetchError != nil }) {
					Image(systemName: "exclamationmark.circle")
						.foregroundStyle(.secondary)
						.accessibilityLabel("Some remotes could not be refreshed")
				}
			}
			.help(
				content.remotes.map { "\($0.name) · \(fetchStatus($0))" }.joined(separator: "\n")
			)
			.contextMenu {
				Button("Manage Remotes…", systemImage: "network") {
					actions.select(.section(.remotes))
				}
				Button("Add Remote…", systemImage: "plus") {
					actions.addRemote()
				}
			}
		}

		if !content.tags.isEmpty {
			Section("Tags", isExpanded: expansion(for: .tags)) {
				ForEach(content.tags) { tag in
					TagSidebarRow(tag: tag)
						.tag(RepositorySidebarSelection.tag(id: tag.id))
						.help(tag.name)
				}
			}
		}

		Section(isExpanded: expansion(for: .stashes)) {
			ForEach(content.stashes) { stash in
				SidebarChildRow(title: stash.subject, systemImage: "archivebox", accessory: nil)
					.tag(RepositorySidebarSelection.stash(id: stash.id))
					.help("\(stash.reference) · \(stash.subject)")
			}
		} header: {
			HStack {
				Button("Saved Stashes") { actions.select(.section(.stashes)) }
					.buttonStyle(.plain)
				Spacer()
				Button("Save Stash…", systemImage: "plus") {
					actions.select(.section(.stashes))
				}
				.labelStyle(.iconOnly)
				.buttonStyle(.borderless)
				.help("Save Stash…")
			}
			.contextMenu {
				Button("Manage Stashes…", systemImage: "archivebox") {
					actions.select(.section(.stashes))
				}
			}
		}
	}

	private func remoteBranchHelp(_ branch: GitRemoteBranch) -> String {
		guard branch.remoteReference != nil else {
			return "\(branch.fullName) · Server branch is unverified. Review the remote’s fetch mappings."
		}
		guard let remote = content.remotes.first(where: { $0.name == branch.remoteName })
		else { return branch.remoteDisplayName }
		return "\(branch.remoteDisplayName) · \(fetchStatus(remote))"
	}

	private func fetchStatus(_ remote: GitRemote) -> String {
		let timestamp =
			remote.lastFetchedAt.map {
				"Last fetched \($0.formatted(date: .abbreviated, time: .shortened))"
			}
			?? "No confirmed fetch in this session"
		if remote.fetchError != nil { return "Fetch failed. \(timestamp)." }
		return timestamp
	}

	private func sectionRow(
		_ section: WorkspaceSection, badgeCount: Int? = nil
	) -> some View {
		SidebarSectionRow(section: section, badgeCount: badgeCount)
			.tag(RepositorySidebarSelection.section(section))
	}

	private func expansion(for kind: RepositorySidebarGroupKind) -> Binding<Bool> {
		Binding(
			get: { actions.isExpanded(kind) },
			set: { actions.setExpanded(kind, $0) })
	}
}
