// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "CoreRepositorySearch",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.coreRepositorySearch,
		.coreRepositorySearchInterface,
		.coreRepositorySearchTests,
	],
	schemes: [
		.scheme(
			name: "CoreRepositorySearch",
			shared: true,
			buildAction: .buildAction(targets: [.coreRepositorySearch, .coreRepositorySearchInterface]),
			testAction: .targets(
				[.testableTarget(target: .coreRepositorySearchTests)],
				configuration: .debug,
				options: .options(coverage: true)
			)
		)
	]
)
