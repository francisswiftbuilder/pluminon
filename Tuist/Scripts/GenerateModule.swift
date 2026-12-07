import Foundation

private let layers = ["Feature", "Domain", "Data", "Core", "Shared"]

private func input(_ prompt: String) -> String {
	print(prompt, terminator: " ")
	return (readLine() ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
}

private func fail(_ message: String) -> Never {
	FileHandle.standardError.write(Data("\(message)\n".utf8))
	exit(EXIT_FAILURE)
}

private func scaffold(_ target: String, layer: String, name: String) throws {
	let process = Process()
	process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
	process.arguments = ["tuist", "scaffold", target, "--layer", layer, "--name", name]
	try process.run()
	process.waitUntilExit()
	guard process.terminationStatus == 0 else {
		fail("Tuist could not scaffold the \(target) target.")
	}
}

let choices = layers.enumerated().map { "\($0.offset + 1). \($0.element)" }
print(choices.joined(separator: "\n"))
guard let selection = Int(input("Layer:")), (1...layers.count).contains(selection) else {
	fail("Select a layer from the list.")
}
let layer = layers[selection - 1]
let name = input("Module name:")
guard name.range(of: #"^[A-Z][A-Za-z0-9]*$"#, options: .regularExpression) != nil else {
	fail("Enter a module name in UpperCamelCase.")
}
let destination = URL(fileURLWithPath: "Projects").appending(path: "\(layer)/\(name)")
guard !FileManager.default.fileExists(atPath: destination.path) else {
	fail("A module already exists at \(destination.relativePath).")
}
let hasTests = layer != "Shared" && input("Add unit tests? (y/N)").lowercased() == "y"
do {
	try scaffold("Interface", layer: layer, name: name)
	if layer != "Shared" { try scaffold("Sources", layer: layer, name: name) }
	if hasTests { try scaffold("Tests", layer: layer, name: name) }
} catch {
	fail(error.localizedDescription)
}
