// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureRepositorySidebar",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureRepositorySidebar,
		.featureRepositorySidebarInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureRepositorySidebar",
			shared: true,
			buildAction: .buildAction(targets: [.featureRepositorySidebar, .featureRepositorySidebarInterface])
		)
	]
)
