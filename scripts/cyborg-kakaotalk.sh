#!/usr/bin/env bash
# Adapted from cateyelow/kakaotalk-linux at b2c4040fc5b61f809dfd854d7dfeb7db2fd55cd5.
#
# MIT License
#
# Copyright (c) 2026 cateyelow
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

set -euo pipefail

die() {
    printf 'cyborg-kakaotalk: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'HELP'
Usage: cyborg-kakaotalk.sh plan | install [--silent] | fonts | launcher | run

plan     Show paths and the incremental Nix Wine size without installing.
install  Verify and run the pinned Kakao installer. --silent accepts its defaults.
fonts    Apply the Korean font for file dialogs to an existing installation.
launcher Add KakaoTalk to this user's application menu.
run      Open the installed KakaoTalk client.

Run install and run from Cyborg's regular X11 session. Save received files
to the K: drive to collect them in the dedicated Linux folder. The Wine
prefix separates application state but shares the Linux user's permissions.
HELP
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if [[ $# != 1 && ! ( $# == 2 && $1 == install && $2 == --silent ) ]]; then
    usage >&2
    exit 2
fi
case "$1" in
    plan|install|fonts|launcher|run) ;;
    *) usage >&2; exit 2 ;;
esac

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
wine_installable="$repo#nixosConfigurations.cyborg.pkgs.wineWow64Packages.stable"
xdg_data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
data_dir="$xdg_data_home/kakaotalk"
prefix="$data_dir/wine"
received="$data_dir/received"
installer_url='https://app-pc.kakaocdn.net/talk/win32/KakaoTalk_Setup.exe'
# Reviewed 2026-12-30. Authenticode signer: Kakao Corp.; signature and timestamp verified.
installer_sha256='9547809faacac8aeefc19a16cbde347a70fc2eafed767ef817712accb45c1f2a'
installer_bytes=82066064

[[ $(<"$HOME/.current-device") == cyborg && $(uname -m) == x86_64 ]] ||
    die "This script targets Cyborg x86_64."

if [[ $1 == plan ]]; then
    printf 'Wine prefix: %s\nReceived files (K:): %s\nInstaller: %s bytes\n' \
        "$prefix" "$received" "$installer_bytes"
    exec nix build --no-write-lock-file --dry-run --no-link "$wine_installable"
fi

[[ $EUID != 0 ]] || die "Use your regular desktop account."
[[ -n ${DISPLAY:-} ]] || die "Run this from Cyborg's X11 desktop session."
export WINEPREFIX="$prefix"
unset WINEARCH

# Use Wine defaults for locale and XIM, inheriting the desktop Fcitx5 environment.
# Suppress Wine-generated host menu shortcuts. This script is the launcher.
run_wine() {
    WINEDLLOVERRIDES='winemenubuilder.exe=d' \
        nix shell --no-write-lock-file "$wine_installable" --command wine "$@"
}

find_client() {
    local candidate
    for candidate in "$prefix"/drive_c/'Program Files (x86)'/Kakao/KakaoTalk/KakaoTalk.exe \
                     "$prefix"/drive_c/'Program Files'/Kakao/KakaoTalk/KakaoTalk.exe; do
        if [[ -f $candidate ]]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

map_received() {
    local mapping="$prefix/dosdevices/k:"
    mkdir -p -- "$received"
    if [[ -L $mapping && $(readlink -- "$mapping") == "$received" ]]; then
        return
    fi
    [[ ! -e $mapping && ! -L $mapping ]] ||
        die "K: already points somewhere else. Review $mapping."
    ln -sT -- "$received" "$mapping"
}

configure_dialog_fonts() {
    local font_key='HKLM\Software\Microsoft\Windows NT\CurrentVersion\FontSubstitutes'
    local metrics_key='HKCU\Control Panel\Desktop\WindowMetrics'
    local face icon_font face_hex
    [[ $(fc-match -f '%{family}' 'Pretendard:style=Regular:lang=ko') == Pretendard ]] ||
        die "The Cyborg Pretendard font is unavailable."

    # Wine's common file dialogs use the MS Shell Dlg family. Tahoma lacks Hangul.
    for face in 'MS Shell Dlg' 'MS Shell Dlg 2'; do
        run_wine reg.exe add "$font_key" /v "$face" /t REG_SZ /d Pretendard /f /reg:64 9>&-
    done

    # ListView defaults to IconFont. Keep the LOGFONTW metrics and replace only
    # lfFaceName, the fixed 32 WCHAR field after the first 28 bytes.
    icon_font=$(run_wine reg.exe query "$metrics_key" /v IconFont 9>&- |
        awk '$1 == "IconFont" && $2 == "REG_BINARY" { sub(/\r$/, "", $3); print $3 }')
    [[ $icon_font =~ ^[[:xdigit:]]{184}$ ]] || die "Unexpected Wine IconFont format."
    icon_font=${icon_font,,}
    face_hex=$(printf '%s' Pretendard | iconv -f UTF-8 -t UTF-16LE | od -An -v -tx1 | tr -d '[:space:]')
    printf -v face_hex '%-128s' "$face_hex"
    face_hex=${face_hex// /0}
    if [[ ${icon_font:56} != "$face_hex" ]]; then
        run_wine reg.exe add "$metrics_key" /v IconFont /t REG_BINARY /d "${icon_font:0:56}$face_hex" /f 9>&-
    fi
}

install_launcher() {
    local launcher_dir="$xdg_data_home/applications"
    local executable="$repo/scripts/cyborg-kakaotalk.sh"

    # Escape the quoted Exec argument, then the Desktop Entry string escapes.
    executable=${executable//\\/\\\\}
    executable=${executable//\"/\\\"}
    executable=${executable//\$/\\\$}
    executable=${executable//\`/\\\`}
    executable=${executable//%/%%}
    executable=${executable//\\/\\\\}

    mkdir -p -- "$launcher_dir"
    cat > "$launcher_dir/cyborg-kakaotalk.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=KakaoTalk
Name[ko]=카카오톡
Exec="$executable" run
Icon=internet-chat
Terminal=false
Categories=Network;InstantMessaging;
StartupWMClass=kakaotalk.exe
EOF
    printf 'Application menu entry: %s/cyborg-kakaotalk.desktop\n' "$launcher_dir"
}

if [[ $1 == launcher ]]; then
    find_client >/dev/null || die "KakaoTalk was not found. Run install first."
    install_launcher
    exit
fi

if [[ $1 == run ]]; then
    client=$(find_client) || die "KakaoTalk was not found. Run install first."
    run_wine "$client"
    exit
fi

if [[ $1 == fonts ]]; then
    find_client >/dev/null || die "KakaoTalk was not found. Run install first."
    configure_dialog_fonts
    exit
fi

umask 077
mkdir -p -- "$data_dir"
exec 9>"$data_dir/install.lock"
flock -n 9 || die "Another installation is running."

if ! find_client >/dev/null; then
    temporary=$(mktemp -d)
    installer="$temporary/KakaoTalk_Setup.exe"
    cleanup_installer() {
        if [[ -f $installer ]]; then
            unlink -- "$installer"
        fi
        rmdir -- "$temporary"
    }
    trap cleanup_installer EXIT

    curl --fail --show-error --silent --location --proto '=https' --proto-redir '=https' \
        --retry 2 --output "$installer" "$installer_url"
    printf '%s  %s\n' "$installer_sha256" "$installer" | sha256sum --check --status ||
        die "The installer differs from the reviewed copy. Verify the new Kakao release before updating the pin."

    if [[ ${2:-} == --silent ]]; then
        run_wine "$installer" /S 9>&-
    else
        printf 'Complete the setup in the window that opens, then close the installer.\n'
        run_wine "$installer" 9>&-
    fi
    find_client >/dev/null || die "KakaoTalk was not found in the default Wine install directories."
fi

map_received
configure_dialog_fonts
install_launcher
printf 'KakaoTalk is ready to open with %s run\nSave received files to K: (%s).\n' "$0" "$received"
