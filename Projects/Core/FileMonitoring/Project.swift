// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "CoreFileMonitoring",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.coreFileMonitoring,
		.coreFileMonitoringInterface,
		.coreFileMonitoringTests,
	],
	schemes: [
		.scheme(
			name: "CoreFileMonitoring",
			shared: true,
			buildAction: .buildAction(targets: [.coreFileMonitoring, .coreFileMonitoringInterface]),
			testAction: .targets(
				[.testableTarget(target: .coreFileMonitoringTests)],
				configuration: .debug,
				options: .options(coverage: true)
			)
		)
	]
)
