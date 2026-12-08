#!/usr/bin/env bash
# Run as the desktop user. Fetch the official release and adapt a separate copy.
set -euo pipefail

if [[ $(id -u) == 0 || $(uname -s) != Linux ]]; then
	echo 'Run as an unprivileged Linux desktop user.' >&2
	exit 2
fi
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
data=${XDG_DATA_HOME:-$HOME/.local/share}
bin=$HOME/.local/bin
base=$data/herdr-app-nixos
applications=$data/applications
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p -- "$base" "$bin" "$applications"
exec 9>"$base/.lock"
flock -n 9 || { echo 'Another Herdr App update is running.' >&2; exit 1; }

# Use exactly the nixpkgs revision declared in this checkout, without updating it.
cd "$repo"
arch=$(uname -m)
case $arch in
	x86_64|aarch64) system=$arch-linux ;;
	*) echo "Unsupported Linux architecture: $arch" >&2; exit 2 ;;
esac
export HERDR_NIX_SYSTEM=$system
expr='let
  f = builtins.getFlake (toString ./.);
  p = f.inputs.nixpkgs.legacyPackages.${builtins.getEnv "HERDR_NIX_SYSTEM"};
in p.runCommand "herdr-app-runtime" { } (let
  libraries = with p; [ stdenv.cc.cc.lib libxcb libxkbcommon libGL vulkan-loader wayland fontconfig freetype zstd ];
in "mkdir -p $out; ln -s ${p.stdenv.cc.bintools.dynamicLinker} $out/loader; ln -s ${p.patchelf}/bin/patchelf $out/patchelf; printf %s ${p.lib.escapeShellArg (p.lib.makeLibraryPath libraries)} > $out/runpath")'
# Existing copies stay rooted until explicitly retired, including after a failed update.
generation=$(mktemp -d "$base/generation.XXXXXXXX")
nix build --impure --no-write-lock-file --out-link "$generation/runtime" --expr "$expr"

# Install/update Core explicitly: the App installer skips Core if any PATH copy exists.
releases=https://releases.herdr.dev
curl -fsSL "$releases/core/install.sh" -o "$scratch/core.sh"
HC_INSTALL_DIR="$bin" HERDR_RELEASES_URL="$releases" sh "$scratch/core.sh"
"$bin/herdr-core" --version
curl -fsSL "$releases/app/install.sh" -o "$scratch/app.sh"
HERDR_RELEASES_URL="$releases" sh "$scratch/app.sh"

runtime=$(readlink -f "$generation/runtime")
loader=$(readlink -f "$runtime/loader")
install -m 755 "$data/herdr-app/herdr-app" "$generation/herdr-app"
"$runtime/patchelf" --set-interpreter "$loader" \
	--add-rpath "$(<"$runtime/runpath"):/run/opengl-driver/lib" "$generation/herdr-app"
"$loader" --list "$generation/herdr-app"
"$generation/herdr-app" --version

# Publish the new executable only after the candidate passed both checks.
next=$(mktemp -d "$bin/.herdr-app-nixos.XXXXXXXX")
ln -s "$generation/herdr-app" "$next/herdr-app-nixos"
mv -Tf -- "$next/herdr-app-nixos" "$bin/herdr-app-nixos"
rmdir -- "$next"

# Keep our menu entry separate from the one a vendor update can overwrite.
menu=$(mktemp "$applications/.herdr-app-nixos.XXXXXXXX")
awk -v bin="$bin" '
  /^Exec=/ { print "Exec=\"" bin "/herdr-app-nixos\""; next }
  /^Name=/ { print "Name=Herdr (NixOS)"; next }
  { print }
' "$applications/herdr-app.desktop" > "$menu"
chmod 644 "$menu"
mv -f -- "$menu" "$applications/herdr-app-nixos.desktop"
printf 'Open Herdr (NixOS) in the desktop menu or run %s/herdr-app-nixos.\n' "$bin"
