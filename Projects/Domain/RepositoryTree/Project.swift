// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryTree",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryTree,
		.domainRepositoryTreeInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryTree",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryTree, .domainRepositoryTreeInterface])
		)
	]
)
