// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositoryCommit",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositoryCommit,
		.featureRepositoryCommitInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositoryCommit",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositoryCommit, .featureRepositoryCommitInterface])
		)
	]
)
