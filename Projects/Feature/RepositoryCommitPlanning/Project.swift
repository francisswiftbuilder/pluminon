// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositoryCommitPlanning",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositoryCommitPlanning,
		.featureRepositoryCommitPlanningInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositoryCommitPlanning",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositoryCommitPlanning, .featureRepositoryCommitPlanningInterface])
		)
	]
)
