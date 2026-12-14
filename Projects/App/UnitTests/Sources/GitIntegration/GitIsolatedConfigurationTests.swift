import DataGitProcessInterface
import Foundation
import SharedGitErrorInterface
import Testing

@testable import CoreGitCredential
@testable import DataGitProcess

struct GitIsolatedConfigurationTests {
	@Test
	func testNetworkOperationsIgnoreGlobalAndURLSpecificAuthenticationSettings() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		let settings = [
			"http.extraHeader": "Authorization: Basic external-account",
			"http.https://github.com/.extraHeader": "Authorization: Basic repository-account",
			"http.cookieFile": "/external/cookies",
			"http.https://github.com/.cookieFile": "/repository/cookies",
			"http.proactiveAuth": "basic",
			"http.https://github.com/.proactiveAuth": "basic",
		]
		for (key, value) in settings {
			_ = try await runner.requestRun(
				arguments: ["config", "--local", key, value], at: repositoryURL)
		}

		for (key, expected) in [
			"http.extraHeader": "", "http.cookieFile": "", "http.proactiveAuth": "none",
		] {
			let result = try await runner.requestRun(
				arguments: ["config", "--get-urlmatch", key, "https://github.com/owner/repo"],
				at: repositoryURL,
				acceptedTerminationStatuses: [0, 1],
				isNetworkOperation: true
			)
			#expect(result.standardOutput.trimmingCharacters(in: .newlines) == expected)
		}
		for (key, value) in settings {
			let result = try await runner.requestRun(
				arguments: ["config", "--local", "--get", key], at: repositoryURL)
			#expect(result.standardOutput.trimmingCharacters(in: .newlines) == value)
		}
	}

	@Test
	func testNetworkOperationsUsePrivateHomeForNetrcAndCurlConfiguration() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let configURL = repositoryURL.appending(path: ".git/app.config")
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: configURL),
			credentialStore: GitCredentialPersistingStub()
		)
		let result = try await runner.requestRun(
			arguments: [
				"-c", "alias.home=!printf '%s\\n' \"$HOME\" \"$CURL_HOME\" \"$XDG_CONFIG_HOME\"", "home",
			],
			at: repositoryURL,
			environment: ["HOME": "/external/home", "CURL_HOME": "/external/curl"],
			isNetworkOperation: true
		)
		let paths = result.standardOutput.split(separator: "\n").map(String.init)
		#expect(paths.count == 3)
		#expect(paths.first != "/external/home")
		#expect(paths.first == paths.dropFirst().first)
		#expect(paths.allSatisfy { $0.hasPrefix(configURL.deletingLastPathComponent().path) })
	}

	@Test
	func testExistingRemoteWithEmbeddedCredentialsIsRejectedBeforeFetch() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		_ = try await runner.requestRun(
			arguments: [
				"config", "remote.origin.url", "https://external:secret@127.0.0.1:1/repo.git",
			], at: repositoryURL)
		let repository = GitRepositoryFixture(runner: runner)

		do {
			try await repository.sync.requestFetch(remote: "origin", at: repositoryURL)
			Issue.record("Expected an embedded credential rejection")
		} catch GitRepositoryError.invalidRemoteURL {}
	}

	@Test
	func testCloneRejectsCredentialsIntroducedByURLRewriting() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		_ = try await runner.requestRun(
			arguments: [
				"config", "url.https://external:secret@127.0.0.1:1/.insteadOf", "https://example.com/",
			], at: repositoryURL)
		let repository = GitRepositoryFixture(runner: runner)

		do {
			_ = try await repository.opening.requestCloneRepository(
				from: "https://example.com/repo.git", into: repositoryURL)
			Issue.record("Expected rewritten credentials to be rejected before cloning")
		} catch GitRepositoryError.invalidRemoteURL {}
		#expect(!(FileManager.default.fileExists(atPath: repositoryURL.appending(path: "repo").path)))
	}

	@Test
	func testConfiguredClientCertificateStopsBeforeTheNetworkCommandStarts() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		let markerURL = repositoryURL.appending(path: "network-started")
		_ = try await runner.requestRun(
			arguments: ["config", "http.https://github.com/.sslCert", "/external/client.pem"],
			at: repositoryURL)

		do {
			_ = try await runner.requestRun(
				arguments: ["-c", "alias.mark=!touch '\(markerURL.path)'", "mark"],
				at: repositoryURL, isNetworkOperation: true)
			Issue.record("Expected client certificate isolation guidance")
		} catch GitRepositoryError.authentication(let message) {
			#expect(message.contains("TLS client certificates"))
		}
		#expect(!(FileManager.default.fileExists(atPath: markerURL.path)))
	}

	@Test
	func testCredentialsInAuthenticationURLContextAreRejectedWithoutBeingReported() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		_ = try await runner.requestRun(
			arguments: [
				"config", "http.https://external:private-token@github.com/.extraHeader", "X-Example: value",
			], at: repositoryURL)

		do {
			_ = try await runner.requestRun(
				arguments: [
					"config", "--get-urlmatch", "http.extraHeader", "https://github.com/owner/repo",
				],
				at: repositoryURL, isNetworkOperation: true)
			Issue.record("Expected authentication context rejection")
		} catch GitRepositoryError.authentication(let message) {
			#expect(!(message.contains("private-token")))
			#expect(!(message.contains("external")))
		}
	}

	@Test
	func testIsolatedCloneCommitAndPushUseSavedIdentity() async throws {
		let directoryURL = try makeTemporaryDirectory()
		defer { try? FileManager.default.removeItem(at: directoryURL) }
		let configURL = directoryURL.appending(path: "app.config")
		try GitIdentityConfiguration(name: "Pluminon Author", email: "pluminon@example.com").save(
			to: configURL)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: configURL),
			credentialStore: GitCredentialPersistingStub()
		)
		let remoteURL = directoryURL.appending(path: "remote.git")
		_ = try await runner.requestRun(
			arguments: ["init", "--bare", "--initial-branch=main", remoteURL.path], at: directoryURL)
		let cloneDirectoryURL = directoryURL.appending(path: "checkouts")
		try FileManager.default.createDirectory(
			at: cloneDirectoryURL, withIntermediateDirectories: true)
		let repository = GitRepositoryFixture(runner: runner)
		let repositoryURL = try await repository.opening.requestCloneRepository(
			from: remoteURL.path, into: cloneDirectoryURL)
		try "First change\n".write(
			to: repositoryURL.appending(path: "README.md"), atomically: true, encoding: .utf8)
		try await repository.changes.requestStage(path: "README.md", at: repositoryURL)
		try await repository.commit.requestCommit(
			subject: "First commit", body: "Commit description", at: repositoryURL)
		try await repository.sync.requestPush(
			.setUpstream(remoteName: "origin", branchName: "main"), at: repositoryURL)

		let author = try await runner.requestRun(
			arguments: ["log", "-1", "--format=%an%n%ae%n%B"], at: remoteURL)
		#expect(
			author.standardOutput.trimmingCharacters(in: .newlines)
				== "Pluminon Author\npluminon@example.com\nFirst commit\n\nCommit description")
		let branch = try await repository.content.requestBranches(at: repositoryURL).first(
			where: \.isCurrent)
		#expect(branch?.upstream == "origin/main")
		let changes = try await repository.content.requestWorkingTreeChanges(at: repositoryURL)
		#expect(changes.isEmpty)
	}

	@Test
	func testMissingIdentityCanBeConfiguredAndCommitRetried() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let configURL = repositoryURL.appending(path: ".git/app.config")
		let repository = GitRepositoryFixture(
			runner: GitProcessRunner(
				configuration: GitProcessConfiguration(globalConfigurationURL: configURL),
				credentialStore: GitCredentialPersistingStub()
			)
		)
		try "Change\n".write(
			to: repositoryURL.appending(path: "README.md"), atomically: true, encoding: .utf8)
		try await repository.changes.requestStage(path: "README.md", at: repositoryURL)

		do {
			try await repository.commit.requestCommit(
				subject: "First commit", body: "", at: repositoryURL)
			Issue.record("Expected missing identity guidance")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("Settings → General → Commit Identity"))
		}
		let changes = try await repository.content.requestWorkingTreeChanges(at: repositoryURL)
		#expect(changes.filter(\.isStaged).map(\.path) == ["README.md"])
		try GitIdentityConfiguration(name: "Pluminon Author", email: "pluminon@example.com").save(
			to: configURL)
		try await repository.commit.requestCommit(
			subject: "First commit", body: "", at: repositoryURL)
		let commits = try await repository.history.requestCommitHistory(at: repositoryURL)
		#expect(commits.map(\.subject) == ["First commit"])
	}

	@Test
	func testHelperTerminationIsNotReportedAsInvalidCredentials() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: "app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		do {
			_ = try await runner.requestRun(
				arguments: [
					"-c",
					"alias.fail=!printf '%s\\n' 'error: PluminonAskPass credential get died of signal 9' 'fatal: could not read Username: terminal prompts disabled' >&2; exit 1",
					"fail",
				],
				at: repositoryURL
			)
			Issue.record("Expected helper execution failure")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("provisioning profile"))
			#expect(message.contains("died of signal 9"))
			#expect(!(message.contains("Check repository permissions")))
		}
	}

	@Test
	func testMissingRuntimeDoesNotFallBackToSystemGit() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				executableURL: repositoryURL.appending(path: "missing-git")),
			credentialStore: GitCredentialPersistingStub()
		)
		do {
			_ = try await runner.requestRun(arguments: ["status"], at: repositoryURL)
			Issue.record("Expected missing runtime error")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("runtime is missing"))
		}
	}

	@Test
	func testRuntimeOverridesInheritedHelperAndExecutablePaths() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				runtimeURL: repositoryURL,
				globalConfigurationURL: repositoryURL.appending(path: "app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		let result = try await runner.requestRun(
			arguments: [
				"-c", "alias.runtime=!printf '%s\\n' \"$GIT_EXEC_PATH\" \"$GIT_TEMPLATE_DIR\"", "runtime",
			],
			at: repositoryURL,
			environment: ["GIT_EXEC_PATH": "/external/git", "GIT_TEMPLATE_DIR": "/external/templates"]
		)
		#expect(
			result.standardOutput == repositoryURL.appending(path: "libexec/git-core").path + "\n"
				+ repositoryURL.appending(path: "share/git-core/templates").path + "\n")
	}

	@Test(arguments: [false, true])
	func bundledGitExposesStandardToolInstallationsToHooks(network: Bool) async throws {
		let url = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: url) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				runtimeURL: url.appending(path: "runtime"),
				globalConfigurationURL: url.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub())
		let result = try await runner.requestRun(
			arguments: ["-c", "alias.toolpath=!printf '%s' \"$PATH\"", "toolpath"],
			at: url, environment: ["PATH": "/custom/inherited"], isNetworkOperation: network)
		let paths = result.standardOutput.split(separator: ":")
		#expect(
			paths.prefix(2).map(String.init) == [
				url.appending(path: "runtime/libexec/git-core").path,
				url.appending(path: "runtime/bin").path,
			])
		#expect(!paths.contains("/custom/inherited"))
		#expect(paths.contains("/opt/homebrew/bin"))
		#expect(paths.contains("/usr/local/bin"))
		#expect(paths.contains { $0.hasSuffix("/.local/share/mise/shims") })
	}

	@Test
	func testBundledRuntimeExposesOnlyGitLFSToCheckoutHook() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let fileManager = FileManager.default
		let toolsURL = repositoryURL.appending(path: "External Tools", directoryHint: .isDirectory)
		try fileManager.createDirectory(at: toolsURL, withIntermediateDirectories: false)
		let executableURL = toolsURL.appending(path: "git-lfs")
		try "#!/bin/sh\nprintf '%s\\n' \"$@\" > lfs-hook-arguments\n".write(
			to: executableURL, atomically: true, encoding: .utf8)
		try fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executableURL.path)
		try fileManager.createSymbolicLink(
			at: toolsURL.appending(path: "pluminon-lfs-path-sentinel"),
			withDestinationURL: executableURL)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				runtimeURL: repositoryURL.appending(path: "runtime"),
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub(),
			lfsExecutableURLs: [toolsURL, executableURL]
		)
		_ = try await runner.requestRun(
			arguments: [
				"-c", "user.name=Pluminon", "-c", "user.email=pluminon@example.com", "commit",
				"--allow-empty", "-m", "Initial commit",
			], at: repositoryURL)
		let hooksURL = repositoryURL.appending(path: ".git/lfs-test-hooks", directoryHint: .isDirectory)
		try fileManager.createDirectory(at: hooksURL, withIntermediateDirectories: false)
		let hookURL = hooksURL.appending(path: "post-checkout")
		try """
		#!/bin/sh
		command -v git-lfs >/dev/null || exit 1
		if command -v pluminon-lfs-path-sentinel >/dev/null; then exit 1; fi
		exec git lfs post-checkout "$@"
		""".write(to: hookURL, atomically: true, encoding: .utf8)
		try fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: hookURL.path)

		let commit = try await runner.requestRun(arguments: ["rev-parse", "HEAD"], at: repositoryURL)
		let commitHash = commit.standardOutput.trimmingCharacters(in: .newlines)
		_ = try await runner.requestRun(
			arguments: ["-c", "core.hooksPath=\(hooksURL.path)", "switch", "--detach", "HEAD"],
			at: repositoryURL, environment: ["PATH": toolsURL.path])

		let hookArguments = try String(
			contentsOf: repositoryURL.appending(path: "lfs-hook-arguments"), encoding: .utf8)
		#expect(hookArguments == "post-checkout\n\(commitHash)\n\(commitHash)\n1\n")
	}

	@Test
	func testMissingGitLFSRejectsStagingInsteadOfStoringABinaryBlob() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runtimeURL = repositoryURL.appending(path: "runtime", directoryHint: .isDirectory)
		let runtimeBin = runtimeURL.appending(path: "bin", directoryHint: .isDirectory)
		try FileManager.default.createDirectory(at: runtimeBin, withIntermediateDirectories: true)
		let fallback = runtimeBin.appending(path: "git-lfs")
		try "#!/bin/sh\n: > lfs-fallback-was-called\nexit 23\n".write(
			to: fallback, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: fallback.path)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				runtimeURL: runtimeURL,
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub(), lfsExecutableURLs: [])
		try "*.bin filter=lfs -text\n".write(
			to: repositoryURL.appending(path: ".gitattributes"), atomically: true, encoding: .utf8)
		try Data([0, 1, 255]).write(to: repositoryURL.appending(path: "asset.bin"))

		do {
			_ = try await runner.requestRun(arguments: ["add", "asset.bin"], at: repositoryURL)
			Issue.record("Staging an LFS file without Git LFS should fail")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("Install git-lfs"))
		}
		let index = try await runner.requestRun(
			arguments: ["ls-files", "asset.bin"], at: repositoryURL)
		#expect(index.standardOutput.isEmpty)
		#expect(
			!FileManager.default.fileExists(
				atPath: repositoryURL.appending(path: "lfs-fallback-was-called").path))
	}

	@Test(
		.enabled(
			if: GitLFSExecutableScope.installationURLs.contains {
				FileManager.default.isExecutableFile(atPath: $0.path)
			}))
	func testIsolatedGitLFSStagesAPointerAndChecksOutTheOriginalBinary() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				runtimeURL: repositoryURL.appending(path: "runtime"),
				globalConfigurationURL: repositoryURL.appending(path: ".git/app.config")),
			credentialStore: GitCredentialPersistingStub())
		let assetURL = repositoryURL.appending(path: "asset.bin")
		let contents = Data([0, 1, 255])
		try "*.bin filter=lfs -text\n".write(
			to: repositoryURL.appending(path: ".gitattributes"), atomically: true, encoding: .utf8)
		try contents.write(to: assetURL)

		_ = try await runner.requestRun(
			arguments: ["add", ".gitattributes", "asset.bin"], at: repositoryURL)
		let blob = try await runner.requestRun(arguments: ["show", ":asset.bin"], at: repositoryURL)
		#expect(blob.standardOutput.hasPrefix("version https://git-lfs.github.com/spec/v1\n"))
		let override = try await runner.requestRun(
			arguments: ["config", "--local", "filter.lfs.smudge", "cat"], at: repositoryURL)
		#expect(override.terminationStatus == 0)
		let effective = try await runner.requestRun(
			arguments: ["config", "--get", "filter.lfs.smudge"], at: repositoryURL)
		#expect(effective.standardOutput == "cat\n")
		_ = try await runner.requestRun(
			arguments: ["config", "--local", "--unset", "filter.lfs.smudge"], at: repositoryURL)
		_ = try await runner.requestRun(
			arguments: ["config", "--local", "http.sslCert", "/fixture/client.pem"], at: repositoryURL)
		try FileManager.default.removeItem(at: assetURL)
		_ = try await runner.requestRun(
			arguments: ["checkout", "--", "asset.bin"], at: repositoryURL, allowsLFSDownloads: true)
		#expect(try Data(contentsOf: assetURL) == contents)
	}

	@Test
	func testAuthenticationFailurePreservesDetailsWithoutCredentials() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: "app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		do {
			_ = try await runner.requestRun(
				arguments: [
					"-c",
					"alias.fail=!printf '%s\\n' 'Authentication failed: organization approval required https://user:secret@example.com/repo ghp_fakeSecret authorization: Bearer fakeBearer password=fakePassword' >&2; exit 1",
					"fail",
				],
				at: repositoryURL
			)
			Issue.record("Expected authentication failure")
		} catch GitRepositoryError.authentication(let message) {
			#expect(message.contains("organization approval required"))
			#expect(message.contains("https://***@example.com/repo"))
			for secret in ["user:secret", "ghp_fakeSecret", "fakeBearer", "fakePassword"] {
				#expect(!(message.contains(secret)))
			}
		}
	}

	@Test
	func testIsolatedOperationsNeverOpenAnInteractiveEditor() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: "app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		let result = try await runner.requestRun(
			arguments: [
				"-c",
				"alias.editors=!printf '%s\\n' \"$GIT_EDITOR\" \"$GIT_SEQUENCE_EDITOR\" \"$GIT_MERGE_AUTOEDIT\"",
				"editors",
			],
			at: repositoryURL,
			environment: ["GIT_EDITOR": "external-editor"]
		)
		#expect(result.standardOutput == "/usr/bin/true\n/usr/bin/true\nno\n")
	}

	@Test
	func testIdentityQuotesRoundTripThroughGit() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let configURL = repositoryURL.appending(path: "app.config")
		let name = "User \"Quoted\" \\ Example"
		try GitIdentityConfiguration(name: name, email: "test@example.com").save(to: configURL)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: configURL),
			credentialStore: GitCredentialPersistingStub()
		)
		let result = try await runner.requestRun(
			arguments: ["config", "--global", "user.name"], at: repositoryURL)
		#expect(result.standardOutput.trimmingCharacters(in: .newlines) == name)
	}

	@Test
	func testAppConfigurationOverridesInheritedGlobalConfigAndRuntimeInjection() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let configURL = repositoryURL.appending(path: "app.config")
		try GitIdentityConfiguration(name: "Pluminon Author", email: "pluminon@example.com").save(
			to: configURL)
		let foreignConfigURL = repositoryURL.appending(path: "foreign.config")
		try "[user]\nname = External Author\n".write(
			to: foreignConfigURL, atomically: true, encoding: .utf8)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: configURL),
			credentialStore: GitCredentialPersistingStub()
		)
		let result = try await runner.requestRun(
			arguments: ["config", "--global", "user.name"],
			at: repositoryURL,
			environment: [
				"GIT_CONFIG_GLOBAL": foreignConfigURL.path,
				"GIT_CONFIG_COUNT": "1",
				"GIT_CONFIG_KEY_0": "user.name",
				"GIT_CONFIG_VALUE_0": "Injected Author",
			]
		)
		#expect(
			result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines) == "Pluminon Author")
	}

	@Test
	func testLocalRepositoryIdentityStillTakesPrecedence() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let configURL = repositoryURL.appending(path: "app.config")
		try GitIdentityConfiguration(name: "App Author", email: "app@example.com").save(to: configURL)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: configURL),
			credentialStore: GitCredentialPersistingStub()
		)
		_ = try await runner.requestRun(
			arguments: ["config", "--local", "user.name", "Local Author"], at: repositoryURL)
		let result = try await runner.requestRun(arguments: ["config", "user.name"], at: repositoryURL)
		#expect(result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines) == "Local Author")
	}

	@Test
	func testExternalCredentialHelperIsNotExecuted() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let markerURL = repositoryURL.appending(path: "external-helper-ran")
		let helperURL = repositoryURL.appending(path: "app-helper")
		try "#!/bin/sh\nprintf 'username=pluminon\\npassword=test-secret\\n\\n'\n".write(
			to: helperURL, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helperURL.path)
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				askPassHelperURL: helperURL,
				globalConfigurationURL: repositoryURL.appending(path: "app.config")
			),
			credentialStore: GitCredentialPersistingStub()
		)
		_ = try await runner.requestRun(
			arguments: ["config", "--local", "credential.helper", "!touch '\(markerURL.path)'"],
			at: repositoryURL
		)
		let result = try await runner.requestRun(
			arguments: ["credential", "fill"],
			at: repositoryURL,
			standardInput: "protocol=https\nhost=github.com\n\n",
			isNetworkOperation: true
		)
		#expect(result.standardOutput.contains("username=pluminon"))
		#expect(!(FileManager.default.fileExists(atPath: markerURL.path)))
	}

	@Test
	func testSSHStopsWithHTTPSMigrationGuidance() async throws {
		let repositoryURL = try makeTemporaryRepository()
		defer { try? FileManager.default.removeItem(at: repositoryURL) }
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				globalConfigurationURL: repositoryURL.appending(path: "app.config")),
			credentialStore: GitCredentialPersistingStub()
		)
		do {
			_ = try await runner.requestRun(
				arguments: ["status"], at: repositoryURL, isNetworkOperation: true,
				requiresSSHTrustScope: true)
			Issue.record("Expected HTTPS guidance")
		} catch GitRepositoryError.authentication(let message) {
			#expect(message.contains("HTTPS"))
		}
	}
}
