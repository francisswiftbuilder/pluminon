import Foundation

public struct DiffTextRange: Equatable, Sendable {
	public let location: Int
	public let length: Int

	public init(location: Int, length: Int) {
		self.location = location
		self.length = length
	}
}
