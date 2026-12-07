// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositoryReferences",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositoryReferences,
		.featureRepositoryReferencesInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositoryReferences",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositoryReferences, .featureRepositoryReferencesInterface])
		)
	]
)
