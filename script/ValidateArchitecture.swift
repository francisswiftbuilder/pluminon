import Foundation

struct ProjectTarget {
	let name: String
	let layer: String
	let module: String
	let isInterface: Bool
}

let fileManager = FileManager.default
let rootURL = URL(fileURLWithPath: fileManager.currentDirectoryPath)
	.appending(path: "Projects", directoryHint: .isDirectory)
let layers = ["Feature", "Core", "Domain", "Data", "Shared"]
let allowedLayers: [String: Set<String>] = [
	"App": ["App", "Feature", "Core", "Domain", "Data", "Shared"],
	"Feature": ["Feature", "Core", "Domain", "Shared"],
	"Core": ["Core", "Domain", "Shared"],
	"Domain": ["Domain", "Shared"],
	"Data": ["Data", "Core", "Domain", "Shared"],
	"Shared": ["Shared"],
]
var targetsBySourceDirectory: [String: ProjectTarget] = [:]
var targetsByName: [String: ProjectTarget] = [:]

func register(_ target: ProjectTarget, at directory: String) {
	guard fileManager.fileExists(atPath: directory) else { return }
	targetsBySourceDirectory[directory] = target
	targetsByName[target.name] = target
}

register(
	ProjectTarget(name: "Pluminon", layer: "App", module: "App", isInterface: false),
	at: rootURL.appending(path: "App/Sources").path
)
register(
	ProjectTarget(
		name: "PluminonAskPass",
		layer: "App",
		module: "App",
		isInterface: false
	),
	at: rootURL.appending(path: "App/Helpers/PluminonAskPass/Sources").path
)

for layer in layers {
	let layerURL = rootURL.appending(path: layer, directoryHint: .isDirectory)
	let modules = (try? fileManager.contentsOfDirectory(atPath: layerURL.path)) ?? []
	for module in modules.sorted() {
		let moduleURL = layerURL.appending(path: module, directoryHint: .isDirectory)
		register(
			ProjectTarget(
				name: layer + module,
				layer: layer,
				module: module,
				isInterface: false
			),
			at: moduleURL.appending(path: "Sources").path
		)
		register(
			ProjectTarget(
				name: layer + module + "Interface",
				layer: layer,
				module: module,
				isInterface: true
			),
			at: moduleURL.appending(path: "Interface/Sources").path
		)
		register(
			ProjectTarget(
				name: layer + module + "Tests",
				layer: layer,
				module: module,
				isInterface: false
			),
			at: moduleURL.appending(path: "Tests/Sources").path
		)
		register(
			ProjectTarget(
				name: layer + module + "Testing",
				layer: layer,
				module: module,
				isInterface: false
			),
			at: moduleURL.appending(path: "Testing/Sources").path
		)
	}
}

register(
	ProjectTarget(
		name: "AppTests",
		layer: "App",
		module: "App",
		isInterface: false
	),
	at: rootURL.appending(path: "App/UnitTests/Sources").path
)

func owningTarget(of path: String) -> ProjectTarget? {
	targetsBySourceDirectory
		.filter { path.hasPrefix($0.key + "/") }
		.max { $0.key.count < $1.key.count }?
		.value
}

func violation(from source: ProjectTarget, to dependency: ProjectTarget) -> String? {
	guard allowedLayers[source.layer]?.contains(dependency.layer) == true else {
		return "\(source.layer) must not depend on \(dependency.layer)"
	}
	if source.isInterface, !dependency.isInterface {
		return "an interface target must not depend on an implementation target"
	}
	if source.layer == dependency.layer && source.module != dependency.module {
		return "a module must not depend on another module in the same layer"
	}
	return nil
}

let importRegex = try NSRegularExpression(
	pattern:
		#"^\s*(?:(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?|private|fileprivate|internal|package|public)\s+)*import(?:\s+(?:class|struct|enum|protocol|typealias|func|var|let))?\s+([A-Za-z_][A-Za-z0-9_]*)"#
)
let keys: [URLResourceKey] = [.isRegularFileKey]
let enumerator = fileManager.enumerator(
	at: rootURL,
	includingPropertiesForKeys: keys
)
var violations: Set<String> = []

