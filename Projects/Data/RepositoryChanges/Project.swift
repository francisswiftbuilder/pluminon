// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryChanges",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryChanges,
		.dataRepositoryChangesInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryChanges",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryChanges, .dataRepositoryChangesInterface])
		)
	]
)
