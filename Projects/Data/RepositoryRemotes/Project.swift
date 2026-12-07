// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryRemotes",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryRemotes,
		.dataRepositoryRemotesInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryRemotes",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryRemotes, .dataRepositoryRemotesInterface])
		)
	]
)
