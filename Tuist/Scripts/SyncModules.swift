import Foundation

private let generatedHeader = ["// AUTO-GENERATED. DO NOT EDIT."]
private let helpersURL = URL(fileURLWithPath: "Tuist/ProjectDescriptionHelpers")
private let projectsURL = URL(fileURLWithPath: "Projects")
private let layers = ["Feature", "Domain", "Data", "Core", "Shared"]

private enum Role: String, CaseIterable {
	case implementation = ""
	case interface = "Interface"
	case tests = "Tests"
	case testing = "Testing"

	var directory: String {
		self == .implementation ? "Sources" : rawValue + "/Sources"
	}

	var label: String {
		self == .implementation ? "implements" : rawValue.lowercased()
	}
}

private struct Module {
	let layer: String
	let name: String
	let url: URL
	let roles: [Role]

	var projectName: String { layer + name }
	var helper: String { layer.lowercased() }
	var key: String { name.prefix(1).lowercased() + name.dropFirst() }
	var property: String { helper + name }
}

private func modules() throws -> [Module] {
	let manager = FileManager.default
	return try layers.flatMap { layer -> [Module] in
		let layerURL = projectsURL.appending(path: layer)
		guard manager.fileExists(atPath: layerURL.path) else { return [] }
		return try manager.contentsOfDirectory(
			at: layerURL, includingPropertiesForKeys: [.isDirectoryKey]
		)
		.sorted { $0.lastPathComponent < $1.lastPathComponent }
		.compactMap { url in
			let name = url.lastPathComponent
			guard try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true,
				name.range(of: #"^[A-Z][A-Za-z0-9]*$"#, options: .regularExpression) != nil
			else { return nil }
			let roles = Role.allCases.filter { role in
				let sourceDirectory = url.appending(path: role.directory)
				let files = manager.enumerator(
					at: sourceDirectory, includingPropertiesForKeys: [.isRegularFileKey]
				)
				while let file = files?.nextObject() as? URL {
					if file.lastPathComponent.hasPrefix(".") {
						files?.skipDescendants()
					} else if file.pathExtension == "swift",
						(try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
					{
						return true
					}
				}
				return false
			}
			return Module(layer: layer, name: name, url: url, roles: roles)
		}
	}
}

private func emitModules(_ modules: [Module]) -> String {
	var lines =
		generatedHeader + [
			"import Foundation", "import ProjectDescription", "import TargetPlugin", "",
			"public enum Module: String, ModuleAppType {",
			"\tcase App",
			"\tpublic var name: String { rawValue }",
			"}", "",
			"extension ModuleAppType where Self == Module {",
			"\tpublic static var app: Module { .App }",
			"}", "",
		]
	for layer in layers {
		let entries = modules.filter { $0.layer == layer }
		guard !entries.isEmpty else { continue }
		lines += [
			"public extension Module {", "\tenum \(layer): String, CaseIterable, Module\(layer)Type {",
		]
		lines += entries.map { "\t\tcase \($0.name)" }
		lines += ["\t\tpublic var name: String { rawValue }", "\t}", "}", ""]
		lines += ["extension Module\(layer)Type where Self == Module.\(layer) {"]
		lines += entries.map {
			"\tpublic static var \($0.key): Module.\(layer) { .\($0.name) }"
		}
		lines += ["}", ""]
	}
	return lines.joined(separator: "\n")
}

private func emitTarget(helper: String, key: String, property: String, role: Role) -> String {
	let name = property + role.rawValue
	return """
		extension Target {
		\tpublic static var \(name): Target {
		\t\t.\(helper)(
		\t\t\t\(role.label): .\(key),
		\t\t\tfactory: .init(
		\t\t\t\tdestinations: .\(name)Destinations,
		\t\t\t\tbundlePrefix: .\(name)BundlePrefix,
		\t\t\t\tdeploymentTargets: .\(name)DeploymentTargets,
		\t\t\t\tinfoPlist: .\(name)InfoPlist,
		\t\t\t\tscripts: .\(name)TargetScripts,
		\t\t\t\tdependencies: .\(name)Dependencies,
		\t\t\t\tsettings: .\(name)Settings,
		\t\t\t\tcoreDataModels: .\(name)CoreDataModels
		\t\t\t)
		\t\t)
		\t}
		}

		extension TargetReference {
		\tpublic static var \(name): TargetReference {
		\t\t.\(helper)(\(role.label): .\(key))
		\t}
		}
		"""
}

private func emitTargets(_ definitions: [String]) -> String {
	(generatedHeader + ["import ProjectDescription", "import TargetPlugin", ""])
		.joined(separator: "\n") + "\n" + definitions.joined(separator: "\n\n") + "\n"
}

private func emitProject(_ module: Module) -> String {
	let targets = module.roles.map { "\t\t.\(module.property + $0.rawValue)," }
	let buildTargets = module.roles.filter { $0 == .implementation || $0 == .interface }
		.map { ".\(module.property + $0.rawValue)" }
		.joined(separator: ", ")
	var lines =
		generatedHeader + [
			"import ConfigurationPlugin", "import ProjectDescription", "import ProjectDescriptionHelpers",
			"",
			"let project = Project(",
			"\tname: \"\(module.projectName)\",",
			"\toptions: .options(",
			"\t\tautomaticSchemesOptions: .disabled,",
			"\t\ttextSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)",
			"\t),",
			"\tsettings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),",
			"\ttargets: [",
		]
	lines += targets
	lines += [
		"\t],",
		"\tschemes: [",
		"\t\t.scheme(",
		"\t\t\tname: \"\(module.projectName)\",",
		"\t\t\tshared: true,",
		"\t\t\tbuildAction: .buildAction(targets: [\(buildTargets)])",
	]
	if module.roles.contains(.tests) {
		lines[lines.count - 1] += ","
		lines += [
			"\t\t\ttestAction: .targets(",
			"\t\t\t\t[.testableTarget(target: .\(module.property)Tests)],",
			"\t\t\t\tconfiguration: .debug,",
			"\t\t\t\toptions: .options(coverage: true)",
			"\t\t\t)",
		]
	}
	return (lines + ["\t\t)", "\t]", ")", ""]).joined(separator: "\n")
}

private func emitTargetsAggregate(targetNames: [String]) -> String {
	var l: [String] = []
	l.append(contentsOf: generatedHeader)
	l.append("import Foundation")
	l.append("import ProjectDescription")
	l.append("import TargetPlugin")
	l.append("")
	l.append("public extension Destinations {")
	for n in targetNames {
		l.append("\tstatic var \(n)Destinations: Destinations { environment.destinations }")
	}
	l.append("}")
	l.append("")
	l.append("public extension DeploymentTargets {")
	for n in targetNames {
		l.append(
			"\tstatic var \(n)DeploymentTargets: DeploymentTargets { environment.deploymentTargets }")
	}
	l.append("}")
	l.append("")
	l.append("public protocol TargetDependencies {")
	for n in targetNames { l.append("\tstatic var \(n)Dependencies: [TargetDependency] { get }") }
	l.append("}")
	l.append("")
	l.append("public extension TargetDependencies {")
	for n in targetNames { l.append("\tstatic var \(n)Dependencies: [TargetDependency] { [] }") }
	l.append("}")
	l.append("")
	l.append("public protocol InfoPlists {")
	for n in targetNames { l.append("\tstatic var \(n)InfoPlist: InfoPlist { get }") }
	l.append("}")
	l.append("")
	l.append("public extension InfoPlists {")
	for n in targetNames {
		l.append("\tstatic var \(n)InfoPlist: InfoPlist { .extendingDefault(with: [:]) }")
	}
	l.append("}")
	l.append("")
	l.append("public protocol BundlePrefixes {")
	for n in targetNames { l.append("\tstatic var \(n)BundlePrefix: String { get }") }
	l.append("}")
	l.append("")
	l.append("public extension BundlePrefixes {")
	for n in targetNames {
		l.append("\tstatic var \(n)BundlePrefix: String { environment.organizationName }")
	}
	l.append("}")
	l.append("")
	l.append("public protocol TargetSettings {")
	for n in targetNames { l.append("\tstatic var \(n)Settings: Settings? { get }") }
	l.append("}")
	l.append("")
	l.append("public extension TargetSettings {")
	for n in targetNames { l.append("\tstatic var \(n)Settings: Settings? { nil }") }
	l.append("}")
	l.append("")
	l.append("public protocol TargetScripts {")
	for n in targetNames { l.append("\tstatic var \(n)TargetScripts: [TargetScript] { get }") }
	l.append("}")
	l.append("")
	l.append("public extension TargetScripts {")
	for n in targetNames { l.append("\tstatic var \(n)TargetScripts: [TargetScript] { [] }") }
	l.append("}")
	l.append("")
	l.append("public protocol CoreDataModels {")
	for n in targetNames { l.append("\tstatic var \(n)CoreDataModels: [CoreDataModel] { get }") }
	l.append("}")
	l.append("")
	l.append("public extension CoreDataModels {")
	for n in targetNames { l.append("\tstatic var \(n)CoreDataModels: [CoreDataModel] { [] }") }
	l.append("}")
	l.append("")
	return l.joined(separator: "\n")
}

private func write(_ value: String, to url: URL) throws {
	guard (try? String(contentsOf: url, encoding: .utf8)) != value else { return }
	try value.write(to: url, atomically: true, encoding: .utf8)
}

private func sync(_ entries: [Module]) throws {
	let manager = FileManager.default
	let modules = entries.filter { !$0.roles.isEmpty }
	let targetsURL = helpersURL.appending(path: ".generated/Targets")
	try manager.createDirectory(at: targetsURL, withIntermediateDirectories: true)
	try write(emitModules(modules), to: helpersURL.appending(path: "Modules.swift"))
	try write(
		emitTargetsAggregate(
			targetNames: ["app"]
				+ modules.flatMap { module in
					module.roles.map { module.property + $0.rawValue }
				}),
		to: helpersURL.appending(path: "Targets.swift")
	)
	try write(
		emitTargets([emitTarget(helper: "app", key: "app", property: "app", role: .implementation)]),
		to: targetsURL.appending(path: "Target+App.swift")
	)
	for module in modules {
		let definitions = module.roles.map { role in
			emitTarget(helper: module.helper, key: module.key, property: module.property, role: role)
		}
		try write(
			emitTargets(definitions),
			to: targetsURL.appending(path: "Target+\(module.projectName).swift")
		)
		let project = module.url.appending(path: "Project.swift")
		if !manager.fileExists(atPath: project.path)
			|| (try? String(contentsOf: project, encoding: .utf8).hasPrefix(generatedHeader[0])) == true
		{
			try write(emitProject(module), to: project)
		}
	}
	for module in entries where module.roles.isEmpty {
		let project = module.url.appending(path: "Project.swift")
		if (try? String(contentsOf: project, encoding: .utf8).hasPrefix(generatedHeader[0])) == true {
			try manager.removeItem(at: project)
		}
	}
	let expected = Set(["Target+App.swift"] + modules.map { "Target+\($0.projectName).swift" })
	for filename in try manager.contentsOfDirectory(atPath: targetsURL.path)
	where filename.hasPrefix("Target+") && filename.hasSuffix(".swift")
		&& !expected.contains(filename)
	{
		try manager.removeItem(at: targetsURL.appending(path: filename))
	}
}

do {
	let entries = try modules()
	switch CommandLine.arguments.dropFirst().first {
	case "--list-build-schemes":
		print(entries.filter { !$0.roles.isEmpty }.map(\.projectName).joined(separator: "\n"))
	case "--list-test-schemes":
		print(
			(entries.filter { $0.roles.contains(.tests) }.map(\.projectName) + ["AppTests"])
				.joined(separator: "\n"))
	case nil:
		try sync(entries)
	default:
		FileHandle.standardError.write(Data("Unknown module sync option\n".utf8))
		exit(EXIT_FAILURE)
	}
} catch {
	FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
	exit(EXIT_FAILURE)
}
