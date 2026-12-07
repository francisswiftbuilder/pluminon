// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryOperations",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryOperations,
		.dataRepositoryOperationsInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryOperations",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryOperations, .dataRepositoryOperationsInterface])
		)
	]
)
