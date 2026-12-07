// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataGitProcess",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataGitProcess,
		.dataGitProcessInterface,
	],
	schemes: [
		.scheme(
			name: "DataGitProcess",
			shared: true,
			buildAction: .buildAction(targets: [.dataGitProcess, .dataGitProcessInterface])
		)
	]
)
