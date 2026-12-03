#!/bin/zsh
# Builds the dotPen direct download: a signed DMG with the install window, notarized and stapled,
# plus the update feed that Sparkle reads.
#
#   scripts/release.sh 0.1.0            build, notarize, sign the update
#   scripts/release.sh 0.1.0 --resume   carry on after Apple's notary took longer than the wait:
#                                       the same build, the same submission, nothing sent twice
#
# Needs, once, on this Mac (nothing secret is in this file):
#   - The "Developer ID Application: Dotbrain LLC" certificate and the "dotPen Developer ID"
#     provisioning profile, which iCloud needs outside the App Store.
#   - xcrun notarytool store-credentials dotbrain-notary --apple-id <email> --team-id 26S9FDY3J2
#     (DOTPEN_NOTARY_PROFILE for another name)
#   - Sparkle's update key: generate_keys --account dotbrain (DOTPEN_UPDATE_KEY for another name)
#
# The Mac App Store build is separate: archive the AppStore configuration and upload it from Xcode.
set -euo pipefail

version=${1:-}
mode=${2:-}
if [[ -z $version || ! $version =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]]; then
    print -u2 "usage: scripts/release.sh <version, like 0.1.0> [--resume]"
    exit 2
fi

root=${0:A:h:h}
cd $root
team=26S9FDY3J2
profile=${DOTPEN_NOTARY_PROFILE:-dotbrain-notary}
key_account=${DOTPEN_UPDATE_KEY:-dotbrain}
# The build number only goes up: one more for every commit.
build=$(git rev-list --count HEAD)
derived=$root/build/release
out=$derived/out/$version
archive=$out/dotPen.xcarchive
dmg=$out/dotPen-$version.dmg
# Updates download from the GitHub release, so they need no sign-up and no expiring link.
downloads=https://github.com/dotbrainhq/dotpen/releases/download/v$version

resume=false
[[ $mode == --resume ]] && resume=true
if $resume && [[ ! -d $out/export/dotPen.app ]]; then
    print -u2 "Nothing to resume: there is no exported app in $out."
    exit 1
fi

[[ $(security find-identity -v -p codesigning) == *"Developer ID Application"*"($team)"* ]] \
    || { print -u2 "No Developer ID Application certificate for team $team in the Keychain."; exit 1 }
xcrun notarytool history --keychain-profile $profile >/dev/null 2>&1 \
    || { print -u2 "No notary profile: xcrun notarytool store-credentials $profile --apple-id <email> --team-id $team"; exit 1 }
if [[ -n $(git status --porcelain -- App QuickLook Packages renderer cli project.yml) ]]; then
    print -u2 "There are uncommitted changes in the app's sources. Commit them first, so the build matches a commit."
    exit 1
fi

step() { print "\n== $1" }

if ! $resume; then
step "Run the tests"
mkdir -p $out
for package in DotPenCore DotPenRender DotPenBridge; do
    # swift test rewrites a package's pins, so they are kept and put back.
    pins=Packages/$package/Package.resolved
    kept=$(mktemp -t dotpen-pins)
    [[ -f $pins ]] && cp $pins $kept
    swift test --package-path Packages/$package >$out/test-$package.log 2>&1 && passed=true || passed=false
    [[ -s $kept ]] && cp $kept $pins
    print "$package: $(tail -1 $out/test-$package.log)"
    $passed || { print -u2 "The $package tests failed, so nothing was built. Log: $out/test-$package.log"; exit 1 }
done

step "Archive $version ($build)"
xcodegen generate >/dev/null
xcodebuild archive -project dotPen.xcodeproj -scheme dotPen -configuration Release \
    -derivedDataPath $derived -archivePath $archive \
    MARKETING_VERSION=$version CURRENT_PROJECT_VERSION=$build \
    >$out/build.log 2>&1 || {
        grep -E "error:" $out/build.log | head -20 >&2 || true
        print -u2 "The archive failed. Full log: $out/build.log"
        exit 1
    }

step "Export with Developer ID"
# Xcode signs the app and everything inside it, Sparkle's helpers too.
cat >$out/ExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key><string>developer-id</string>
    <key>signingStyle</key><string>manual</string>
    <key>teamID</key><string>$team</string>
    <key>signingCertificate</key><string>Developer ID Application</string>
    <key>provisioningProfiles</key>
    <dict>
        <key>app.dotpen</key><string>dotPen Developer ID</string>
    </dict>
</dict>
</plist>
PLIST
xcodebuild -exportArchive -archivePath $archive -exportPath $out/export \
    -exportOptionsPlist $out/ExportOptions.plist >$out/export.log 2>&1 || {
        grep -E "error:" $out/export.log | head -20 >&2 || true
        print -u2 "The export failed. Full log: $out/export.log"
        exit 1
    }
fi
app=$out/export/dotPen.app
[[ -d $app ]] || { print -u2 "The build did not produce dotPen.app."; exit 1 }

