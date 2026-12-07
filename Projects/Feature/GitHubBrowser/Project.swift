// AUTO-GENERATED. DO NOT EDIT.
import ConfigurationPlugin
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project(
	name: "FeatureGitHubBrowser",
	options: .options(
		automaticSchemesOptions: .disabled,
		textSettings: .textSettings(usesTabs: true, indentWidth: 2, tabWidth: 2)
	),
	settings: .settings(base: baseSettings, configurations: ConfigurationType.configurations()),
	targets: [
		.featureGitHubBrowser,
		.featureGitHubBrowserInterface,
	],
	schemes: [
		.scheme(
			name: "FeatureGitHubBrowser",
			shared: true,
			buildAction: .buildAction(targets: [.featureGitHubBrowser, .featureGitHubBrowserInterface])
		)
	]
)
