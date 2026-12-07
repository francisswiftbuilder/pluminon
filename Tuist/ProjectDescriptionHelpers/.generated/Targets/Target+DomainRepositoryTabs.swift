// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryTabs: Target {
		.domain(
			implements: .repositoryTabs,
			factory: .init(
				destinations: .domainRepositoryTabsDestinations,
				bundlePrefix: .domainRepositoryTabsBundlePrefix,
				deploymentTargets: .domainRepositoryTabsDeploymentTargets,
				infoPlist: .domainRepositoryTabsInfoPlist,
				scripts: .domainRepositoryTabsTargetScripts,
				dependencies: .domainRepositoryTabsDependencies,
				settings: .domainRepositoryTabsSettings,
				coreDataModels: .domainRepositoryTabsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryTabs: TargetReference {
		.domain(implements: .repositoryTabs)
	}
}

extension Target {
	public static var domainRepositoryTabsInterface: Target {
		.domain(
			interface: .repositoryTabs,
			factory: .init(
				destinations: .domainRepositoryTabsInterfaceDestinations,
				bundlePrefix: .domainRepositoryTabsInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryTabsInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryTabsInterfaceInfoPlist,
				scripts: .domainRepositoryTabsInterfaceTargetScripts,
				dependencies: .domainRepositoryTabsInterfaceDependencies,
				settings: .domainRepositoryTabsInterfaceSettings,
				coreDataModels: .domainRepositoryTabsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryTabsInterface: TargetReference {
		.domain(interface: .repositoryTabs)
	}
}
