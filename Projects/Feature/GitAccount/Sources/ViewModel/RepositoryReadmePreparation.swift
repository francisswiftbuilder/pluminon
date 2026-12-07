import Foundation
import SharedGitHubInterface

enum RepositoryReadmePreparation {
	@concurrent
	nonisolated static func prepare(markdown: String, baseURL: URL) async throws
		-> [RepositoryReadmeBlock]
	{
		try Task.checkCancellation()
		let content =
			(try? AttributedString(markdown: markdown, baseURL: baseURL)) ?? AttributedString(markdown)
		var blocks: [RepositoryReadmeBlock] = []
		for run in content.runs {
			try Task.checkCancellation()
			let text = AttributedString(content[run.range])
			if let previous = blocks.indices.last, blocks[previous].intent == run.presentationIntent {
				blocks[previous].text.append(text)
			} else {
				blocks.append(
					RepositoryReadmeBlock(id: blocks.count, intent: run.presentationIntent, text: text))
			}
		}
		return blocks
	}

}
