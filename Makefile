.PHONY: help android ios windows run-linux sync

## Show this help
help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}'

## Run Linux desktop app
run-linux:
	flutter run -d linux

## Build Android APK
android:
	flutter build apk --release
	cp build/app/outputs/flutter-apk/app-release.apk NoteFX.apk
	@echo "APK built: NoteFX.apk"

## Build iOS IPA (requires macOS host)
ios:
	flutter build ios --release

## Trigger Windows build on GitHub Actions
windows:
	@if ! command -v gh >/dev/null 2>&1; then \
		echo "ERROR: 'gh' CLI not found. Install it first."; \
		exit 1; \
	fi
	gh workflow run windows_build.yml --repo $(REPO)
	@echo "Windows build triggered! Check: https://github.com/$(REPO)/actions"

## Commit and push to trigger all CI workflows
ci:
	git add -A
	git commit -m "chore: trigger builds"
	git push origin main
	@echo "Pushed! Check Actions tab for Windows & iOS builds."

## Sync with PC server (scan QR from phone)
sync:
	@echo "Open the app on PC and mobile to sync via LAN."
