import Foundation

public struct RepositoryReadmeBlock: Identifiable, Sendable {
	public let id: Int
	public let intent: PresentationIntent?
	public var text: AttributedString

	public init(id: Int, intent: PresentationIntent?, text: AttributedString) {
		self.id = id
		self.intent = intent
		self.text = text
	}
}
