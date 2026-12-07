// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DataCommitIntelligence",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.dataCommitIntelligence,
		.dataCommitIntelligenceInterface,
		.dataCommitIntelligenceTests,
	],
	schemes: [
		.scheme(
			name: "DataCommitIntelligence",
			shared: true,
			buildAction: .buildAction(targets: [.dataCommitIntelligence, .dataCommitIntelligenceInterface]),
			testAction: .targets(
				[.testableTarget(target: .dataCommitIntelligenceTests)],
				configuration: .debug,
				options: .options(coverage: true)
			)
		)
	]
)
