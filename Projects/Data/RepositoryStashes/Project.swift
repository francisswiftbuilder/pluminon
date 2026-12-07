// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryStashes",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryStashes,
		.dataRepositoryStashesInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryStashes",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryStashes, .dataRepositoryStashesInterface])
		)
	]
)
