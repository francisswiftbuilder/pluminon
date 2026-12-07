// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryOpening",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryOpeningInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryOpening",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryOpeningInterface])
		)
	]
)
