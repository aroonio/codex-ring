APP := .build/Codex Ring.app
SWIFTC := xcrun swiftc -swift-version 5 -parse-as-library -target $(shell uname -m)-apple-macosx14.0
SWIFTC += -module-cache-path "$(TMPDIR)codex-ring-swift-cache"

.PHONY: build run test check artwork

build:
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	$(SWIFTC) -O Sources/*.swift -o "$(APP)/Contents/MacOS/CodexRing"
	cp -X Resources/Info.plist "$(APP)/Contents/"
	cp -X Resources/Ring.icns "$(APP)/Contents/Resources/"
	codesign --force --sign - "$(APP)"
	codesign --verify --strict "$(APP)"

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

check: build
	"$(APP)/Contents/MacOS/CodexRing" --check

artwork:
	mkdir -p .build
	$(SWIFTC) Sources/RingView.swift Tools/Artwork.swift -o .build/artwork
	.build/artwork
