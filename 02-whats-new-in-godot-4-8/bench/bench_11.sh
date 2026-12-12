#!/bin/sh
# Step 11: runs bench/bench_11.gd on the Godot binary given (default: `godot` on the PATH) with Jolt Physics and with GodotPhysics3D, headless, in a throwaway project each.
#   sh bench/bench_11.sh [godot binary]      (from the folder of this video, 02-whats-new-in-godot-4-8)
set -u
main() {   # one function: the shell parses it whole before it runs, so an edit to this file during a run cannot break the run
trap '' PIPE   # output goes through pipes (grep, tee, ssh): a reader that closes early does not kill the run
G="${1:-godot}"
cd "$(dirname "$0")/.." || exit 2
unit="$(pwd)"
work="$(mktemp -d /tmp/wn_11_XXXXXX)"
"$G" --version
for engine in "Jolt Physics" "GodotPhysics3D"; do
	mkdir -p "$work/p"
	printf 'config_version=5\n\n[application]\n\nconfig/name="bench"\nconfig/features=PackedStringArray("4.8", "Forward Plus")\n\n[physics]\n\n3d/physics_engine="%s"\n' "$engine" > "$work/p/project.godot"
	echo "==== $engine"
	"$G" --headless --path "$work/p" --import >/dev/null 2>&1
	"$G" --headless --path "$work/p" -s "$unit/bench/bench_11.gd" 2>&1 | grep -v '^Godot Engine'
	rm -rf "$work/p"
done
rm -rf "$work"
}
main "$@"; exit $?
