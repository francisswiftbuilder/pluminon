// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "DomainRepositoryCommit",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.domainRepositoryCommit,
		.domainRepositoryCommitInterface,
	],
	schemes: [
		.scheme(
			name: "DomainRepositoryCommit",
			shared: true,
			buildAction: .buildAction(targets: [.domainRepositoryCommit, .domainRepositoryCommitInterface])
		)
	]
)
