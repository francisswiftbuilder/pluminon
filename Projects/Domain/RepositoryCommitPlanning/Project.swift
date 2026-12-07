// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryCommitPlanning",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryCommitPlanning,
		.domainRepositoryCommitPlanningInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryCommitPlanning",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryCommitPlanning, .domainRepositoryCommitPlanningInterface])
		)
	]
)
