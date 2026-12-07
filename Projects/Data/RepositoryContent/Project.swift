// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryContent",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryContent,
		.dataRepositoryContentInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryContent",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryContent, .dataRepositoryContentInterface])
		)
	]
)
