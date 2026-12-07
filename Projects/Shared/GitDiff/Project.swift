// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "SharedGitDiff",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.sharedGitDiffInterface,
	],
	schemes: [
		.scheme(
			name: "SharedGitDiff",
			shared: true,
			buildAction: .buildAction(targets: [.sharedGitDiffInterface])
		)
	]
)
