// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryStashes",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryStashes,
		.domainRepositoryStashesInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryStashes",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryStashes, .domainRepositoryStashesInterface])
		)
	]
)
