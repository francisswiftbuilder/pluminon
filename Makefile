-include .env.local

export TUIST_CODE_SIGN_IDENTITY
export TUIST_DEVELOPMENT_TEAM

TUIST_GENERATE_ARGS ?=

generate:
	tuist install
	$(MAKE) sync
	tuist generate $(TUIST_GENERATE_ARGS)

module:
	swift -swift-version 6 Tuist/Scripts/GenerateModule.swift
	$(MAKE) sync

sync:
	swift -swift-version 6 Tuist/Scripts/SyncModules.swift

module-build-schemes:
	@swift -swift-version 6 Tuist/Scripts/SyncModules.swift --list-build-schemes

module-test-schemes:
	@swift -swift-version 6 Tuist/Scripts/SyncModules.swift --list-test-schemes

bundled-git:
	./script/build_bundled_git.sh

clean:
	tuist clean
	rm -rf **/**/**/*.xcodeproj
	rm -rf **/**/*.xcodeproj
	rm -rf **/*.xcodeproj
	rm -rf *.xcworkspace

# Recursively expanded on purpose: only format and lint need this list, and walking every
# tracked Swift file costs over a second on targets that never reference it.
SWIFT_SOURCES = $(shell git ls-files --cached --others --exclude-standard '*.swift' | while read -r file; do test -f "$$file" && grep -L '^// AUTO-GENERATED' "$$file"; done)

format:
	xcrun swift-format --in-place --parallel --configuration .swift-format $(SWIFT_SOURCES)

structure-lint:
	swift script/ValidateSingleTypeFiles.swift

architecture-lint:
	swift script/ValidateArchitecture.swift

lint: structure-lint architecture-lint
	xcrun swift-format lint --strict --parallel --configuration .swift-format $(SWIFT_SOURCES)

.PHONY: generate module sync module-build-schemes module-test-schemes bundled-git clean format structure-lint architecture-lint lint
