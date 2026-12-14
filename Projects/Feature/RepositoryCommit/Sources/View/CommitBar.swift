import SwiftUI

public struct CommitBar<PlanningButton: View>: View {
	let viewModel: CommitViewModel

	private let includedCount: Int?
	private let hiddenCount: Int
	private let saveStash: (() -> Void)?
	private let planningButton: PlanningButton

	public init(
		viewModel: CommitViewModel, includedCount: Int? = nil, hiddenCount: Int = 0,
		saveStash: (() -> Void)? = nil, @ViewBuilder planningButton: () -> PlanningButton
	) {
		self.viewModel = viewModel
		self.includedCount = includedCount
		self.hiddenCount = hiddenCount
		self.saveStash = saveStash
		self.planningButton = planningButton()
	}

	public var body: some View {
		VStack(spacing: 8) {
			HStack(spacing: 8) {
				if let includedCount {
					Text(includedCount == 1 ? "1 file included" : "\(includedCount) files included")
						.fontWeight(.medium)
				}
				if hiddenCount > 0 {
					Label("\(hiddenCount) hidden by filter", systemImage: "line.3.horizontal.decrease")
						.fixedSize()
				}
				Spacer(minLength: 0)
				if let target = viewModel.amendTarget {
					Text(target).lineLimit(1).truncationMode(.tail).help(target)
				}
				if let reason = viewModel.commitDisabledReason {
					Text(reason).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
				}
			}
			.font(.caption)
			.accessibilityElement(children: .combine)
			TextField(
				"Summary", text: Binding(get: { viewModel.subject }, set: { viewModel.subject = $0 })
			)
			.textFieldStyle(.roundedBorder)
			.disabled(viewModel.isLoading && viewModel.isAmendingCommit)
			TextField(
				"Description (optional)",
				text: Binding(get: { viewModel.body }, set: { viewModel.body = $0 }), axis: .vertical
			)
			.textFieldStyle(.roundedBorder)
			.disabled(viewModel.isLoading && viewModel.isAmendingCommit)
			.lineLimit(2...4)
			HStack(spacing: 12) {
				Toggle(
					"Amend Last Commit",
					isOn: Binding(
						get: { viewModel.isAmendingCommit }, set: { viewModel.didSetAmendingCommit($0) })
				)
				.toggleStyle(.checkbox)
				.disabled(!viewModel.canAmendCommit)
				Menu("Commit Options", systemImage: "ellipsis.circle") {
					Button("Amend Without Editing Message") {
						viewModel.didRequestAmendWithoutEditingMessage()
					}
					.disabled(!viewModel.hasStagedChanges || !viewModel.canAmendCommit)
				}
				.labelStyle(.iconOnly)
				.menuStyle(.borderlessButton)
				.menuIndicator(.hidden)
				.fixedSize()
				Spacer()
				if let saveStash {
					ViewThatFits(in: .horizontal) {
						Button("Save Stash…", systemImage: "archivebox", action: saveStash)
							.fixedSize()
						Button("Save Stash…", systemImage: "archivebox", action: saveStash)
							.labelStyle(.iconOnly)
					}
					.help("Save Stash…")
					.disabled(viewModel.isLoading)
				}
				planningButton
				Button(viewModel.isAmendingCommit ? "Amend" : "Commit") {
					viewModel.didRequestCommit()
				}
				.buttonStyle(.borderedProminent)
				.keyboardShortcut(.return, modifiers: [.command])
				.disabled(!viewModel.canCommit)
				.help(
					viewModel.commitDisabledReason
						?? (viewModel.isAmendingCommit ? "Amend last commit" : "Commit staged changes"))
			}
		}
		.padding(12)
		.background(.bar)
	}
}
