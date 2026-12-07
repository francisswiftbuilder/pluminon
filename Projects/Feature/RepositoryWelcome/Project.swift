// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositoryWelcome",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositoryWelcome,
		.featureRepositoryWelcomeInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositoryWelcome",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositoryWelcome, .featureRepositoryWelcomeInterface])
		)
	]
)
