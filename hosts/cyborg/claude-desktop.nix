# Adapted from nixpkgs PR #587988 at a462a6ecaf8484f88ba48f35dda91a71a96e19ce.
# Drop this recipe when the shared nixpkgs pin provides Claude Desktop.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  asar,
  autoPatchelfHook,
  makeShellWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-core,
  bash,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  krb5,
  libcap_ng,
  libdbusmenu,
  libGL,
  libgbm,
  libnotify,
  libpulseaudio,
  libseccomp,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  openssh,
  pango,
  pciutils,
  pipewire,
  procps,
  python3,
  speechd-minimal,
  systemd,
  uv,
  vulkan-loader,
  xdg-utils,
}:

let
  # Helpers that app.asar spawns by absolute FHS path
  hostHelpers = {
    "/bin/bash" = lib.getExe bash;
    "/bin/ps" = lib.getExe' procps "ps";
    "/usr/bin/pgrep" = lib.getExe' procps "pgrep";
    "/usr/bin/busctl" = lib.getExe' systemd "busctl";
    "/usr/bin/secret-tool" = lib.getExe' libsecret "secret-tool";
    "/usr/bin/ssh" = lib.getExe' openssh "ssh";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "claude-desktop";
  version = "20.3155.1";

  src = fetchurl {
    url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${finalAttrs.version}_amd64.deb";
    # From Anthropic’s signed stable amd64 Packages index.
    hash = "sha256-tBgsN6OKmKSLSODVePSlr5fsaZT53FkKNIfuDsQnaoI=";
  };

  nativeBuildInputs = [
    dpkg
    asar
    autoPatchelfHook
    makeShellWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libcap_ng
    libgbm
    libseccomp
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    pipewire
    (lib.getLib stdenv.cc.cc)
    systemd
  ];

  runtimeDependencies = map lib.getLib [
    krb5
    libdbusmenu
    libGL
    libnotify
    libpulseaudio
    libsecret
    pciutils
    pipewire
    speechd-minimal
  ];

  # dlopen'd by claude-native-binding.node, which runtimeDependencies does not reach
  appendRunpaths = [ "${lib.getLib libpulseaudio}/lib" ];

  strictDeps = true;
  __structuredAttrs = true;

  dontConfigure = true;
  dontBuild = true;
  # The upstream binaries are already stripped
  dontStrip = true;
  dontWrapGApps = true;

  postPatch = ''
    asar extract usr/lib/claude-desktop/resources/app.asar app

    replaceInApp() {
      local files f
      mapfile -t files < <(grep -rlF --include='*.js' -e "$1" app || true)
      if [[ ''${#files[@]} -eq 0 ]]; then
        echo "error: '$1' not found in app.asar" >&2
        exit 1
      fi
      for f in "''${files[@]}"; do
        substituteInPlace "$f" --replace-fail "$1" "$2"
        # Drop the now stale V8 code cache
        rm -f "app/compile-cache/$(basename "$f")".*.jsc
      done
    }

    ${lib.concatStrings (
      lib.mapAttrsToList (from: to: ''
        replaceInApp '"${from}"' '"${to}"'
      '') hostHelpers
    )}

    # Use the uv wrapper below instead of one found in PATH or downloaded
    replaceInApp '"uv.exe":"uv",[],' "\"uv.exe\":\"$out/libexec/claude-desktop/uv\",[],"
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib
    cp -a usr/lib/claude-desktop $out/lib/
    cp -a usr/share $out/
    rm -r $out/share/lintian

    # Repack the patched app, leaving out of the archive the same files as upstream
    resources=$out/lib/claude-desktop/resources
    upstreamUnpacked=usr/lib/claude-desktop/resources/app.asar.unpacked
    rm -r $resources/app.asar $resources/app.asar.unpacked
    unpack=$(find $upstreamUnpacked -type f -printf "$PWD/app/%P\n" | paste -sd,)
    asar pack "$PWD/app" $resources/app.asar --unpack "{$unpack,}"
    diff -r $upstreamUnpacked $resources/app.asar.unpacked
    rm -r $resources/app.asar.unpacked
    cp -a $upstreamUnpacked $resources/

    # Use the nixpkgs Vulkan loader so that the drivers of the host are found
    ln -sf ${lib.getLib vulkan-loader}/lib/libvulkan.so.1 $out/lib/claude-desktop/libvulkan.so.1

    install -Dm644 $resources/linux-mime/com.anthropic.Claude.xml \
      -t $out/share/mime/packages

    runHook postInstall
  '';

  preFixup = ''
    makeShellWrapper $out/lib/claude-desktop/claude-desktop $out/bin/claude-desktop \
      "''${gappsWrapperArgs[@]}" \
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"

    # The Python that uv downloads by default does not run on NixOS
    makeShellWrapper ${lib.getExe uv} $out/libexec/claude-desktop/uv \
      --set UV_PYTHON_DOWNLOADS never \
      --set UV_PYTHON ${python3.interpreter}
  '';

  meta = {
    description = "Desktop application for Claude.ai";
    homepage = "https://claude.ai/download";
    downloadPage = "https://downloads.claude.ai/claude-desktop/apt/stable";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "claude-desktop";
  };
})
