// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryDiff",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryDiff,
		.domainRepositoryDiffInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryDiff",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryDiff, .domainRepositoryDiffInterface])
		)
	]
)