step "Check the signature"
codesign --verify --deep --strict --verbose=2 $app 2>&1 | tail -2
checked=0
for part in $app/**/*(.x); do
    [[ $(file -b $part) == *Mach-O* ]] || continue
    details=$(codesign -dv $part 2>&1)
    [[ $details == *"TeamIdentifier=$team"* ]] || { print -u2 "Not signed by team $team: $part"; exit 1 }
    [[ $details == *"(runtime)"* ]] || { print -u2 "No hardened runtime: $part"; exit 1 }
    [[ $details == *"Timestamp="* ]] || { print -u2 "No signing timestamp: $part"; exit 1 }
    entitlements=$(codesign -d --entitlements - $part 2>/dev/null) || { print -u2 "Can't read the signature: $part"; exit 1 }
    if [[ $entitlements == *get-task-allow* ]]; then print -u2 "Still has get-task-allow: $part"; exit 1; fi
    checked=$((checked + 1))
done
print "$checked programs signed by team $team"

# Apple's notary can take hours. The submission's id stays in the log, so --resume asks about that
# one instead of sending the file again.
notarize_file() {
    local log=$out/notary-${1:t}.log id=
    if $resume && [[ -f $log ]]; then id=$(sed -n 's/^ *id: //p' $log | head -1); fi
    if [[ -n $id ]]; then
        xcrun notarytool info $id --keychain-profile $profile | tee -a $log | tail -1
    else
        xcrun notarytool submit $1 --keychain-profile $profile --wait --timeout 30m | tee $log | tail -3 || true
    fi
    grep -q "status: Accepted" $log && return 0
    if grep -qE "status: (Invalid|Rejected)" $log; then
        print -u2 "Notarization didn't pass; see the log: xcrun notarytool log <id> --keychain-profile $profile"
        exit 1
    fi
    print -u2 "Apple's notary has not finished yet. Run again later: scripts/release.sh $version --resume"
    exit 3
}

step "Notarize the app"
[[ -f $out/dotPen.zip ]] || ditto -c -k --keepParent $app $out/dotPen.zip
notarize_file $out/dotPen.zip
xcrun stapler staple $app
spctl --assess --type execute --verbose=2 $app

# A DMG already sent to Apple is kept as it is: a new one would not be the one they checked.
if $resume && [[ -f $out/notary-${dmg:t}.log ]]; then
    step "Keep the DMG already sent"
else
    step "Pack the DMG"
    # dmgbuild writes the window's look (the picture, where the icons sit, the disk's icon) without
    # opening Finder. It is kept in the build folder, at one fixed version.
    tool=$derived/venv/bin/dmgbuild
    if [[ ! -x $tool ]]; then
        python3 -m venv $derived/venv
        $derived/venv/bin/pip install --quiet dmgbuild==1.6.5 2>>$out/build.log \
            || { print -u2 "Could not install dmgbuild. See $out/build.log"; exit 1 }
    fi
    rm -f $dmg
    $tool -s scripts/dmg/settings.py -D settings=$root/scripts/dmg/settings.py -D app=$app dotPen $dmg >/dev/null
    codesign --force --sign "Developer ID Application: Dotbrain LLC ($team)" --timestamp $dmg
fi

step "Notarize the DMG"
notarize_file $dmg
xcrun stapler staple $dmg
spctl --assess --type open --context context:primary-signature --verbose=2 $dmg

step "Sign the update"
# The feed the app reads at SUFeedURL. Sparkle takes an update only when this signature, made with
# the private key in the Keychain, matches the public key inside the app.
sign=$derived/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update
[[ -x $sign ]] || { print -u2 "Sparkle's sign_update is missing: $sign"; exit 1 }
signed=$($sign --account $key_account $dmg) \
    || { print -u2 "No update key for the account $key_account in the Keychain."; exit 1 }
system=$(sed -n 's/.*macOS: *"\{0,1\}\([0-9.]*\).*/\1/p' project.yml | head -1)
cat >$out/appcast.xml <<FEED
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
    <channel>
        <title>dotPen</title>
        <link>https://dotpen.app</link>
        <item>
            <title>$version</title>
            <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
            <sparkle:version>$build</sparkle:version>
            <sparkle:shortVersionString>$version</sparkle:shortVersionString>
            <sparkle:minimumSystemVersion>$system</sparkle:minimumSystemVersion>
            <sparkle:releaseNotesLink>https://github.com/dotbrainhq/dotpen/releases/tag/v$version</sparkle:releaseNotesLink>
            <enclosure url="$downloads/${dmg:t}" type="application/octet-stream" $signed />
        </item>
    </channel>
</rss>
FEED
xmllint --noout $out/appcast.xml

step "Done"
print "DMG:  $dmg ($(du -h $dmg | cut -f1))"
print "Feed: $out/appcast.xml"
print "
Next, by hand, after opening the DMG and looking at it:
  1. Tag v$version on main and publish a GitHub release with ${dmg:t} attached.
  2. npx wrangler r2 object put dotbrain-apps/dotpen/dotPen.dmg --file $dmg --content-type application/x-apple-diskimage --remote
  3. Copy appcast.xml to the dotpen-site repo's public/ folder and deploy it."
