// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryPersistence",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryPersistence,
		.dataRepositoryPersistenceInterface,
		.dataRepositoryPersistenceTests,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryPersistence",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryPersistence, .dataRepositoryPersistenceInterface]),
			testAction: .targets(
				[.testableTarget(target: .dataRepositoryPersistenceTests)],
				configuration: .debug,
				options: .options(coverage: true)
			)
		)
	]
)
