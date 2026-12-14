# Releasing a New Version

This guide describes how to release a new version of the ShuftiPro NFC **OnDevice** iOS SDK through Swift Package Manager (SPM).

This package ships two binaries:

| ZIP | What it is |
|---|---|
| `ShuftiPro.xcframework.zip` | ShuftiPro SDK built **with** ShuftiOfflineKit (Podfile `ON_DEVICE = true`) |
| `ShuftiOfflineKit.xcframework.zip` | ShuftiOfflineKit, the exact version ShuftiPro was compiled against (currently 1.0.4) |

Each release requires the following to match:

1. Version in `Package.swift`
2. Git tag
3. SHA-256 checksum of **both** ZIPs
4. GitHub Release with **both** ZIP assets

## Step 1 — Build the OnDevice XCFramework (in `ios-onsite-sdk`)

1. In `Podfile` set `ON_DEVICE = true`, then run `pod install`.
   Confirm `Pods/ShuftiPro-Onsite-OnDevice/ShuftiOfflineKit.xcframework` exists.
2. Archive and create the XCFramework:

```bash
xcodebuild archive -workspace ShuftiPro.xcworkspace \
  -scheme ShuftiPro \
  -sdk iphoneos \
  -archivePath "archives/ios_devices.xcarchive" \
  BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
  SKIP_INSTALL=NO

rm -rf build/ShuftiPro.xcframework
xcodebuild -create-xcframework \
  -framework archives/ios_devices.xcarchive/Products/Library/Frameworks/ShuftiPro.framework \
  -output build/ShuftiPro.xcframework
```

## Step 2 — Check the XCFramework

Run these from `ios-onsite-sdk`. Each one catches a problem that only shows up in client apps.

```bash
FW=build/ShuftiPro.xcframework/ios-arm64/ShuftiPro.framework

# 1. ShuftiOfflineKit MUST be listed (otherwise this is a Core build).
otool -L $FW/ShuftiPro | grep @rpath

# 2. The "missing offline SDK" branch must NOT be compiled in. Must print 0.
strings $FW/ShuftiPro | grep -c "Please install the 'ShuftiOfflineKit'"

# 3. Public interface imports ShuftiOfflineKit and no ML Kit modules.
grep -h "import ShuftiOfflineKit" $FW/Modules/ShuftiPro.swiftmodule/*.swiftinterface
grep -h "import MLKit" $FW/Modules/ShuftiPro.swiftmodule/*.swiftinterface   # must print nothing

# 4. No nested frameworks (App Store rejects them). Must print nothing.
ls $FW/Frameworks 2>/dev/null

# 5. ML Kit text-recognition models are inside the framework.
ls $FW/LatinOCRResources.bundle
```

Expected for check 1: `@rpath/ShuftiPro.framework/ShuftiPro`, `@rpath/OpenSSL.framework/OpenSSL`,
`@rpath/Lottie.framework/Lottie` and `@rpath/ShuftiOfflineKit.framework/ShuftiOfflineKit`.
Anything else (for example `Protobuf.framework`) must also be delivered to client apps, or they crash at launch.

After the build, set `ON_DEVICE = false` in the Podfile and run `pod install` again if the next build is Core.

## Step 3 — Replace the ZIPs

Always zip with `zip -ry` (not Finder "Compress", which adds a `__MACOSX` folder).

```bash
cd build
rm -f ShuftiPro.xcframework.zip
zip -ry ShuftiPro.xcframework.zip ShuftiPro.xcframework
unzip -l ShuftiPro.xcframework.zip | grep -c __MACOSX   # must print 0
```

Copy the ZIP into this repository, replacing the existing `ShuftiPro.xcframework.zip`.

Only when the ShuftiOfflineKit version changes, rebuild its ZIP from the
`ShuftiPro-Onsite-OnDevice` release that `ShuftiPro` was compiled against:

```bash
cp -R ../Pods/ShuftiPro-Onsite-OnDevice/ShuftiOfflineKit.xcframework .
rm -f ShuftiOfflineKit.xcframework.zip
zip -ry ShuftiOfflineKit.xcframework.zip ShuftiOfflineKit.xcframework
```

## Step 4 — Calculate the Checksums

```bash
swift package compute-checksum ShuftiPro.xcframework.zip
swift package compute-checksum ShuftiOfflineKit.xcframework.zip
```

## Step 5 — Update Package.swift

```swift
let version = "X.Y.Z"
let checksumValue = "SHUFTIPRO_CHECKSUM"
let offlineKitChecksum = "SHUFTIOFFLINEKIT_CHECKSUM"
```

If the dependencies changed, also update the `shufti-nfc-spm-dependencies` version.

Validate the manifest:

```bash
swift package dump-package
```

## Step 6 — Commit and Push Changes

```bash
git add Package.swift ShuftiPro.xcframework.zip ShuftiOfflineKit.xcframework.zip
git commit -m "Release X.Y.Z"
git push origin main
```

## Step 7 — Create and Push the Git Tag

```bash
git tag X.Y.Z
git push origin X.Y.Z
```

## Step 8 — Publish the GitHub Release

Upload **both** ZIP files with these exact filenames:

```bash
gh release create X.Y.Z ShuftiPro.xcframework.zip ShuftiOfflineKit.xcframework.zip \
  --title "X.Y.Z" \
  --notes "SDK Release X.Y.Z (OnDevice)"
```

## Step 9 — Validate the Release

```bash
for f in ShuftiPro ShuftiOfflineKit; do
  curl -sIL https://github.com/shuftipro/ShuftiPro-NFC-OnDevice-SPM/releases/download/X.Y.Z/$f.xcframework.zip | grep -i "^HTTP" | tail -1
done
```

Confirm that both assets return HTTP 200, then test from a clean checkout:

```bash
swift package resolve
```

## Important Notes

- Always calculate the checksums after replacing a ZIP.
- The version in `Package.swift`, Git tag, and GitHub Release must match.
- The uploaded ZIP filenames must match the filenames referenced in `Package.swift`.
- ShuftiPro and ShuftiOfflineKit must come from the same build pairing; a different OfflineKit version can crash the on_device flow.
- Never add this package and `ShuftiPro-NFC-SPM` to the same app: both ship `ShuftiPro.framework`.
- Publish the GitHub Release immediately after pushing the tag.
- The SDK is device only (`-sdk iphoneos`): client apps cannot build for the simulator.
