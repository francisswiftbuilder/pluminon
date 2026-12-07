// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataGitHub",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataGitHub,
		.dataGitHubInterface,
		.dataGitHubTests,
	],
	schemes: [
		.scheme(
			name: "DataGitHub",
			shared: true,
			buildAction: .buildAction(targets: [.dataGitHub, .dataGitHubInterface]),
			testAction: .targets(
				[.testableTarget(target: .dataGitHubTests)],
				configuration: .debug,
				options: .options(coverage: true)
			)
		)
	]
)
