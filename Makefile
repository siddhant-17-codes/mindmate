# Common tasks. Run `make help`.
.PHONY: help test app core backend rules format

help:
	@echo "make test     run every test suite"
	@echo "make app      Flutter analyze + tests"
	@echo "make core     pure-Dart domain package: analyze + tests"
	@echo "make backend  Worker: typecheck + tests"
	@echo "make rules    Firestore rules (needs Java for the emulator)"
	@echo "make format   format the Dart domain package"

test: app core backend rules

app:
	flutter analyze
	flutter test

core:
	cd packages/mindmate_core && dart analyze --fatal-infos && dart test

backend:
	cd backend && npm ci && npm run typecheck && npm test

rules:
	cd firebase && npm ci && npm run test:emulator

format:
	cd packages/mindmate_core && dart format lib test
