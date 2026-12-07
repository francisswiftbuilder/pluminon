// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "SharedRepositoryState",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.sharedRepositoryStateInterface,
	],
	schemes: [
		.scheme(
			name: "SharedRepositoryState",
			shared: true,
			buildAction: .buildAction(targets: [.sharedRepositoryStateInterface])
		)
	]
)
