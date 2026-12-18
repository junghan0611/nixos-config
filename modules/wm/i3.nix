# i3 (X11) with fcitx5 Korean input
# Default window manager configuration
{ pkgs, lib, ... }: {
  # We need an XDG portal for various applications to work properly
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "*";
  };

  # [ARCHIVED] kime configuration - kept for reference
  # Reason: kime X11 Consume blocks Hangul/S-Space from reaching Kitty/KKP (2026-04-11)
  # i18n.inputMethod = {
  #   enable = true;
  #   type = "kime";
  #   kime.iconColor = "White";
  # };

  # Korean input method - fcitx5
  # Restored from kime: fcitx5 supports per-app group separation
  # Group 0 (Default) = English only → Hangul/S-Space passthrough to Kitty/KKP
  # Group 1 (Korean) = hangul engine for general apps
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = with pkgs; [
        fcitx5-hangul       # Korean input engine
        fcitx5-gtk          # GTK integration
        qt6Packages.fcitx5-configtool   # Configuration GUI tool
      ];
      waylandFrontend = false;  # Currently using X11

      # Ensure reproducibility - ignore user config files
      ignoreUserConfig = true;

      settings = {
        inputMethod = {
          # Default group (0) - English only, for Emacs and apps that control IME
          "Groups/0" = {
            "Name" = "Default";
            "Default Layout" = "us";
            "DefaultIM" = "keyboard-us";
          };
          "Groups/0/Items/0" = {
            "Name" = "keyboard-us";
            "Layout" = "";
          };

          # Korean group (1) - for general applications with Korean input
          "Groups/1" = {
            "Name" = "Korean";
            "Default Layout" = "kr-kr104";
            "DefaultIM" = "keyboard-kr-kr104";
          };
          "Groups/1/Items/0" = {
            "Name" = "keyboard-kr-kr104";
            "Layout" = "kr-kr104";
          };
          "Groups/1/Items/1" = {
            "Name" = "hangul";
            "Layout" = "kr-kr104";
          };

          "GroupOrder" = {
            "0" = "Default";
            "1" = "Korean";
          };
        };
        globalOptions = {
          "Hotkey" = {
            "EnumerateWithTriggerKeys" = "True";
            "EnumerateSkipFirst" = "False";
            "ModifierOnlyKeyTimeout" = "250";
          };
          "Hotkey/TriggerKeys" = {
            "0" = "Shift+space";
            "1" = "Hangul";
            "2" = "Menu"; # Caps Lock via caps:menu; Doom keeps its own binding.
          };
          "Hotkey/EnumerateGroupForwardKeys" = {
            "0" = "Alt+Super+BackSpace";
            "1" = "Super+Hangul";
            "2" = "Super+Right Alt";
          };
          "Hotkey/ActivateKeys" = {
            "0" = "Hangul_Hanja";
          };
          "Hotkey/DeactivateKeys" = {
            "0" = "Hangul_Romaja";
          };
          "Hotkey/PrevPage" = {
            "0" = "Up";
          };
          "Hotkey/NextPage" = {
            "0" = "Down";
          };
          "Hotkey/PrevCandidate" = {
            "0" = "Shift+Tab";
          };
          "Hotkey/NextCandidate" = {
            "0" = "Tab";
          };
          "Hotkey/TogglePreedit" = {
            "0" = "Control+Alt+P";
          };
          "Behavior" = {
            "ActiveByDefault" = "False";
            "resetStateWhenFocusIn" = "No";
            "ShareInputState" = "No";
            "PreeditEnabledByDefault" = "True";
            # Hide the input-mode popup without disabling inline composition.
            "ShowInputMethodInformation" = "False";
            "showInputMethodInformationWhenFocusIn" = "False";
            "ShowFirstInputMethodInformation" = "False";
            "DefaultPageSize" = "5";
            "PreloadInputMethod" = "True";
            "AllowInputMethodForPassword" = "False";
            "ShowPreeditForPassword" = "False";
            "AutoSavePeriod" = "30";
          };
        };
        # Hangul addon settings are managed through GUI (fcitx5-configtool)
        # The settings are stored in ~/.config/fcitx5/conf/hangul.conf
        addons = { };
      };
    };
  };

  # Display manager configuration
  services.displayManager.defaultSession = "none+i3";

  # X server configuration
  services.xserver = {
    enable = true;
    xkb = {
      # xkb.layout = "us";  # For English-only systems
      layout = "kr";
      variant = "kr104";  # Korean (101/104-key compatible) - maps Right Alt to Hangul, Right Ctrl to Hanja
      options = "caps:menu";  # CapsLock → Menu key (used as Hangul toggle in Emacs)
    };
    dpi = 96;  # Adjust based on your display

    desktopManager = {
      xterm.enable = false;
      wallpaper.mode = "fill";
    };

    displayManager = {
      lightdm.enable = lib.mkDefault true;  # Can be overridden by specialisations
      # sessionCommands = ''
      #   ${pkgs.xset}/bin/xset r rate 200 40
      # '';
    };

    windowManager = {
      i3 = {
        enable = true;
        extraPackages = with pkgs; [
          dmenu
          rofi
          i3status
          i3lock
          i3blocks
          ghostty  # Primary terminal
          kitty    # Backup terminal
          xfce4-terminal  # Alternative terminal (26.05: xfce → top-level)
          # Use the external yt-dlp on PATH instead of pulling Deno into the system build.
          (mpv.override { youtubeSupport = false; })
        ];
      };
    };
  };

  # Environment variables for IME support
  # Note: GTK_IM_MODULE, QT_IM_MODULE, XMODIFIERS are set by i18n.inputMethod.type = "fcitx5"
  environment.sessionVariables = {
    GLFW_IM_MODULE = "ibus";  # kitty uses ibus protocol (fcitx5 provides ibus compatibility)
  };

  # Additional packages for i3 environment
  environment.systemPackages = with pkgs; [
    # X11 utilities
    xrandr
    xset
    xsetroot
    xmodmap
    arandr
    autorandr

    # Screenshot tools
    scrot
    flameshot

    # System tray and notifications
    dunst
    libnotify

    # Clipboard manager
    xclip
    xsel

    # System monitoring
    lxappearance
    pavucontrol

    # Wallpaper
    feh

    # Lock screen
    xss-lock

    # Network manager applet
    networkmanagerapplet

    # File manager — pcmanfm (가벼운 폴백, 유지)
    pcmanfm
    xarchiver
  ];

  # Archive defaults for both file managers; users can still override them.
  xdg.mime.defaultApplications = lib.genAttrs [
    "application/zip"
    "application/x-tar"
    "application/x-compressed-tar"
    "application/x-bzip2-compressed-tar"
    "application/x-xz-compressed-tar"
    "application/x-zstd-compressed-tar"
    "application/x-7z-compressed"
    "application/vnd.rar"
    "application/x-rar"
  ] (_: [ "xarchiver.desktop" ]);

  # File manager — Thunar (XFCE) 주력 (2026-05-31). pcmanfm 과 공존.
  # programs.thunar 가 thunar 패키지 + 플러그인 통합을 끌어온다.
  # systemPackages 에 thunar 를 직접 넣지 않는다 (모듈이 책임).
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [   # 26.05: 둘 다 xfce → top-level 이동
      thunar-archive-plugin   # 압축파일 우클릭 풀기/묶기
      thunar-volman           # 착탈식 매체 자동 관리
    ];
  };
  services.gvfs.enable = true;     # 휴지통 · 네트워크/자동 마운트
  services.tumbler.enable = true;  # 썸네일 생성
}
