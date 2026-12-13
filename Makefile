.DEFAULT_GOAL := help

.PHONY: help install gen gen-watch run run-ios run-prod analyze format test build-apk build-apk-dev build-aab symbolize clean

# APK release obfusqué (−16 % de code Dart ; pas l'AAB) : les traces ne sont
# lisibles qu'avec les symboles de la version, rangés hors de build/ pour
# survivre à `make clean`. À conserver pour chaque version publiée.
VERSION := $(shell awk '/^version:/ {print $$2}' pubspec.yaml)
SYMBOLS_DIR := symbols/$(VERSION)
OBFUSCATE := --obfuscate --split-debug-info=$(SYMBOLS_DIR)

# Refuse un artefact qui contient un ancien code Dart (cas de la 1.8.0+16).
CHECK_DART := python3 tool/check_dart_binary.py
DART_OUT := build/app/intermediates/flutter/prodRelease

help: ## Liste les commandes disponibles
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

install: ## Installe les dépendances Flutter
	flutter pub get

gen: ## Génère le code (drift, freezed, riverpod, retrofit)
	dart run build_runner build --delete-conflicting-outputs

gen-watch: ## Lance la génération de code en mode watch
	dart run build_runner watch --delete-conflicting-outputs

run: ## Lance l'app en mode dev (flavor dev, API staging)
	flutter run --flavor dev -t lib/main.dart

run-ios: ## Lance l'app en mode dev sur iOS (flavors iOS non configurés, voir docs/flavors.md)
	flutter run -t lib/main.dart

run-prod: ## Lance l'app en mode prod (flavor prod, API prod) — release
	flutter run --release --flavor prod -t lib/main_prod.dart

analyze: ## Vérifie le code statiquement
	flutter analyze

format: ## Formate le code Dart
	dart format lib test --set-exit-if-changed

test: ## Lance les tests
	flutter test

build-apk: ## Build l'APK release prod (obfusqué, symboles dans symbols/<version>)
	flutter build apk --release --flavor prod -t lib/main_prod.dart $(OBFUSCATE)
	$(CHECK_DART) build/app/outputs/flutter-apk/app-prod-release.apk $(DART_OUT)

build-apk-dev: ## Build l'APK dev (debug)
	flutter build apk --flavor dev -t lib/main.dart

build-aab: ## Build le AAB release prod (Play Store)
	flutter build appbundle --release --flavor prod -t lib/main_prod.dart $(OBFUSCATE)
	$(CHECK_DART) build/app/outputs/bundle/prodRelease/app-prod-release.aab $(DART_OUT)

symbolize: ## Rend lisible une trace obfusquée : make symbolize TRACE=trace.txt [V=<version>] [ARCH=arm]
	@test -n "$(TRACE)" || { echo "Usage : make symbolize TRACE=trace.txt [V=<version>] [ARCH=arm64|arm]"; exit 1; }
	flutter symbolize -i $(TRACE) -d symbols/$(or $(V),$(VERSION))/app.android-$(or $(ARCH),arm64).symbols

clean: ## Nettoie les caches Flutter
	flutter clean
	rm -rf .dart_tool build
