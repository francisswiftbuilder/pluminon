import SharedRepositoryStateInterface
import SwiftUI

struct RemoteRow: View {
	let remote: GitRemote

	private func endpoint(_ urls: [String], label: String) -> some View {
		let description = label + urls.joined(separator: ", ")
		return Text(description)
			.font(.caption)
			.foregroundStyle(.secondary)
			.lineLimit(1)
			.truncationMode(.middle)
			.help(description)
	}

	var body: some View {
		HStack(spacing: 10) {
			Image(systemName: "network")
				.symbolRenderingMode(.hierarchical)
				.foregroundStyle(.secondary)
				.frame(width: 20)
				.accessibilityHidden(true)

			VStack(alignment: .leading, spacing: 3) {
				Text(remote.name)
				let fetch = remote.displayFetchURLs
				let push = remote.displayPushURLs
				if fetch.isEmpty && push.isEmpty {
					Text("No URL").font(.caption).foregroundStyle(.secondary)
				} else {
					if !fetch.isEmpty {
						endpoint(fetch, label: fetch == push ? "" : "Fetch ")
					}
					if push != fetch && !push.isEmpty {
						endpoint(push, label: "Push ")
					}
				}
			}
		}
		.padding(.vertical, 5)
		.accessibilityElement(children: .combine)
	}
}
