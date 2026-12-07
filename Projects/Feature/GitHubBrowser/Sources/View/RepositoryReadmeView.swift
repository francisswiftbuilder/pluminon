import SharedGitHubInterface
import SwiftUI

struct RepositoryReadmeView: View {

	let blocks: [RepositoryReadmeBlock]

	var body: some View {
		LazyVStack(alignment: .leading, spacing: 9) {
			ForEach(blocks) { block in
				HStack(alignment: .firstTextBaseline, spacing: 8) {
					if let marker = block.marker {
						Text(marker).foregroundStyle(.secondary)
					}
					Text(block.text).font(block.font)
				}
			}
		}
		.textSelection(.enabled)
		.environment(
			\.openURL,
			OpenURLAction { url in
				["http", "https"].contains(url.scheme?.lowercased()) ? .systemAction : .discarded
			})
	}
}

extension RepositoryReadmeBlock {
	fileprivate var font: Font {
		switch intent?.components.first?.kind {
		case .header(let level): level == 1 ? .title3.weight(.semibold) : .headline
		case .codeBlock: .system(.callout, design: .monospaced)
		default: .body
		}
	}

	fileprivate var marker: String? {
		guard let components = intent?.components else { return nil }
		for component in components {
			if case .listItem(let ordinal) = component.kind {
				let ordered = components.contains {
					if case .orderedList = $0.kind { return true }
					return false
				}
				return ordered ? "\(ordinal)." : "•"
			}
		}
		return nil
	}
}
