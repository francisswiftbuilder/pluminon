// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryContent",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryContent,
		.domainRepositoryContentInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryContent",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryContent, .domainRepositoryContentInterface])
		)
	]
)
