// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryDiff",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryDiff,
		.dataRepositoryDiffInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryDiff",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryDiff, .dataRepositoryDiffInterface])
		)
	]
)
