# Vendored Unicode Character Database (UCD)

These files pin the character properties used by `LineBreaker` (UAX #14) to a
specific Unicode release, so line breaking is **identical across iOS, macOS and
Android** and **stable across toolchain/SDK bumps**. Without this, the properties
came live from ICU (macOS SDK / Android toolchain) and the Swift standard
library, both version-unpinned and able to disagree between platforms.

## Current pin: Unicode 17.0.0

Files under `17.0.0/`, downloaded from `https://www.unicode.org/Public/17.0.0/ucd/`:

| File | Source path | Feeds |
|------|-------------|-------|
| `LineBreak.txt` | `LineBreak.txt` | `Line_Break` |
| `EastAsianWidth.txt` | `EastAsianWidth.txt` | `East_Asian_Width` |
| `DerivedGeneralCategory.txt` | `extracted/DerivedGeneralCategory.txt` | `General_Category` |
| `emoji-data.txt` | `emoji/emoji-data.txt` | `Extended_Pictographic` |

The matching conformance fixture `auxiliary/LineBreakTest.txt` lives at
`Tests/Mangos2dTests/Assets/LineBreakTest.txt`.

## How the tables are built

`swift run UnicodeTableGenerator` reads these files and emits
`Sources/Mangos2d/Misc/UnicodeTables.generated.swift` (run-length-encoded,
base64-packed range tables). That generated file is committed — there is no
build-time plugin, so every platform (including the bespoke Android `make`
pipeline) compiles the exact same bytes.

### Subtlety worth knowing

`LineBreak.txt`'s header says unassigned code points in some Plane 1/2/3 ranges
"default to ID". Per UAX #14, unassigned **Extended_Pictographic** code points
are excluded from that default and stay `XX` (so reserved emoji slots break as
`AL`, not as ideographs). The generator applies this exclusion; the conformance
test would fail without it.

## Bumping to a new Unicode version

1. Download the new version's files into `UnicodeData/<version>/` (same four
   files) and replace `Tests/Mangos2dTests/Assets/LineBreakTest.txt` with the
   matching `auxiliary/LineBreakTest.txt`.
2. Apply any UAX #14 rule changes from the report's "Modifications" section to
   `LineBreaker.swift`.
3. `swift run UnicodeTableGenerator <version-dir> <output> <version>`
   (defaults target `17.0.0`; pass args to point at the new version).
4. `swift test --filter LineBreakerTests` — the conformance test and the
   version-consistency guard must both pass.
