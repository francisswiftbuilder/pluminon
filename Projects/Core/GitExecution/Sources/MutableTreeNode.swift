import Foundation

public struct MutableTreeNode {
	public let name: String
	public let path: String
	public var children: [String: MutableTreeNode] = [:]

	public mutating func insert(components: ArraySlice<String>, parentPath: String) {
		guard let name = components.first else { return }
		let path = parentPath.isEmpty ? name : "\(parentPath)/\(name)"
		var child = children[name] ?? MutableTreeNode(name: name, path: path)
		child.insert(components: components.dropFirst(), parentPath: path)
		children[name] = child
	}
}
