#!/bin/zsh
# Releases the macOS app: checks that it compiles for macOS, iOS and visionOS, runs the tests, asks
# for the release notes in the editor, archives the app, has Apple notarize it, puts it in a disk
# image, tags and pushes, creates the GitHub release, adds the release to the update feed, updates the
# Homebrew cask and installs the app to /Applications.
#
# Usage: ./release.sh [--dry-run] [--prerelease] [--yes] [--notes <file>]
#   --dry-run     Run the checks, builds, tests, notes, archive and feed, show what would be
#                 published and stop. Nothing is notarized, tagged, pushed, uploaded or installed.
#   --prerelease  Mark the GitHub release as a pre-release.
#   -y, --yes     Answer yes to every question: publish without asking, quit a running Driftglass
#                 to install the new version, and reopen the editor when the notes are incomplete.
#   --notes       Use the notes in this file as they are, without opening the editor.
#
# Bump MARKETING_VERSION and CURRENT_PROJECT_VERSION in a "Bump version to X" commit first, and run
# it on main with a clean working copy. It needs gh (logged in), jq and a clone of
# craftycorvid/homebrew-tap at ../homebrew-tap (or DRIFTGLASS_TAP_DIR). The update feed the app reads
# is update-feed.json in this repo.
#
# Notarizing needs the team's Developer ID Application certificate in the keychain and a login for
# Apple's notary service, stored once with:
#   xcrun notarytool store-credentials driftglass-notary --team-id <team>

set -euo pipefail
setopt extendedglob

fail() {
	print -r -- "Error: $1" >&2
	exit 1
}

step() {
	print -r -- ""
	print -r -- "==> $1"
}

ask() {
	if (( yes )); then
		print -r -- "$1 [y/N] y"
		return 0
	fi
	local answer
	read "answer?$1 [y/N] "
	[[ $answer == [yY]* ]]
}

