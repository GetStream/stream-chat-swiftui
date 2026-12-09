MAKEFLAGS += --silent

# Versions live in Scripts/vendored-dependencies.json, which each update target writes.
vendored_version = $(shell jq -r '.["$(1)"].version' Scripts/vendored-dependencies.json)

update_dependencies:
	echo "👉 Updating SwiftyGif"
	make update_swiftygif version=$(call vendored_version,SwiftyGif)

update_swiftygif: check_version_parameter
	./Scripts/updateDependency.sh $(version) Dependencies/SwiftyGif Sources/StreamChatSwiftUI/StreamSwiftyGif SwiftyGif
	./Scripts/removePublicDeclarations.sh Sources/StreamChatSwiftUI/StreamSwiftyGif

check_version_parameter:
	@if [ "$(version)" = "" ]; then\
		echo "❌ Missing version parameter"; \
        exit 1;\
    fi
