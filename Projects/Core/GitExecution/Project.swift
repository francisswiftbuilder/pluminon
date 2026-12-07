// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "CoreGitExecution",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.coreGitExecution,
		.coreGitExecutionInterface,
		.coreGitExecutionTests,
	],
	schemes: [
		.scheme(
			name: "CoreGitExecution",
			shared: true,
			buildAction: .buildAction(targets: [.coreGitExecution, .coreGitExecutionInterface]),
			testAction: .targets(
				[.testableTarget(target: .coreGitExecutionTests)],
				configuration: .debug,
				options: .options(coverage: true)
			)
		)
	]
)
