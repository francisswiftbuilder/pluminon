// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreGitCredential: Target {
		.core(
			implements: .gitCredential,
			factory: .init(
				destinations: .coreGitCredentialDestinations,
				bundlePrefix: .coreGitCredentialBundlePrefix,
				deploymentTargets: .coreGitCredentialDeploymentTargets,
				infoPlist: .coreGitCredentialInfoPlist,
				scripts: .coreGitCredentialTargetScripts,
				dependencies: .coreGitCredentialDependencies,
				settings: .coreGitCredentialSettings,
				coreDataModels: .coreGitCredentialCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreGitCredential: TargetReference {
		.core(implements: .gitCredential)
	}
}

extension Target {
	public static var coreGitCredentialInterface: Target {
		.core(
			interface: .gitCredential,
			factory: .init(
				destinations: .coreGitCredentialInterfaceDestinations,
				bundlePrefix: .coreGitCredentialInterfaceBundlePrefix,
				deploymentTargets: .coreGitCredentialInterfaceDeploymentTargets,
				infoPlist: .coreGitCredentialInterfaceInfoPlist,
				scripts: .coreGitCredentialInterfaceTargetScripts,
				dependencies: .coreGitCredentialInterfaceDependencies,
				settings: .coreGitCredentialInterfaceSettings,
				coreDataModels: .coreGitCredentialInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreGitCredentialInterface: TargetReference {
		.core(interface: .gitCredential)
	}
}

extension Target {
	public static var coreGitCredentialTests: Target {
		.core(
			tests: .gitCredential,
			factory: .init(
				destinations: .coreGitCredentialTestsDestinations,
				bundlePrefix: .coreGitCredentialTestsBundlePrefix,
				deploymentTargets: .coreGitCredentialTestsDeploymentTargets,
				infoPlist: .coreGitCredentialTestsInfoPlist,
				scripts: .coreGitCredentialTestsTargetScripts,
				dependencies: .coreGitCredentialTestsDependencies,
				settings: .coreGitCredentialTestsSettings,
				coreDataModels: .coreGitCredentialTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreGitCredentialTests: TargetReference {
		.core(tests: .gitCredential)
	}
}
