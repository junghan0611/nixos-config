{ config, pkgs, lib, inputs, currentSystem, currentSystemName, currentSystemUser, ... }:

let
  isOracle = currentSystemName == "oracle";
  node26 = inputs.nixpkgs-node26.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nodejs_26;
in
{
  imports = lib.optionals (!isOracle) [
    # Default window manager (Oracle headless 제외)
    ../modules/wm/i3.nix

    # Alternative desktop environments (specialisations)
    ../modules/specialization/gnome.nix
    # ../modules/specialization/sway.nix  # Future
  ];

  # Be careful updating this.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  nix = {
    package = pkgs.nixVersions.latest;
    extraOptions = ''
      experimental-features = nix-command flakes
      keep-outputs = true
      keep-derivations = true
    '';

    settings = {
      trusted-users = [ "root" "junghan" ];
      substituters = [
        "https://cache.nixos.org"
        "https://nix-wpe-webkit.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-wpe-webkit.cachix.org-1:ItCjHkz1Y5QcwqI9cTGNWHzcox4EqcXqKvOygxpwYHE="
      ];
      auto-optimise-store = true;
    };

    # Automatic garbage collection
    #
    # 주의: 이것만으로는 store가 줄지 않는다. .direnv/result가 flake input을 GC root로
    # 붙들고 있으면 자동 GC는 그 경로를 영원히 죽은 것으로 보지 못한다. 그리고 실제
    # 용량의 대부분(uv/zig/브라우저 캐시, 휴지통, /tmp)은 애초에 nix 관리 밖이다.
    # 주기적으로 ./run.sh C) → scripts/diskclean.sh deep 을 돌려야 하는 이유.
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  # /tmp는 루트 파티션에 있고 tmpfs가 아니다. 정리하지 않으면 nix-develop-*, acp-*,
  # 빌드 잔해가 수천 개 단위로 영구 누적된다(2026-07 실측: 3,722개 / 3.8G).
  boot.tmp.cleanOnBoot = true;

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Boot loader settings
  boot.loader.systemd-boot.consoleMode = "0";

  # Networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Seoul";

  # Time synchronization - force sync on resume from suspend
  services.timesyncd = {
    enable = true;
    servers = [
      "0.nixos.pool.ntp.org"
      "1.nixos.pool.ntp.org"
      "2.nixos.pool.ntp.org"
      "3.nixos.pool.ntp.org"
    ];
  };

  # Force time sync immediately after resume from suspend
  # Also refresh py3status (i3 statusbar) to update time display
  powerManagement.resumeCommands = ''
    ${pkgs.systemd}/bin/systemctl restart systemd-timesyncd.service
    # Refresh py3status for all users (SIGUSR1 forces module refresh)
    ${pkgs.procps}/bin/pkill -USR1 py3status || true
  '';

  # Don't require password for sudo
  security.sudo.wheelNeedsPassword = false;

  # Enable passwordless sudo for the user
  security.sudo.extraRules = [
    {
      users = [ currentSystemUser ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # Enable nix-ld for running dynamically linked executables (필요: x86_64 환경에서 uvx 등)
  programs.nix-ld.enable = true;
  # libcap: pnpm으로 설치한 codex-acp(@zed-industries) 같은 prebuilt 바이너리가 요구.
  # 기본 nix-ld 라이브러리 셋에는 libcap이 없어 추가.
  programs.nix-ld.libraries = with pkgs; [ libcap ];

  # dconf — home-manager gtk 모듈이 내부적으로 필요로 함
  programs.dconf.enable = true;

  # Virtualization settings
  virtualisation.docker.enable = true;

  # Select internationalisation properties.
  i18n = {
    defaultLocale = "en_US.UTF-8";
    supportedLocales = [
      "en_US.UTF-8/UTF-8"
      "ko_KR.UTF-8/UTF-8"
      "C.UTF-8/UTF-8"
    ];
    extraLocaleSettings = {
      LC_MESSAGES = "en_US.UTF-8";
      LC_TIME = "ko_KR.UTF-8";
      LC_MONETARY = "ko_KR.UTF-8";
      LC_PAPER = "ko_KR.UTF-8";
      LC_NAME = "ko_KR.UTF-8";
      LC_ADDRESS = "ko_KR.UTF-8";
      LC_TELEPHONE = "ko_KR.UTF-8";
      LC_MEASUREMENT = "ko_KR.UTF-8";
      LC_IDENTIFICATION = "ko_KR.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_CTYPE = "en_US.UTF-8";
    };
  };

  # Console configuration for Korean support (Oracle headless 제외)
  # Use kmscon for proper Unicode/Korean support in TTY
  services.kmscon = lib.mkIf (!isOracle) {
    enable = true;
    hwRender = true;
    config = {
      font-name = "D2Coding";
      font-size = 14;
      xkb-layout = "us";
    };
  };

  # Fallback console settings (used when kmscon is not available) — Oracle headless 제외
  console = lib.mkIf (!isOracle) {
    font = "Lat2-Terminus16";
    keyMap = "us";
    useXkbConfig = false;
  };

  # Keychron Launcher / ZMK Studio — WebHID over hidraw (Keychron VID 0x3434)
  # 이동식 키보드라 전 디바이스 공통, oracle(headless)만 제외.
  # 매칭 장치 미연결 머신에서는 no-op.
  # GROUP="input" = 결정적 접근(junghan ∈ input). uaccess만 쓰면 logind가
  # device add 시점에만 ACL을 주고, 로그인 전 재연결/세션 전환 시 누락돼
  # "됐다 안 됐다" 한다(특히 키보드 입력 인터페이스 00은 uaccess 제외됨).
  # GROUP으로 타이밍 의존을 없애고 uaccess는 보조로 남긴다.
  services.udev.extraRules = lib.mkIf (!isOracle) ''
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3434", MODE="0660", GROUP="input", TAG+="uaccess"
  '';

  # Environment variables for Korean support
  environment.variables = {
    LANG = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    FONTCONFIG_PATH = "/etc/fonts";
  };

  # Enable tailscale
  services.tailscale.enable = true;

  # Define a user account
  users.mutableUsers = true;  # Allow password changes and user management

  # Font configuration with Korean support
  fonts = {
    fontDir.enable = true;
    # Disable defaults to avoid noto-fonts-color-emoji being pulled in.
    # Base fonts below are re-added explicitly.
    enableDefaultPackages = false;

    packages = with pkgs; [
      # Basic fonts (explicit — replaces enableDefaultPackages set minus color emoji)
      liberation_ttf
      dejavu_fonts
      freefont_ttf
      gyre-fonts           # TrueType substitutes for standard PostScript fonts
      unifont              # Last-resort fallback for missing glyphs
      noto-fonts           # Noto Sans/Serif + Symbols + Symbols2 + Math
      symbola              # Unicode symbol coverage (math, emoji fallback)

      # Korean fonts
      pretendard
      sarasa-gothic
      noto-fonts-cjk-sans    # Noto Sans CJK
      noto-fonts-cjk-serif   # Noto Serif CJK (인쇄/PDF용)
      noto-fonts-monochrome-emoji  # Emoji support (monochrome) — system-wide mono policy
      d2coding               # D2Coding (Korean coding font)

      # English coding fonts
      jetbrains-mono
      fira-code
    ];

    fontconfig = {
      defaultFonts = {
        serif = [ "Liberation Serif" "Noto Serif CJK KR" ];
        sansSerif = [ "Pretendard" "Liberation Sans" "Noto Sans CJK KR" ];
        monospace = [ "D2Coding" "JetBrainsMono Nerd Font" "Fira Code" "Liberation Mono" ];
        emoji = [ "Noto Emoji" "Symbola" ];
      };
      hinting = {
        enable = true;
        style = "slight";
      };
      antialias = true;
    };
  };

  # List packages installed in system profile
  environment.systemPackages = with pkgs; [
    # Basic tools
    cachix
    azure-cli      # Microsoft Azure CLI (az)
    gnumake
    killall
    xclip
    git
    vim
    wget
    curl
    htop
    tree
    zip
    unzip
    lsof
    iotop
    # AppImage 실행 (FHS 환경 래퍼). CLI 도구용 AppImage는 됨.
    # WebKitGTK 등 GUI(Electron) AppImage는 bwrap 샌드박스 안에서
    # EGL 초기화 실패로 렌더러가 뜨지 않음 (2026-08-19, GitHub Copilot
    # AppImage로 확인 — nixGL 붙이거나 전용 FHS 패키지가 필요, 삽질 가치 없음).
    # GUI 앱은 appimage-run 대신 nixpkgs 네이티브 패키지를 우선 찾을 것.
    appimage-run

    # Development tools
    tmux
    zellij
    neovim
    tree-sitter  # Emacs tree-sitter-grammars 빌드/런타임 의존
    fzf
    delta
    git-lfs
    python3
    nodejs
    # Expose selectors only; the Node 26 package itself must not shadow node/npm.
    (writeShellScriptBin "node26" ''
      exec ${lib.getExe node26} "$@"
    '')
    (writeShellScriptBin "with-node26" ''
      if [ "$#" -eq 0 ]; then
        echo 'Usage: with-node26 <command> [args...]' >&2
        exit 2
      fi
      export PATH="${lib.makeBinPath [ node26 ]}:$PATH"
      exec -- "$@"
    '')
    pnpm
    uv
    gh  # GitHub CLI
    mosh
    pkg-config
    gcc
    openssl

    # Terminal and shell enhancements
    direnv
    nix-direnv
    atuin
    starship
    zoxide
    broot
    onefetch

    lsd
    gawk # for tmux-fingers
    unixtools.watch

    diff-so-fancy # really good diff
    icdiff # simple colorful diff replacement
    difftastic # syntax aware diff (useful for conflicts)
    ctags # code tag stuff
    git-absorb # automatic git commit --fixup
    git-crypt # encrypt git stuff
    entr # continuously run stuff
    emacs-lsp-booster # lsp json translation proxy
    jujutsu # better git wrapper
    lazyjj # tui for jj
    tz # timezone viewer
    chafa # show images in terminal using half blocks
    ddgr # search ddg from terminal
    typos

    # Modern CLI tools
    fd
    ripgrep
    ack
    bat
    eza
    jq
    yq-go
    bottom
    lnav
    lazygit
    axel
    cloc

    # Networking tools
    dnsutils
    traceroute
    httpie
    cloudflared
    tailscale
    syncthing
    stc-cli
    rclone # 클라우드 스토리지 동기화/백업 (S3·GDrive·R2 등)
    unixtools.netstat

    # System monitoring
    btop
    ncdu
    pciutils

    # Editor and tools
    emacs-nox
    libvterm
    libtool
    cmake

    # Locale and encoding tools
    glibc
    glibcLocales
    fontconfig
    file
    less
    libiconv

    # For X11
    (writeShellScriptBin "xrandr-auto" ''
      xrandr --output Virtual-1 --auto
    '')
  ] ++ lib.optionals (!isOracle) [
    # Oracle(헤드리스, 저장공간 민감)에서는 제외
    enca           # 26.11 Oracle AArch64 빌드는 configure 링크 실패; 다른 호스트 유지
    android-tools  # adb/fastboot (Oracle 불필요)
    system-config-printer  # CUPS printer setup GUI
    mermaid-cli    # Mermaid diagrams (mmdc)
    d2             # D2 diagrams
    jira-cli-go    # CLI (Oracle 호스트에서 쓰지 않음)
    remmina        # GUI RDP/VNC/SSH client
    freerdp        # Command-line RDP client
    infisical      # 시크릿 관리 CLI (필요 시만)
    awscli2        # AWS CLI (Oracle 호스트에서 쓰지 않음)
    qemu           # ~700MB. pi-chat Gondolin micro-VM 격리 (Oracle 헤드리스 제외)
  ];

  # Local CUPS for printer configuration; do not expose it on the network.
  services.printing.enable = lib.mkIf (!isOracle) true;

  # Default desktop environment: i3
  # GNOME is available as specialisation.gnome
  # (i3 configuration is in modules/specialization/i3.nix but applied as default)

  # Enable the OpenSSH daemon
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = true;
  services.openssh.settings.PermitRootLogin = "no";

  # Syncthing service configuration
  # SSH tunnel for secure access: ssh -L 8384:localhost:8384 <host>
  # Note: overrideDevices/Folders = false allows web UI management
  services.syncthing = {
    enable = true;
    user = currentSystemUser;
    dataDir = "/home/${currentSystemUser}/sync";
    configDir = "/home/${currentSystemUser}/.config/syncthing";

    overrideDevices = false;  # Allow web UI to manage devices
    overrideFolders = false;  # Allow web UI to manage folders

    settings = {
      gui = {
        enabled = true;
        address = "127.0.0.1:8384";  # Local access only
      };
      options = {
        urAccepted = -1;  # Disable usage reporting
        relaysEnabled = true;
      };
    };
  };

  # Firewall configuration
  networking.firewall = {
    enable = true;  # Enable firewall for security
    allowedTCPPorts = [
      22      # SSH
      22000   # Syncthing sync
    ];
    allowedUDPPorts = [
      21027   # Syncthing discovery
      22000   # Syncthing QUIC
    ] ++ (lib.range 60000 61000);  # mosh
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken.
  system.stateVersion = "25.05";
}
