import Foundation

public enum CommitDiffFileParser {
	public static func parse(_ diff: String) -> [CommitDiffFile] {
		(try? parse(diff, checksCancellation: false)) ?? []
	}

	public static func parseCancellable(_ diff: String) throws -> [CommitDiffFile] {
		try parse(diff, checksCancellation: true)
	}

	private static func parse(
		_ diff: String,
		checksCancellation: Bool
	) throws -> [CommitDiffFile] {
		var sections: [String] = []
		for (index, section) in diff.components(separatedBy: "\ndiff --git ").enumerated() {
			if checksCancellation {
				try Task.checkCancellation()
			}
			let normalizedSection = index == 0 ? section : "diff --git \(section)"
			if normalizedSection.hasPrefix("diff --git ") {
				sections.append(normalizedSection)
			}
		}

		var files: [CommitDiffFile] = []
		for (index, section) in sections.enumerated() {
			if checksCancellation {
				try Task.checkCancellation()
			}
			guard let (path, previousPath) = paths(in: section) else { continue }
			let lines =
				if checksCancellation {
					try DiffParser.parseSourceLinesCancellable(section)
				} else {
					DiffParser.parseSourceLines(section)
				}
			files.append(
				CommitDiffFile(
					id: "\(index)-\(path)",
					path: path,
					previousPath: previousPath,
					diff: section,
					additions: lines.count { $0.kind == .addition },
					deletions: lines.count { $0.kind == .deletion }
				)
			)
		}
		return files
	}

	private static func paths(in section: String) -> (current: String, previous: String?)? {
		let metadata = section.utf8.split(separator: 0x0A)
			.lazy.map { String(decoding: $0, as: UTF8.self) }
			.prefix { !$0.hasPrefix("@@") }
		func path(after marker: String, removing prefix: String = "") -> String? {
			guard let line = metadata.first(where: { $0.hasPrefix(marker) }) else { return nil }
			return decodePath(line.dropFirst(marker.count), removing: prefix)
		}
		let old =
			path(after: "rename from ") ?? path(after: "copy from ")
			?? path(after: "--- ", removing: "a/")
		let new =
			path(after: "rename to ") ?? path(after: "copy to ")
			?? path(after: "+++ ", removing: "b/")
		if let current = new ?? old {
			return (current, old == current ? nil : old)
		}

		// Binary and mode-only changes can have no --- or +++ line. Without a rename
		// or copy header, both names in the diff header must refer to the same path.
		guard let header = metadata.first(where: { $0.hasPrefix("diff --git ") }) else { return nil }
		let names = header.dropFirst("diff --git ".count)
		for position in names.indices where names[position] == " " {
			if let source = decodePath(names[..<position], removing: "a/"),
				let destination = decodePath(names[names.index(after: position)...], removing: "b/"),
				source == destination
			{
				return (destination, nil)
			}
		}
		return nil
	}

	private static func decodePath(_ field: Substring, removing prefix: String) -> String? {
		let field = field.prefix { $0 != "\t" }
		let path: String
		if field.hasPrefix("\"") {
			guard field.hasSuffix("\""), field.count >= 2,
				let decoded = decodeQuotedPath(field.utf8.dropFirst().dropLast())
			else { return nil }
			path = decoded
		} else {
			path = String(field)
		}
		guard !path.isEmpty, path.hasPrefix(prefix) else { return nil }
		return String(path.dropFirst(prefix.count))
	}

	private static func decodeQuotedPath(_ field: Substring.UTF8View.SubSequence) -> String? {
		var input = field.makeIterator()
		var bytes: [UInt8] = []
		while let byte = input.next() {
			if byte != UInt8(ascii: "\\") {
				if byte == UInt8(ascii: "\"") { return nil }
				bytes.append(byte)
				continue
			}
			guard let escaped = input.next() else { return nil }
			switch escaped {
			case UInt8(ascii: "\\"), UInt8(ascii: "\""): bytes.append(escaped)
			case UInt8(ascii: "a"): bytes.append(0x07)
			case UInt8(ascii: "b"): bytes.append(0x08)
			case UInt8(ascii: "t"): bytes.append(0x09)
			case UInt8(ascii: "n"): bytes.append(0x0A)
			case UInt8(ascii: "v"): bytes.append(0x0B)
			case UInt8(ascii: "f"): bytes.append(0x0C)
			case UInt8(ascii: "r"): bytes.append(0x0D)
			case 0x30...0x33:
				guard let second = input.next(), let third = input.next(),
					(0x30...0x37).contains(second), (0x30...0x37).contains(third)
				else { return nil }
				bytes.append((escaped - 0x30) * 64 + (second - 0x30) * 8 + (third - 0x30))
			default: return nil
			}
		}
		return String(bytes: bytes, encoding: .utf8)
	}
}
