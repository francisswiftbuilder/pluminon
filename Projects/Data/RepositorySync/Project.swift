// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositorySync",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositorySync,
		.dataRepositorySyncInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositorySync",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositorySync, .dataRepositorySyncInterface])
		)
	]
)
