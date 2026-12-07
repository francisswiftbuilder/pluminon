// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositoryChangesDiff",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositoryChangesDiff,
		.featureRepositoryChangesDiffInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositoryChangesDiff",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositoryChangesDiff, .featureRepositoryChangesDiffInterface])
		)
	]
)
