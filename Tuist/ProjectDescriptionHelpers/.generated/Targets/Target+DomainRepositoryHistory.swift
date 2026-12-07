// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryHistoryInterface: Target {
		.domain(
			interface: .repositoryHistory,
			factory: .init(
				destinations: .domainRepositoryHistoryInterfaceDestinations,
				bundlePrefix: .domainRepositoryHistoryInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryHistoryInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryHistoryInterfaceInfoPlist,
				scripts: .domainRepositoryHistoryInterfaceTargetScripts,
				dependencies: .domainRepositoryHistoryInterfaceDependencies,
				settings: .domainRepositoryHistoryInterfaceSettings,
				coreDataModels: .domainRepositoryHistoryInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryHistoryInterface: TargetReference {
		.domain(interface: .repositoryHistory)
	}
}
