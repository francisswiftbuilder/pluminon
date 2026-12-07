// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryOpening",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryOpening,
		.dataRepositoryOpeningInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryOpening",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryOpening, .dataRepositoryOpeningInterface])
		)
	]
)