while let fileURL = enumerator?.nextObject() as? URL {
	if fileURL.lastPathComponent.hasPrefix(".") || fileURL.pathExtension == "xcodeproj" {
		enumerator?.skipDescendants()
		continue
	}
	guard fileURL.pathExtension == "swift" else { continue }
	guard let values = try? fileURL.resourceValues(forKeys: Set(keys)), values.isRegularFile == true
	else {
		continue
	}
	guard let source = owningTarget(of: fileURL.path) else { continue }
	guard let contents = try? String(contentsOf: fileURL, encoding: .utf8) else { continue }

	for line in contents.split(separator: "\n", omittingEmptySubsequences: false) {
		let value = String(line)
		let range = NSRange(value.startIndex..<value.endIndex, in: value)
		guard let match = importRegex.firstMatch(in: value, range: range),
			let nameRange = Range(match.range(at: 1), in: value),
			let dependency = targetsByName[String(value[nameRange])]
		else {
			continue
		}
		guard let reason = violation(from: source, to: dependency) else { continue }
		violations.insert("\(source.name) imports \(dependency.name): \(reason)")
	}
}

// An import is only half the contract: a target can also widen the graph by declaring a
// dependency it never imports, so the declarations are checked against the same rules.
let layerPrefixes = ["app": "App"].merging(
	layers.map { ($0.lowercased(), $0) },
	uniquingKeysWith: { first, _ in first }
)
let declarationRegex = try NSRegularExpression(
	pattern: #"^\s*public static var ([A-Za-z0-9_]+)Dependencies:"#
)
let dependencyRegex = try NSRegularExpression(
	pattern: #"^\s*\.([a-z]+)\((implements|interface|tests|testing|example): \.([A-Za-z0-9_]+)\)"#
)
let localDependencyRegex = try NSRegularExpression(
	pattern:
		#"^\s*\.target\(name: (environment\.name|PluminonProduct\.(?:askPassTargetName|appTestsTargetName))\)"#
)
let specialTargetNames = ["app": "Pluminon", "appTests": "AppTests", "askPass": "PluminonAskPass"]
let localTargetNames = [
	"environment.name": "Pluminon",
	"PluminonProduct.askPassTargetName": "PluminonAskPass",
	"PluminonProduct.appTestsTargetName": "AppTests",
]
let declarationsURL = URL(fileURLWithPath: fileManager.currentDirectoryPath)
	.appending(path: "Tuist/ProjectDescriptionHelpers/Dependencies.swift")

func capitalizingFirstLetter(_ value: String) -> String {
	guard let first = value.first else { return value }
	return first.uppercased() + value.dropFirst()
}

func capturedGroups(_ regex: NSRegularExpression, in value: String) -> [String]? {
	let range = NSRange(value.startIndex..<value.endIndex, in: value)
	guard let match = regex.firstMatch(in: value, range: range) else { return nil }
	return (1..<match.numberOfRanges).compactMap {
		Range(match.range(at: $0), in: value).map { range in String(value[range]) }
	}
}

let declarations = try String(contentsOf: declarationsURL, encoding: .utf8)
var source: ProjectTarget?
for line in declarations.split(separator: "\n", omittingEmptySubsequences: false) {
	let value = String(line)
	if let groups = capturedGroups(declarationRegex, in: value) {
		let propertyName = groups[0]
		source =
			targetsByName[specialTargetNames[propertyName] ?? capitalizingFirstLetter(propertyName)]
		if source == nil {
			violations.insert(
				"Dependencies.swift declares dependencies for unknown target \(propertyName)")
		}
		continue
	}
	guard let source else { continue }
	let name: String
	if let groups = capturedGroups(dependencyRegex, in: value), let prefix = layerPrefixes[groups[0]]
	{
		let suffix = groups[1] == "implements" ? "" : capitalizingFirstLetter(groups[1])
		name = prefix + capitalizingFirstLetter(groups[2]) + suffix
	} else if let groups = capturedGroups(localDependencyRegex, in: value),
		let targetName = localTargetNames[groups[0]]
	{
		name = targetName
	} else {
		let trimmed = value.trimmingCharacters(in: .whitespaces)
		if trimmed.hasPrefix(".target(") || trimmed.hasPrefix(".project(")
			|| layerPrefixes.keys.contains(where: { trimmed.hasPrefix(".\($0)(") })
		{
			violations.insert("\(source.name) declares an unrecognized target dependency \(trimmed)")
		}
		continue
	}
	guard let dependency = targetsByName[name] else {
		violations.insert("\(source.name) declares unknown target \(name)")
		continue
	}
	guard let reason = violation(from: source, to: dependency) else { continue }
	violations.insert("\(source.name) declares \(dependency.name): \(reason)")
}

if violations.isEmpty {
	print("architecture-lint: Projects module dependencies follow the layer rules")
} else {
	for violation in violations.sorted() {
		FileHandle.standardError.write(Data("\(violation)\n".utf8))
	}
	exit(EXIT_FAILURE)
}
