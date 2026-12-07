import DomainRepositoryTabsInterface
import FeatureRepositoryWelcomeInterface
import SwiftUI

public struct RepositoryWelcomeContainerView<Remote: View>: View {

	let source: RepositoryWelcomeSource
	let remote: Remote
	let repositories: [SavedRepository]
	let isWorking: Bool
	let onOpenRepository: () -> Void
	let onOpenSavedRepository: (UUID) -> Void
	let onRemoveSavedRepository: (UUID) -> Void
	let onCancel: () -> Void

	@State private var localSelection: UUID?

	public init(
		source: RepositoryWelcomeSource, repositories: [SavedRepository], isWorking: Bool,
		onOpenRepository: @escaping () -> Void, onOpenSavedRepository: @escaping (UUID) -> Void,
		onRemoveSavedRepository: @escaping (UUID) -> Void, onCancel: @escaping () -> Void,
		@ViewBuilder remote: () -> Remote
	) {
		self.source = source
		self.repositories = repositories
		self.isWorking = isWorking
		self.onOpenRepository = onOpenRepository
		self.onOpenSavedRepository = onOpenSavedRepository
		self.onRemoveSavedRepository = onRemoveSavedRepository
		self.onCancel = onCancel
		self.remote = remote()
	}

	public var body: some View {
		switch source {
		case .local:
			localRepositories
		case .remote:
			remote
		}
	}

	private var localRepositories: some View {
		Group {
			if repositories.isEmpty {
				ContentUnavailableView(
					"No Local Repositories", systemImage: "folder",
					description: Text("Open an existing repository or clone a remote repository."))
			} else {
				List(repositories, selection: $localSelection) { repository in
					VStack(alignment: .leading, spacing: 3) {
						HStack {
							Text(repository.name).font(.headline)
							if !repository.isAvailable {
								Text("Unavailable")
									.font(.caption)
									.foregroundStyle(.secondary)
							}
						}
						Text(repository.url.path)
							.font(.caption).foregroundStyle(.secondary)
							.lineLimit(1).truncationMode(.middle)
					}
					.padding(.vertical, 4)
					.tag(repository.id)
				}
				.contextMenu(forSelectionType: UUID.self) { ids in
					if let id = ids.first, ids.count == 1,
						let repository = repositories.first(where: { $0.id == id })
					{
						Button(openTitle(for: repository)) { openSavedRepository(id) }.disabled(isWorking)
						Divider()
						Button("Remove from Saved Repositories", systemImage: "minus.circle") {
							onRemoveSavedRepository(id)
						}
						.disabled(isWorking)
					}
				} primaryAction: { ids in
					if let id = ids.first, ids.count == 1 { openSavedRepository(id) }
				}
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.safeAreaInset(edge: .bottom, spacing: 0) {
			VStack(spacing: 0) {
				Divider()
				HStack {
					Button("Open Local…", action: onOpenRepository)
						.keyboardShortcut("o", modifiers: .command)
						.disabled(isWorking)
					Spacer()
					if isWorking {
						ProgressView().controlSize(.small)
						Button("Cancel", action: onCancel).keyboardShortcut(.cancelAction)
					} else {
						let selectedRepository = repositories.first { $0.id == localSelection }
						Button(openTitle(for: selectedRepository)) {
							if let selectedRepository { openSavedRepository(selectedRepository.id) }
						}
						.keyboardShortcut(.defaultAction)
						.disabled(selectedRepository == nil)
					}
				}
				.padding(12)
			}
			.background(.bar)
		}
	}

	private func openTitle(for repository: SavedRepository?) -> LocalizedStringKey {
		repository?.isAvailable == false ? "Try Again" : "Open"
	}

	private func openSavedRepository(_ id: UUID) {
		guard !isWorking, repositories.contains(where: { $0.id == id }) else { return }
		onOpenSavedRepository(id)
	}
}
