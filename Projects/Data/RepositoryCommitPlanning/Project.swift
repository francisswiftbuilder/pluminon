// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataRepositoryCommitPlanning",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataRepositoryCommitPlanning,
		.dataRepositoryCommitPlanningInterface,
	],
	schemes: [
		.scheme(
			name: "DataRepositoryCommitPlanning",
			shared: true,
			buildAction: .buildAction(targets: [.dataRepositoryCommitPlanning, .dataRepositoryCommitPlanningInterface])
		)
	]
)