usage="Usage: $0 [--dry-run] [--prerelease] [--yes] [--notes <file>]"
dry_run=0
prerelease=0
yes=0
notes_input=
while (( $# )); do
	case $1 in
		--dry-run) dry_run=1 ;;
		--prerelease) prerelease=1 ;;
		-y|--yes) yes=1 ;;
		--notes)
			(( $# >= 2 )) || fail $usage
			notes_input=${2:A}
			[[ -f $notes_input ]] || fail "There is no notes file at $notes_input."
			shift
			;;
		*) fail $usage ;;
	esac
	shift
done

cd "${0:A:h}"
# Git over SSH fails instead of waiting for input that never comes
export GIT_TERMINAL_PROMPT=0
export GIT_SSH_COMMAND=${GIT_SSH_COMMAND:-ssh -o BatchMode=yes -o ConnectTimeout=15}

repo=craftycorvid/Driftglass
repo_url=https://github.com/$repo
feed_file=update-feed.json
tap=${DRIFTGLASS_TAP_DIR:-../homebrew-tap}
cask=$tap/Casks/driftglass.rb
notary_profile=driftglass-notary

# MARK: Checks

step "Checking the setup"
for tool in jq gh xcodebuild brew trash; do
	command -v $tool >/dev/null || fail "$tool is missing."
done
gh auth status >/dev/null 2>&1 || fail "Log in with gh auth login first."
[[ -e $tap/.git ]] || fail "No tap at $tap. Clone craftycorvid/homebrew-tap there or set DRIFTGLASS_TAP_DIR."

# A dry run is mostly made before committing, so these only warn there
problems=()
[[ $(git branch --show-current) == main ]] || problems+="Releases are made from main."
[[ -z $(git status --porcelain) ]] || problems+="Commit or stash the changes first."
git fetch -q origin
git merge-base --is-ancestor origin/main HEAD || problems+="main is behind origin/main. Pull first."
# A released version has to build for everyone, which a dependency on a local folder doesn't
if grep -qE 'XCLocalSwiftPackageReference|path = "?\.\./TidalSwiftLib' Driftglass.xcodeproj/project.pbxproj; then
	problems+="The project uses a local TidalSwiftLib. Remove it and point it to a release first."
fi
[[ $(git -C "$tap" branch --show-current) == main && -z $(git -C "$tap" status --porcelain) ]] || problems+="The tap at $tap has to be on main and clean."
if (( ${#problems} )); then
	if (( dry_run )); then
		for problem in $problems; do
			print -r -- "Warning: $problem"
		done
	else
		fail "${(F)problems}"
	fi
fi

settings=$(xcodebuild -project Driftglass.xcodeproj -scheme Driftglass -configuration Release -showBuildSettings 2>/dev/null)
setting() {
	local -a matches=(${(M)${(f)settings}:#[[:space:]]#$1 = *})
	print -r -- "${${matches[1]:-}#*= }"
}
version=$(setting MARKETING_VERSION)
build=$(setting CURRENT_PROJECT_VERSION)
min_os=$(setting MACOSX_DEPLOYMENT_TARGET)
team=$(setting DEVELOPMENT_TEAM)
[[ -n $version && -n $build && -n $min_os ]] || fail "Couldn't read the version, build and deployment target from the project."
tag=$version-$build
# The feed has three-part versions (0.17 is 0.17.0), the tags use MARKETING_VERSION as it is
version_parts=("${(@s:.:)version}")
while (( ${#version_parts} < 3 )); do
	version_parts+=0
done
feed_version=${(j:.:)version_parts}
min_os_parts=("${(@s:.:)min_os}")
# Homebrew names macOS versions in depends_on
case ${min_os_parts[1]} in
	14) macos_name=sonoma ;;
	15) macos_name=sequoia ;;
	26) macos_name=tahoe ;;
	*) fail "Add the Homebrew name of macOS $min_os to release.sh." ;;
esac
print -r -- "Driftglass $version ($build), tag $tag, macOS $min_os or later"

! git rev-parse -q --verify "refs/tags/$tag" >/dev/null || fail "Tag $tag exists already. Bump the version first."
remote_tag=$(git ls-remote --tags origin "refs/tags/$tag") || fail "Couldn't check the tags on GitHub."
[[ -z $remote_tag ]] || fail "Tag $tag exists on GitHub already."

# Checked early, as the builds take a while
identity=$(security find-identity -v -p codesigning | sed -n "s/.*\"\(Developer ID Application: .*($team)\)\"$/\1/p" | head -1)
[[ -n $identity ]] || fail "There is no Developer ID Application certificate for the team $team in the keychain."
if (( ! dry_run )); then
	xcrun notarytool history --keychain-profile $notary_profile >/dev/null 2>&1 || fail "The notary service doesn't accept the login. Store it with: xcrun notarytool store-credentials $notary_profile --team-id $team"
fi

work=${TMPDIR:-/tmp}
work=${work%/}/Driftglass-release-$tag
mkdir -p "$work"
# Before the first release, the feed is empty
last_build=$(jq -r '.items[0].build // 0' "$feed_file") || fail "Couldn't read $feed_file."
(( build > last_build )) || fail "Build $build isn't newer than the feed's latest build $last_build. Bump the version first."

# MARK: Compiling

step "Checking that it compiles"
for platform in macOS 'iOS Simulator' 'visionOS Simulator'; do
	print -r -- "Building for $platform…"
	log=$work/build-${platform// /-}.log
	if ! xcodebuild -project Driftglass.xcodeproj -scheme Driftglass -configuration Debug -destination "generic/platform=$platform" build >|$log 2>&1; then
		grep -m 20 'error:' $log || true
		fail "The build for $platform failed. Log: $log"
	fi
done

# MARK: Testing

step "Running the tests"
log=$work/tests.log
if ! xcodebuild test -project Driftglass.xcodeproj -scheme Driftglass -destination 'platform=macOS' >|$log 2>&1; then
	grep -m 20 -E "error:|^Test case .* failed" $log || true
	fail "The tests failed. Log: $log"
fi

# MARK: Release notes

step "Release notes"
notes=$work/notes.md
if [[ -n $notes_input ]]; then
	cp "$notes_input" "$notes"
elif [[ -f $notes ]]; then
	print -r -- "Continuing with the notes from the last run."
else
	last_tag=$(git describe --tags --abbrev=0 HEAD 2>/dev/null || true)
	commits=$(git log --format='- %s' ${last_tag:+$last_tag..}HEAD)
	cat >|$notes <<-EOF
	#

	New
	-

	Improvements
	-

	Fixes
	-

	<!--
	Release notes for Driftglass $version ($build), in Markdown. The first line is the title, the rest
	the text. Delete the sections you don't need. This comment is left out.

	GitHub shows the Markdown. The update notes in the app show plain text, where headings, bold,
	code and links lose their markup.

	Commits since ${last_tag:-the first one}:
	$commits
	-->
	EOF
fi

editor=${VISUAL:-${EDITOR:-}}
edit_notes() {
	if [[ -n $editor ]]; then
		${=editor} "$notes"
	else
		print -r -- "Quit TextEdit when you're done."
		open -W -t "$notes"
	fi
}

# Sets title and body from the notes file, or explains what's wrong and returns 1
parse_notes() {
	local content=$(perl -0pe 's/<!--.*?-->\n?//gs' "$notes")
	local -a lines=("${(@f)content}")
	local i=1
	while (( i <= ${#lines} )) && [[ -z ${lines[i]//[[:space:]]/} ]]; do
		(( i += 1 ))
	done
	local title_line=${lines[i]:-}
	title=${${title_line#\#}##[[:space:]]#}
	title=${title%%[[:space:]]#}
	if [[ $title_line != '# '* || -z $title ]]; then
		print -r -- "The first line has to be the title, like: # Lyrics view"
		return 1
	fi
	body=${(F)lines[i+1,-1]}
	body=${body##[[:space:]]#}
	body=${body%%[[:space:]]#}
	if [[ -z $body ]]; then
		print -r -- "The text below the title is empty."
		return 1
	fi
	if [[ -n ${(M)${(f)body}:#[[:space:]]#[-*][[:space:]]#} ]]; then
		print -r -- "There are empty list items. Fill them in or delete them."
		return 1
	fi
}

if [[ -n $notes_input ]]; then
	# Notes given on the command line are final, so the release can run without the editor
	parse_notes || fail "Fix the notes in $notes_input."
else
	while true; do
		edit_notes
		parse_notes && break
		ask "Edit the notes again?" || fail "Stopped. The notes are kept in $notes for the next run."
	done
fi

# The app shows the text as plain text, so the Markdown markup goes
feed_text=$(print -r -- "$body" | perl -pe 's/^#{1,6}\s+//; s/\*\*(.+?)\*\*/$1/g; s/__(.+?)__/$1/g; s/`([^`]*)`/$1/g; s/\[([^\]]+)\]\(([^)]+)\)/$1 ($2)/g')
release_body=$work/release-body.md
print -r -- "# $title"$'\n\n'"$body" >|$release_body

# MARK: Archive

step "Archiving"
if (( dry_run )); then
	archive=$work/Driftglass.xcarchive
	[[ -e $archive ]] && trash "$archive"
else
	archive=~/Library/Developer/Xcode/Archives/$(date +%F)/"Driftglass $tag.xcarchive"
	[[ ! -e $archive ]] || fail "There is an archive at $archive already."
fi
log=$work/archive.log
if ! xcodebuild -project Driftglass.xcodeproj -scheme Driftglass -configuration Release -destination 'generic/platform=macOS' -allowProvisioningUpdates -archivePath "$archive" archive >|$log 2>&1; then
	grep -m 20 'error:' $log || true
	if grep -q errSecInternalComponent $log; then
		print -r -- "Signing needs the login keychain. Unlock it with: security unlock-keychain ~/Library/Keychains/login.keychain-db"
	fi
	fail "Archiving failed. Log: $log"
fi
print -r -- "Archive: $archive"

# The archive is signed for development. Exporting signs it for distribution outside the App Store.
export_dir=$work/export
[[ -e $export_dir ]] && trash "$export_dir"
export_options=$work/export-options.plist
cat >|$export_options <<-EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>developer-id</string>
	<key>signingStyle</key>
	<string>manual</string>
	<key>signingCertificate</key>
	<string>Developer ID Application</string>
	<key>teamID</key>
	<string>$team</string>
</dict>
</plist>
EOF
log=$work/export.log
if ! xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$export_options" -exportPath "$export_dir" >|$log 2>&1; then
	grep -m 20 'error:' $log || true
	fail "Exporting failed. Log: $log"
fi
app=$export_dir/Driftglass.app
[[ $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist") == $version ]] || fail "The archived app has the wrong version."
[[ $(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$app/Contents/Info.plist") == $build ]] || fail "The archived app has the wrong build."
codesign --verify --deep --strict "$app" || fail "The archived app's signature isn't valid."
[[ $(codesign -dvv "$app" 2>&1) == *"Authority=Developer ID Application: "* ]] || fail "The exported app isn't signed with the Developer ID certificate."

# MARK: Notarization

# Has Apple notarize a file and attaches the ticket to it, or to the app in it, so macOS can check it
# offline as well
notarize() {
	local file=$1 target=$2
	# Its exit code doesn't tell whether Apple accepted the file
	local result=$work/notarization-${file:t:r}-${file:e}.json
	xcrun notarytool submit "$file" --keychain-profile $notary_profile --wait --output-format json >|$result || fail "Couldn't submit ${file:t} to the notary service. Result: $result"
	local submission=$(jq -r '.id' "$result")
	if [[ $(jq -r '.status' "$result") != Accepted ]]; then
		xcrun notarytool log "$submission" --keychain-profile $notary_profile || true
		fail "Apple didn't notarize ${file:t}."
	fi
	print -r -- "${file:t} accepted, submission $submission"
	xcrun stapler staple -q "$target" || fail "Couldn't staple the ticket to ${target:t}."
}

if (( dry_run )); then
	step "Skipping the notarization in a dry run"
else
	step "Notarizing the app, which usually takes a few minutes"
	# The notary service takes no apps, only archives of them
	zip=$work/Driftglass.zip
	[[ -e $zip ]] && trash "$zip"
	ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
	notarize "$zip" "$app"
	spctl --assess --type execute "$app" || fail "Gatekeeper doesn't accept the app."
fi

# MARK: Disk image

step "Creating the disk image"
dmg=$work/Driftglass.dmg
[[ -e $dmg ]] && trash "$dmg"
dmg_root=$work/dmg
[[ -e $dmg_root ]] && trash "$dmg_root"
mkdir -p "$dmg_root/.background"
ditto "$app" "$dmg_root/Driftglass.app"
ln -s /Applications "$dmg_root/Applications"
# How the window looks in Finder. The layout finds the background by the names of the volume and file.
cp dmg/background.tiff "$dmg_root/.background/background.tiff"
cp dmg/DS_Store "$dmg_root/.DS_Store"
# hdiutil create is deprecated, but its replacement diskutil image create leaves out the .DS_Store
log=$work/dmg.log
hdiutil create -volname Driftglass -srcfolder "$dmg_root" -fs HFS+ -format ULFO "$dmg" >|$log 2>&1 || fail "Couldn't create the disk image. Log: $log"
codesign --sign "$identity" --timestamp "$dmg" || fail "Couldn't sign the disk image."
if (( ! dry_run )); then
	print -r -- "Notarizing it as well"
	notarize "$dmg" "$dmg"
	spctl --assess --type open --context context:primary-signature "$dmg" || fail "Gatekeeper doesn't accept the disk image."
fi
sha=$(shasum -a 256 "$dmg" | cut -d ' ' -f 1)

# MARK: Feed

step "Adding the release to the feed"
feed=$work/feed-new.json
jq --tab \
	--arg title "$title" \
	--arg text "$feed_text" \
	--arg version "$feed_version" \
	--arg build "$build" \
	--arg info "$repo_url/releases/tag/$tag" \
	--arg download "$repo_url/releases/download/$tag/Driftglass.dmg" \
	--argjson major "${min_os_parts[1]}" \
	--argjson minor "${min_os_parts[2]:-0}" \
	--argjson patch "${min_os_parts[3]:-0}" \
	'.items = [{
		title: $title,
		text: $text,
		minOSVersion: {majorVersion: $major, minorVersion: $minor, patchVersion: $patch},
		build: $build,
		infoUrl: $info,
		date: (now - 978307200),
		version: $version,
		downloadUrl: $download
	}] + .items' \
	"$feed_file" >|$feed
# The date counts seconds since 2001, as Swift's JSONEncoder writes it
jq -e --slurpfile old "$feed_file" '.items[1:] == $old[0].items and del(.items) == ($old[0] | del(.items))' "$feed" >/dev/null || fail "The new feed doesn't keep the old items."

# MARK: Cask

write_cask() {
	mkdir -p "${1:h}"
	cat >|$1 <<-EOF
	cask "driftglass" do
	  version "$tag"
	  sha256 "$sha"

	  url "$repo_url/releases/download/#{version}/Driftglass.dmg"
	  name "Driftglass"
	  desc "Tidal client with a Liquid Glass interface and offline playback"
	  homepage "$repo_url"

	  depends_on macos: :$macos_name

	  app "Driftglass.app"

	  zap trash: "~/Library/Containers/boo.corvid.driftglass"
	end
	EOF
}
# Checked before anything is published
write_cask "$work/Casks/driftglass.rb"
brew style "$work/Casks/driftglass.rb" || fail "The cask doesn't pass brew style."

# MARK: Summary

step "Release $tag"
print -r -- "GitHub release: $version ($build)$( (( prerelease )) && print -n ', pre-release')"
print -r -- "DMG SHA-256:    $sha"
print -r -- "Minimum macOS:  $min_os ($macos_name)"
print -r -- ""
print -r -- "--- GitHub release notes ---"
cat "$release_body"
print -r -- ""
print -r -- "--- Feed item ---"
jq '.items[0]' "$feed"

if (( dry_run )); then
	step "Dry run: stopping before publishing"
	print -r -- "A real run would have notarized the app and the disk image, which changes its SHA-256, and would now:"
	print -r -- "- tag HEAD as $tag and push main and the tag"
	print -r -- "- create the GitHub release $tag with the disk image"
	print -r -- "- add the release to $feed_file, commit and push it"
	print -r -- "- set the cask to $tag with SHA-256 $sha and macOS $macos_name, commit and push the tap"
	print -r -- "- install the app to /Applications"
	print -r -- ""
	print -r -- "Everything is in $work"
	exit 0
fi

ask "Publish $tag?" || fail "Stopped before publishing. The notes are kept in $notes for the next run."

# MARK: Publishing

step "Tagging $tag"
git tag -a "$tag" -m ""
git push -q origin main "refs/tags/$tag"

step "Creating the GitHub release"
release_flags=()
(( prerelease )) && release_flags+=--prerelease
gh release create "$tag" "$dmg" --repo "$repo" --title "$version ($build)" --notes-file "$release_body" --verify-tag $release_flags
mkdir -p "$work/check"
gh release download "$tag" --repo "$repo" -p Driftglass.dmg -D "$work/check" --clobber
[[ $(shasum -a 256 "$work/check/Driftglass.dmg" | cut -d ' ' -f 1) == $sha ]] || fail "The disk image on GitHub doesn't match the built one."

# After the release, so the app never offers a download that doesn't exist yet
step "Adding the release to the update feed"
cp "$feed" "$feed_file"
git commit -qm "Add $tag to the update feed" -- "$feed_file"
git push -q origin main
gh api "repos/$repo/contents/$feed_file?ref=main" -H 'Accept: application/vnd.github.raw' | cmp -s - "$feed" || fail "The feed on GitHub doesn't match the new one. Check $feed_file on main."

step "Updating the Homebrew cask"
git -C "$tap" pull -q --ff-only
write_cask "$cask"
brew style "$cask"
git -C "$tap" add Casks/driftglass.rb
git -C "$tap" commit -qm "driftglass $tag"
git -C "$tap" push -q

step "Installing to /Applications"
install=1
if pgrep -xq Driftglass; then
	if ask "Driftglass is running. Quit it to install $tag?"; then
		osascript -e 'quit app "Driftglass"'
		for _ in {1..20}; do
			pgrep -xq Driftglass || break
			sleep 1
		done
		! pgrep -xq Driftglass || fail "Driftglass didn't quit. Install it from $app by hand."
	else
		install=0
		print -r -- "Skipped. Install it from $repo_url/releases/tag/$tag."
	fi
fi
if (( install )); then
	[[ -e /Applications/Driftglass.app ]] && trash /Applications/Driftglass.app
	ditto "$app" /Applications/Driftglass.app
	[[ $(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' /Applications/Driftglass.app/Contents/Info.plist) == $build ]] || fail "The installed app has the wrong build."
	codesign --verify --deep --strict /Applications/Driftglass.app || fail "The installed app's signature isn't valid."
fi

trash "$work"
step "Released $tag: $repo_url/releases/tag/$tag"
