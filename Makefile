# Some macOS file providers add Finder metadata to the extension even after
# signing. Keep the final app outside the sync root when building there.
OUT := .build
ifneq (,$(findstring /Library/CloudStorage/,$(CURDIR)))
OUT := $(TMPDIR)codex-ring-build
endif
APP := $(OUT)/Codex Ring.app
WIDGET := $(APP)/Contents/PlugIns/RingWidget.appex
SWIFTC := xcrun swiftc -swift-version 5 -parse-as-library -target $(shell uname -m)-apple-macosx14.0
SWIFTC += -module-cache-path "$(TMPDIR)codex-ring-swift-cache"

.PHONY: build run test check artwork

build:
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	$(SWIFTC) -O Sources/*.swift -o "$(APP)/Contents/MacOS/CodexRing"
	cp -X Resources/Info.plist "$(APP)/Contents/"
	cp -X Resources/Ring.icns "$(APP)/Contents/Resources/"
	mkdir -p "$(WIDGET)/Contents/MacOS"
	$(SWIFTC) -O -application-extension -module-name RingWidget -framework WidgetKit -framework SwiftUI -framework Network Sources/Bridge.swift Sources/Reading.swift Widget/RingWidget.swift -o "$(WIDGET)/Contents/MacOS/RingWidget"
	cp -X Widget/Info.plist "$(WIDGET)/Contents/"
	codesign --force --sign - --entitlements Widget/Widget.entitlements "$(WIDGET)"
	codesign --force --sign - "$(APP)"
	codesign --verify --deep --strict "$(APP)"
	@echo "Aplikacja: $(APP)"

run: build
	open "$(APP)"

test:
	mkdir -p .build
	$(SWIFTC) Sources/Reading.swift Tests/ReadingTests.swift -o .build/ReadingTests
	.build/ReadingTests
	$(SWIFTC) Sources/DesktopFocus.swift Tests/DesktopFocusTests.swift -o .build/DesktopFocusTests
	.build/DesktopFocusTests
	$(SWIFTC) Sources/RingView.swift Tests/PaletteTests.swift -o .build/PaletteTests
	.build/PaletteTests
	$(SWIFTC) -D WIDGET_TESTS Sources/Bridge.swift Sources/Reading.swift Widget/RingWidget.swift Tests/WidgetTests.swift -o .build/WidgetTests
	.build/WidgetTests

check: build
	"$(APP)/Contents/MacOS/CodexRing" --check

artwork:
	mkdir -p .build
	$(SWIFTC) Sources/RingView.swift Tools/Artwork.swift -o .build/artwork
	.build/artwork
