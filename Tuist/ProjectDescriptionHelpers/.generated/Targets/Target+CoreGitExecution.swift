// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreGitExecution: Target {
		.core(
			implements: .gitExecution,
			factory: .init(
				destinations: .coreGitExecutionDestinations,
				bundlePrefix: .coreGitExecutionBundlePrefix,
				deploymentTargets: .coreGitExecutionDeploymentTargets,
				infoPlist: .coreGitExecutionInfoPlist,
				scripts: .coreGitExecutionTargetScripts,
				dependencies: .coreGitExecutionDependencies,
				settings: .coreGitExecutionSettings,
				coreDataModels: .coreGitExecutionCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreGitExecution: TargetReference {
		.core(implements: .gitExecution)
	}
}

extension Target {
	public static var coreGitExecutionInterface: Target {
		.core(
			interface: .gitExecution,
			factory: .init(
				destinations: .coreGitExecutionInterfaceDestinations,
				bundlePrefix: .coreGitExecutionInterfaceBundlePrefix,
				deploymentTargets: .coreGitExecutionInterfaceDeploymentTargets,
				infoPlist: .coreGitExecutionInterfaceInfoPlist,
				scripts: .coreGitExecutionInterfaceTargetScripts,
				dependencies: .coreGitExecutionInterfaceDependencies,
				settings: .coreGitExecutionInterfaceSettings,
				coreDataModels: .coreGitExecutionInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreGitExecutionInterface: TargetReference {
		.core(interface: .gitExecution)
	}
}

extension Target {
	public static var coreGitExecutionTests: Target {
		.core(
			tests: .gitExecution,
			factory: .init(
				destinations: .coreGitExecutionTestsDestinations,
				bundlePrefix: .coreGitExecutionTestsBundlePrefix,
				deploymentTargets: .coreGitExecutionTestsDeploymentTargets,
				infoPlist: .coreGitExecutionTestsInfoPlist,
				scripts: .coreGitExecutionTestsTargetScripts,
				dependencies: .coreGitExecutionTestsDependencies,
				settings: .coreGitExecutionTestsSettings,
				coreDataModels: .coreGitExecutionTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreGitExecutionTests: TargetReference {
		.core(tests: .gitExecution)
	}
}
