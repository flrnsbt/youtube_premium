#!/bin/sh
set -eu

if [ "$#" -lt 2 ]; then
	echo "Usage: $0 <android|ios> <command> [args...]" >&2
	exit 2
fi

platform=$1
shift

case "$platform" in
	android) excluded_asset=ios_remote_play_script.js ;;
	ios) excluded_asset=android_remote_play_script.js ;;
	*)
		echo "Unsupported platform: $platform" >&2
		exit 2
		;;
esac

manifest=pubspec.yaml
mkdir -p .build
backup=$(mktemp .build/pubspec.yaml.XXXXXX)
if ! cp -p "$manifest" "$backup"; then
	rm -f "$backup"
	exit 1
fi

restore_manifest() {
	status=$?
	trap - EXIT HUP INT TERM
	if [ -f "$backup" ]; then
		mv -f "$backup" "$manifest" || status=$?
	fi
	exit "$status"
}

trap restore_manifest EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

EXCLUDED_ASSET=$excluded_asset perl -0pi -e '
	my $count = s/^[ \t]*-[ \t]*lib\/config\/js\/\Q$ENV{EXCLUDED_ASSET}\E\r?\n//mg;
	die "Expected exactly one asset entry for $ENV{EXCLUDED_ASSET}, found $count\n"
		unless $count == 1;
' "$manifest"

"$@"