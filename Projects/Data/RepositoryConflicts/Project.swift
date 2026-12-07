// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryConflicts",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryConflicts,
		.dataRepositoryConflictsInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryConflicts",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryConflicts, .dataRepositoryConflictsInterface])
		)
	]
)
