.PHONY: help build debug run check core-checks design-checks ui-checks core-ui-checks workspace-ui-checks web-ui-checks runtime-checks window-ui-checks sidebar-selection-checks static-cache-checks cookie-ui-checks ui-latency-checks download-checks native-ui-checks performance-checks relocation-check profile-checks offline-checks native-framework assets format package

help:
	@printf '%s\n' 'make sidebar-selection-checks Build and verify native sidebar selection' 'make static-cache-checks  Build and verify static resource cache rules'
	@printf '%s\n' 'make core-ui-checks Build and test everyday WebKit workflows, relaunch, profiles and downloads'
	@printf '%s\n' 'make ui-latency-checks Measure cold and warm interactions in the built app' 'make debug          Build a signed development app' 'make build          Build a signed release app' 'make run            Open the built app' 'make check          Run signing, core and design checks' 'make ui-checks      Exercise the packaged app in isolated sessions' 'make runtime-checks Check windows, cache, commands and profiles' 'make download-checks Check pause, resume and actual app quit' 'make native-ui-checks Check the disposable native workspace adapter' 'make performance-checks Measure synthetic model workloads' 'make offline-checks Import real Arc history, logins, cookies, icons and extensions into a temp session' 'make native-framework Keep a private ArcCore framework copy for offline builds' 'make relocation-check Test a copy of the app outside the build tree' 'make profile-checks Run synthetic profile-copy checks' 'make assets         Export PNG, SVG, PDF and macOS iconset' 'make format         Format Swift sources and tests' 'make package        Package a previously validated release'

build:
	python3 source/scripts/build_app.py

debug:
	python3 source/scripts/build_app.py --debug

run:
	python3 tools/arcdev/project.py --open

check:
	python3 -m unittest discover -s source/scripts -p 'test_*.py'
	python3 -m unittest discover -s tools -p 'test_*.py'
	$(MAKE) core-checks
	$(MAKE) design-checks

core-checks:
	mkdir -p analysis
	swift run --package-path source -j 4 ArcCoreChecks > analysis/core-checks.json

design-checks:
	mkdir -p analysis
	python3 tools/check_design_tokens.py
	swift run --package-path source -j 4 ArcDesignChecks > analysis/design-checks.json

web-ui-checks:
	python3 tools/validate.py

ui-checks: web-ui-checks
	python3 tools/validate_arc_import.py
	python3 tools/validate_arc_follow.py

workspace-ui-checks:
	python3 tools/validate.py --workspace

core-ui-checks:
	python3 tools/validate_core_ui.py

runtime-checks:
	$(MAKE) -j1 -k window-ui-checks cookie-ui-checks

window-ui-checks:
	python3 tools/validate_runtime.py

sidebar-selection-checks: build
	python3 tools/validate_runtime.py --sidebar-selection

static-cache-checks: build
	python3 tools/validate_runtime.py --static-cache

cookie-ui-checks:
	python3 tools/validate_cookie_lifetime.py

ui-latency-checks:
	python3 tools/validate.py --ui-latency

download-checks:
	python3 tools/validate_downloads.py

native-ui-checks:
	python3 tools/validate_native_ui.py

performance-checks:
	mkdir -p analysis
	swift run --package-path source -c release -j 4 ArcPerformanceTool > analysis/performance-checks.json

relocation-check:
	python3 tools/validate_relocation.py

profile-checks:
	mkdir -p analysis
	python3 tools/check_profile_clone.py > analysis/profile-clone-unit-checks.json

offline-checks:
	python3 tools/validate_offline_import.py

native-framework:
	python3 -c 'import sys; sys.path.insert(0, "tools"); from arcdev.native import keep_private_copy; print(keep_private_copy())'

assets:
	swift run --package-path source -j 4 ArcAssetTool '$(CURDIR)/source/.build/DesignAssets'

format:
	xcrun swift-format format --in-place --recursive source/Sources source/Tests source/Package.swift

package:
	python3 tools/package_delivery.py > analysis/package-delivery.log
