// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositoryConflicts",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositoryConflicts,
		.featureRepositoryConflictsInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositoryConflicts",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositoryConflicts, .featureRepositoryConflictsInterface])
		)
	]
)
