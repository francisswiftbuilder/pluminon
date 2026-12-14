import Foundation
import SharedGitDiffInterface
import SharedGitErrorInterface

public enum GitHunkPatchBuilder {
	public static func makePatch(
		from diff: String,
		selection: GitDiffHunkSelection,
		action: GitDiffHunkAction? = nil
	) throws -> String {
		let lines = diff.utf8.split(separator: 0x0A, omittingEmptySubsequences: false)
			.map { String(decoding: $0, as: UTF8.self) }
		guard
			let oldFileHeaderIndex = lines.firstIndex(where: { $0.hasPrefix("--- ") }),
			let newFileHeaderIndex = lines[oldFileHeaderIndex...]
				.firstIndex(where: { $0.hasPrefix("+++ ") })
		else {
			throw GitRepositoryError.invalidOutput
		}

		guard
			let hunkStartIndex = lines[newFileHeaderIndex...].firstIndex(where: { line in
				guard let start = parseHunkStart(line) else { return false }
				return start.old == selection.oldStartLine && start.new == selection.newStartLine
			})
		else {
			throw GitRepositoryError.invalidOutput
		}

		let nextSearchIndex = lines.index(after: hunkStartIndex)
		let nextHunkIndex =
			nextSearchIndex < lines.endIndex
			? lines[nextSearchIndex...].firstIndex(where: { $0.hasPrefix("@@ ") }) ?? lines.endIndex
			: lines.endIndex
		var patchLines = Array(lines[...newFileHeaderIndex])
		let body = lines[nextSearchIndex..<nextHunkIndex]
		if let action {
			var offset = 0
			let header = try rebasedHeader(
				lines[hunkStartIndex], selection: selection, body: body,
				reversed: action != .stage, offset: &offset)
			patchLines.append(header)
		} else {
			patchLines.append(lines[hunkStartIndex])
		}
		patchLines.append(contentsOf: body.last == "" ? body.dropLast() : body)
		return patchLines.joined(separator: "\n") + "\n"
	}

	static func rebasedHeader(
		_ header: String, selection: GitDiffHunkSelection, body: ArraySlice<String>, reversed: Bool,
		offset: inout Int
	) throws -> String {
		let parts = header.split(separator: " ", maxSplits: 3)
		guard parts.count == 4 else { throw GitRepositoryError.invalidOutput }
		let oldCount = body.count { $0.hasPrefix("-") || $0.hasPrefix(" ") }
		let newCount = body.count { $0.hasPrefix("+") || $0.hasPrefix(" ") }
		let oldBase = selection.oldStartLine - (oldCount == 0 ? 0 : 1)
		let newBase = selection.newStartLine - (newCount == 0 ? 0 : 1)
		let oldStart = reversed ? newBase + (oldCount == 0 ? 0 : 1) : selection.oldStartLine
		let newStart = reversed ? selection.newStartLine : oldBase + offset + (newCount == 0 ? 0 : 1)
		offset += newCount - oldCount
		let oldRange = oldCount == 1 ? "-\(oldStart)" : "-\(oldStart),\(oldCount)"
		let newRange = "+\(newStart),\(newCount)"
		return "@@ \(oldRange) \(newRange) \(parts[3])"
	}

	private static func parseHunkStart(_ line: String) -> (old: Int, new: Int)? {
		guard line.hasPrefix("@@ ") else { return nil }
		let components = line.split(separator: " ")
		guard components.count >= 3,
			let old = parseRangeStart(components[1], prefix: "-"),
			let new = parseRangeStart(components[2], prefix: "+")
		else { return nil }
		return (old, new)
	}

	private static func parseRangeStart(_ range: Substring, prefix: Character) -> Int? {
		guard range.first == prefix else { return nil }
		return range.dropFirst().split(separator: ",", maxSplits: 1).first.flatMap { Int($0) }
	}
}
