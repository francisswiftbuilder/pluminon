// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "CoreRuntimeConfiguration",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.coreRuntimeConfiguration,
		.coreRuntimeConfigurationInterface,
	],
	schemes: [
		.scheme(
			name: "CoreRuntimeConfiguration",
			shared: true,
			buildAction: .buildAction(targets: [.coreRuntimeConfiguration, .coreRuntimeConfigurationInterface])
		)
	]
)
