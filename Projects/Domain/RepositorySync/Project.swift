// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositorySync",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositorySync,
		.domainRepositorySyncInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositorySync",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositorySync, .domainRepositorySyncInterface])
		)
	]
)
