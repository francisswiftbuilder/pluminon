// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryReferences",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryReferences,
		.domainRepositoryReferencesInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryReferences",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryReferences, .domainRepositoryReferencesInterface])
		)
	]
)
