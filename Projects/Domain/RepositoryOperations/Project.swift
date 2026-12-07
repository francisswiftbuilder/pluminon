// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryOperations",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryOperations,
		.domainRepositoryOperationsInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryOperations",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryOperations, .domainRepositoryOperationsInterface])
		)
	]
)
