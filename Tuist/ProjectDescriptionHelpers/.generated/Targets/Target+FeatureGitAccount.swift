// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureGitAccount: Target {
		.feature(
			implements: .gitAccount,
			factory: .init(
				destinations: .featureGitAccountDestinations,
				bundlePrefix: .featureGitAccountBundlePrefix,
				deploymentTargets: .featureGitAccountDeploymentTargets,
				infoPlist: .featureGitAccountInfoPlist,
				scripts: .featureGitAccountTargetScripts,
				dependencies: .featureGitAccountDependencies,
				settings: .featureGitAccountSettings,
				coreDataModels: .featureGitAccountCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureGitAccount: TargetReference {
		.feature(implements: .gitAccount)
	}
}

extension Target {
	public static var featureGitAccountInterface: Target {
		.feature(
			interface: .gitAccount,
			factory: .init(
				destinations: .featureGitAccountInterfaceDestinations,
				bundlePrefix: .featureGitAccountInterfaceBundlePrefix,
				deploymentTargets: .featureGitAccountInterfaceDeploymentTargets,
				infoPlist: .featureGitAccountInterfaceInfoPlist,
				scripts: .featureGitAccountInterfaceTargetScripts,
				dependencies: .featureGitAccountInterfaceDependencies,
				settings: .featureGitAccountInterfaceSettings,
				coreDataModels: .featureGitAccountInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureGitAccountInterface: TargetReference {
		.feature(interface: .gitAccount)
	}
}
