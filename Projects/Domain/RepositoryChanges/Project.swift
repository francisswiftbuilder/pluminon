// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryChanges",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryChanges,
		.domainRepositoryChangesInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryChanges",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryChanges, .domainRepositoryChangesInterface])
		)
	]
)
