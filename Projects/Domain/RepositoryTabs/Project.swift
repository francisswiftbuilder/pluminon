// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryTabs",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryTabs,
		.domainRepositoryTabsInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryTabs",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryTabs, .domainRepositoryTabsInterface])
		)
	]
)
