// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryRemotes",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryRemotes,
		.domainRepositoryRemotesInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryRemotes",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryRemotes, .domainRepositoryRemotesInterface])
		)
	]
)
