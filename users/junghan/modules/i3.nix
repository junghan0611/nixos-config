# i3 window manager configuration
# Declarative i3 config with Solarized color scheme
{ config, lib, pkgs, currentSystemName ? "thinkpad", ... }:

let
  mod = "Mod4";
  alt = "Mod1";

  # Solarized color scheme
  solarized = import ./solarized.nix;

  # Font configuration (monospace)
  fontName = "D2Coding ligature";
  fontSize = 9;
  barFontSize = 11;

  fonts = {
    names = [ fontName ];
    size = fontSize * 1.0;
  };

  # py3status configuration (ElleNajit pattern)
  py3status = pkgs.python3Packages.py3status;

  # Whisper voice input script
  whisperScript = "${config.home.homeDirectory}/repos/gh/nixos-config/scripts/whisper-input.sh";

  # Whisper PTT (Push-to-Talk / 워키토키) script
  whisperPttScript = "${config.home.homeDirectory}/repos/gh/nixos-config/scripts/whisper-ptt.sh";

  # i3-swap-focus: 마지막 두 창 사이 포커스 토글 (레골리스 방식)
  # https://codeberg.org/olivierlm/i3-swap-focus
  swapFocusPy = pkgs.writeText "i3-swap-focus.py" ''
    #! /usr/bin/env python3
    import os
    import asyncio
    import argparse
    import signal
    import atexit
    from i3ipc.aio import Connection

    pid_file = '{XDG_RUNTIME_DIR}/swap_focus.pid'.format_map(os.environ)
    window_stack = []
    config = {}

    async def on_signal(i3):
        if window_stack:
            window_id = window_stack.pop()
            if config["stay_in_workspace"]:
                current_workspace = (await i3.get_tree()).find_focused().workspace().id
                container = (await i3.get_tree()).find_by_id(window_id)
                if not container:
                    window_stack.append(window_id)
                    return
                window_workspace = container.workspace().id
                if current_workspace != window_workspace:
                    window_stack.append(window_id)
                    return
            cmd = f'[con_id={window_id}] focus'
            await i3.command(cmd)

    def exit_handler():
        os.remove(pid_file)

    def on_window(conn, event):
        if "ignore_focus" in event.container.marks:
            return
        if event.change == 'focus':
            if not window_stack or event.container.id != window_stack[0]:
                window_stack.insert(0, event.container.id)
                if len(window_stack) > 2:
                    del window_stack[2:]

    async def run():
        with open(pid_file, 'w') as file:
            file.write(str(os.getpid()))
        atexit.register(exit_handler)
        i3 = await Connection(auto_reconnect=True).connect()
        loop = asyncio.get_event_loop()
        loop.add_signal_handler(signal.SIGUSR1, lambda: asyncio.create_task(on_signal(i3)))
        i3.on('window::focus', on_window)
        await i3.main()

    def main():
        parser = argparse.ArgumentParser(description='i3 script to toggle between last windows.')
        parser.add_argument('--stay-in-workspace', action=argparse.BooleanOptionalAction, default=False)
        config["stay_in_workspace"] = parser.parse_args().stay_in_workspace
        asyncio.run(run())

    main()
  '';

  swapFocusScript = pkgs.writeShellScript "i3-swap-focus" ''
    exec ${pkgs.python3.withPackages (ps: [ ps.i3ipc ])}/bin/python3 ${swapFocusPy} "$@"
  '';

  # i3 startup wrapper: 기존 데몬 종료 후 재시작
  # i3에서 `;`는 i3 명령 분리자이므로 반드시 별도 스크립트로 감싸야 함
  swapFocusStartup = pkgs.writeShellScript "i3-swap-focus-start" ''
    [ -f "$XDG_RUNTIME_DIR/swap_focus.pid" ] && kill "$(cat "$XDG_RUNTIME_DIR/swap_focus.pid")" 2>/dev/null
    sleep 0.3
    exec ${swapFocusScript}
  '';

  # Scratchpad toggle script (from regolith, improved)
  # Shows scratchpad window if exists, otherwise creates it
  # Improvements:
  # - Tracks window ID to avoid marking wrong window
  # - Timeout for i3-msg subscribe (prevents infinite wait)
  scratchpad-toggle = pkgs.writeShellScript "scratchpad-toggle" ''
    if [ $# -ne 2 ]; then
      echo "Usage: $0 <i3_mark> <launch_cmd>"
      exit 1
    fi

    I3_MARK=$1
    LAUNCH_CMD=$2

    # Check if mark already exists
    mark_exists() {
      ${pkgs.i3}/bin/i3-msg -t get_marks | ${pkgs.gnugrep}/bin/grep -q "\"$I3_MARK\""
    }

    scratchpad_show() {
      ${pkgs.i3}/bin/i3-msg "[con_mark=$I3_MARK]" scratchpad show
    }

    # List all managed X11 window con-ids (leaf windows have non-null .window).
    # focus-independent: 새 창 감지를 focus 변화가 아니라 window-id diff 로 한다
    # → emacsclient 뜨는 찰나 focus 가 다른 창에 있어도 엉뚱한 창을 마킹하지 않음.
    list_window_ids() {
      ${pkgs.i3}/bin/i3-msg -t get_tree | ${pkgs.jq}/bin/jq -r '.. | objects | select(.window? != null) | .id'
    }

    # If mark exists, just toggle scratchpad visibility
    if mark_exists; then
      scratchpad_show
      exit 0
    fi

    # Snapshot window ids before launching
    BEFORE=$(list_window_ids)

    # Launch the command
    eval "$LAUNCH_CMD" &

    # Wait for a NEW window to appear, then target it explicitly by con id
    MAX_WAIT=50  # 5 seconds (50 * 100ms)
    for i in $(seq 1 $MAX_WAIT); do
      sleep 0.1
      NEW_WINDOW_ID=$(list_window_ids | ${pkgs.gnugrep}/bin/grep -vxF "$BEFORE" | head -1)

      if [ -n "$NEW_WINDOW_ID" ]; then
        # Mark/move by con id (focus 가 그새 다른 창으로 튀어도 정확히 그 창을 겨냥)
        ${pkgs.i3}/bin/i3-msg "[con_id=$NEW_WINDOW_ID]" mark "$I3_MARK"
        ${pkgs.i3}/bin/i3-msg "[con_id=$NEW_WINDOW_ID]" move scratchpad
        scratchpad_show
        exit 0
      fi
    done

    echo "Warning: Timed out waiting for new window" >&2
    exit 1
  '';

  i3status-conf = pkgs.writeText "i3status.conf" ''
    general {
        output_format = i3bar
        colors = true
        color_good = "${solarized.green}"
        color_bad = "${solarized.red}"
        color_degraded = "${solarized.yellow}"
    }

    order += "read_file emacs_task"
    order += "volume master"
    order += "battery all"
    order += "ethernet _first_"
    order += "disk /"
    order += "load"
    order += "memory"
    order += "tztime local"

    read_file emacs_task {
        format = "Task: %content"
        path = "${config.home.homeDirectory}/.emacs.d/current-task"
        color_good = "${solarized.cyan}"
    }

    volume master {
        format = "♪ %volume"
        format_muted = "♪ muted (%volume)"
        device = "default"
        mixer = "Master"
        mixer_idx = 0
        min_width = "♪ 100%"
        align = "left"
    }

    battery all {
        format = "%status %percentage %remaining"
        format_down = "No battery"
        status_chr = "⚡"
        status_bat = "🔋"
        status_unk = "?"
        status_full = "☻"
        path = "/sys/class/power_supply/BAT%d/uevent"
        low_threshold = 10
        min_width = "🔋 100% 00:00:00"
        align = "left"
    }

    ethernet _first_ {
        format_up = "E: %ip (%speed)"
        format_down = "E: down"
        min_width = "E: 000.000.000.000 (1000M)"
        align = "left"
    }

    disk "/" {
        format = "/ %avail"
        min_width = "  / 000.0 GiB  "
        align = "center"
    }

    load {
        format = "%1min"
        min_width = "00.00"
        align = "right"
    }

    memory {
        format = "%used / %total"
        threshold_degraded = "1G"
        format_degraded = "MEMORY < %available"
        min_width = "00.00 GiB / 00.00 GiB"
        align = "left"
    }

    tztime local {
        format = "  %Y-%m-%d %H:%M:%S  "
        timezone = "Asia/Seoul"
    }
  '';
in {
  # Start from i3; tie the tray process to the graphical session.
  systemd.user.services.flameshot = {
    Unit = {
      Description = "Flameshot screenshot tray";
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = "org.flameshot.Flameshot";
      ExecStart = "${pkgs.flameshot}/bin/flameshot";
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };

  xsession.windowManager.i3 = {
    enable = true;

    config = {
      modifier = mod;

      # Fonts
      fonts = fonts;

      # Gaps (from Xresources)
      gaps = {
        inner = 12;
        outer = 8;
      };

      # Window appearance
      window = {
        border = 5;  # Xresources: wm.window.border.size
        titlebar = true;
      };

      floating = {
        border = 5;
        modifier = mod;
        criteria = [
          { title = "^float$"; }
        ];
      };

      # Force border on apps that request no decoration (like ghostty)
      window.commands = [
        {
          command = "border normal 5";
          criteria = { class = "com.mitchellh.ghostty"; };
        }
        {
          command = "border normal 5";
          criteria = { class = "ghostty"; };
        }
      ];

      focus = {
        followMouse = false;
      };

      #---------------------------------------------------------------------
      # Workspace to monitor assignment
      # eDP-1 (노트북): 1-5, HDMI-1 (외부 모니터): 6-10
      #---------------------------------------------------------------------
      workspaceOutputAssign = [
        { workspace = "1"; output = "eDP-1"; }
        { workspace = "2"; output = "eDP-1"; }
        { workspace = "3"; output = "eDP-1"; }
        { workspace = "4"; output = "eDP-1"; }
        { workspace = "5"; output = "eDP-1"; }
        { workspace = "6"; output = "HDMI-1"; }
        { workspace = "7"; output = "HDMI-1"; }
        { workspace = "8"; output = "HDMI-1"; }
        { workspace = "9"; output = "HDMI-1"; }
        { workspace = "10"; output = "HDMI-1"; }
      ];

      #---------------------------------------------------------------------
      # Colors (Custom from Xresources)
      #---------------------------------------------------------------------
      colors = {
        focused = {
          border = "#00E5FF";       # Xresources: cyan
          background = "#00E5FF";
          text = "#000000";
          indicator = "#FF8C00";    # Xresources: orange indicator
          childBorder = "#00E5FF";
        };
        focusedInactive = {
          border = "#1a1a2e";
          background = "#1a1a2e";
          text = "#888888";
          indicator = "#1a1a2e";
          childBorder = "#1a1a2e";
        };
        unfocused = {
          border = "#1a1a2e";       # Xresources: dark navy
          background = "#0f0f23";   # Xresources: darker navy
          text = "#888888";
          indicator = "#0f0f23";
          childBorder = "#1a1a2e";
        };
        urgent = {
          border = "#FF6600";       # Xresources: orange
          background = "#FF6600";
          text = "#FFFFFF";
          indicator = "#FF6600";
          childBorder = "#FF6600";
        };
        placeholder = {
          border = "#0f0f23";
          background = "#0f0f23";
          text = "#888888";
          indicator = "#0f0f23";
          childBorder = "#0f0f23";
        };
        background = "#0f0f23";
      };

      #---------------------------------------------------------------------
      # Keybindings
      #---------------------------------------------------------------------
      keybindings = lib.mkMerge [
        # Workspace 1-10 (using mkMerge for dynamic generation)
        (builtins.listToAttrs (map (n: {
          name = "${mod}+${toString n}";
          value = "workspace number ${toString n}";
        }) (lib.range 1 9)))

        (builtins.listToAttrs (map (n: {
          name = "${mod}+Shift+${toString n}";
          value = "move container to workspace number ${toString n}";
        }) (lib.range 1 9)))

        # Main keybindings
        {
          # Terminal
          "${mod}+Return" = "exec ${pkgs.ghostty}/bin/ghostty --gtk-single-instance=false";

          # Kill window
          "${mod}+Shift+q" = "kill";

          # Rofi launcher
          "${mod}+d" = "exec ${
              pkgs.writeShellScript "rofi-launcher" ''
                ${pkgs.rofi}/bin/rofi \
                  -modi 'combi' \
                  -combi-modi "window,drun,run" \
                  -font '${fontName} ${toString fontSize}' \
                  -show combi
              ''
            }";
          # 워크스페이스 순환 (현재 출력 기준)
          "${mod}+Tab" = "workspace next_on_output";
          "${mod}+Shift+Tab" = "workspace prev_on_output";
          "${mod}+Shift+d" = "exec ${pkgs.rofi}/bin/rofi -show run -font '${fontName} ${toString fontSize}'";

          # Edit input field with Emacs
          "${mod}+i" = "exec edit-input";

          # Toggle compositor (picom)
          "${mod}+c" = "exec --no-startup-id pkill picom || ${pkgs.picom}/bin/picom -b";

          # Notifications (dunst control)
          "${mod}+n" = "exec ${pkgs.dunst}/bin/dunstctl close";
          "${mod}+Shift+n" = "exec ${pkgs.dunst}/bin/dunstctl close-all";
          "${mod}+Shift+grave" = "exec ${pkgs.dunst}/bin/dunstctl history-pop";
          "${mod}+Shift+period" = "exec ${pkgs.dunst}/bin/dunstctl action";

          # 모니터(워크스페이스 그룹) 간 포커스 전환: eDP(1-5) ↔ HDMI(6-10)
          # 출력 2개면 토글, 모니터 1개(노트북 단독)면 무동작
          "${mod}+grave" = "focus output next";

          # i3-swap-focus: 마지막 두 창 사이 포커스 토글 (레골리스 방식)
          "${mod}+period" = "exec --no-startup-id pkill -USR1 -F \"$XDG_RUNTIME_DIR/swap_focus.pid\"";

          # Focus (vim keys)
          "${mod}+h" = "focus left";
          "${mod}+j" = "focus down";
          "${mod}+k" = "focus up";
          "${mod}+l" = "focus right";

          # Focus (arrow keys)
          "${mod}+Left" = "focus left";
          "${mod}+Down" = "focus down";
          "${mod}+Up" = "focus up";
          "${mod}+Right" = "focus right";

          # Move window (vim keys)
          "${mod}+Shift+h" = "move left";
          "${mod}+Shift+j" = "move down";
          "${mod}+Shift+k" = "move up";
          "${mod}+Shift+l" = "move right";

          # Move window (arrow keys)
          "${mod}+Shift+Left" = "move left";
          "${mod}+Shift+Down" = "move down";
          "${mod}+Shift+Up" = "move up";
          "${mod}+Shift+Right" = "move right";

          # Split orientation (Regolith style: g=horizontal, v=vertical)
          "${mod}+g" = "split h";
          "${mod}+v" = "split v";

          # Fullscreen
          "${mod}+f" = "fullscreen toggle";

          # Container layout
          "${mod}+s" = "layout stacking";
          "${mod}+w" = "layout tabbed";

          # Toggle floating (Regolith style: Shift+f)
          "${mod}+Shift+f" = "floating toggle";

          # Change focus between tiling/floating (Regolith style: Shift+t)
          "${mod}+Shift+t" = "focus mode_toggle";

          # Focus parent/child (Regolith style: a=parent, z=child)
          "${mod}+a" = "focus parent";
          "${mod}+z" = "focus child";

          # Workspace 10 (special case for 0 key)
          "${mod}+0" = "workspace number 10";
          "${mod}+Shift+0" = "move container to workspace number 10";

          # System control
          "${mod}+Shift+c" = "reload";
          "${mod}+Shift+r" = "restart";
          "${mod}+Shift+e" = ''exec "i3-nagbar -t warning -m 'Exit i3?' -B 'Yes' 'i3-msg exit'"'';

          # Lock screen
          "${mod}+Shift+x" = "exec ${pkgs.i3lock}/bin/i3lock -c ${solarized.base03}";

          # Volume control
          "XF86AudioRaiseVolume" = "exec --no-startup-id ${pkgs.pulseaudio}/bin/pactl set-sink-volume @DEFAULT_SINK@ +5%";
          "XF86AudioLowerVolume" = "exec --no-startup-id ${pkgs.pulseaudio}/bin/pactl set-sink-volume @DEFAULT_SINK@ -5%";
          "XF86AudioMute" = "exec --no-startup-id ${pkgs.pulseaudio}/bin/pactl set-sink-mute @DEFAULT_SINK@ toggle";
          "XF86AudioMicMute" = "exec --no-startup-id ${pkgs.pulseaudio}/bin/pactl set-source-mute @DEFAULT_SOURCE@ toggle";

          # Brightness control (Intel backlight)
          "XF86MonBrightnessUp" = "exec --no-startup-id ${pkgs.brightnessctl}/bin/brightnessctl set +5%";
          "XF86MonBrightnessDown" = "exec --no-startup-id ${pkgs.brightnessctl}/bin/brightnessctl set 5%-";

          # Keyboard backlight control (Samsung Galaxy Book)
          "XF86KbdBrightnessUp" = "exec --no-startup-id ${pkgs.brightnessctl}/bin/brightnessctl --device='samsung-galaxybook::kbd_backlight' set +1";
          "XF86KbdBrightnessDown" = "exec --no-startup-id ${pkgs.brightnessctl}/bin/brightnessctl --device='samsung-galaxybook::kbd_backlight' set 1-";

          # Screenshot (Super+p is available on keyboards without Print).
          "${mod}+p" = "exec --no-startup-id ${pkgs.systemd}/bin/systemctl --user start flameshot.service && ${pkgs.flameshot}/bin/flameshot gui";
          "Print" = "exec --no-startup-id ${pkgs.scrot}/bin/scrot '%Y-%m-%d_%H-%M-%S.png' -e 'mv $f ~/Pictures/'";
          "${mod}+Print" = "exec --no-startup-id ${pkgs.scrot}/bin/scrot -u '%Y-%m-%d_%H-%M-%S.png' -e 'mv $f ~/Pictures/'";
          "${mod}+Shift+Print" = "exec --no-startup-id ${pkgs.scrot}/bin/scrot -s '%Y-%m-%d_%H-%M-%S.png' -e 'mv $f ~/Pictures/'";

          # Scratchpad (Regolith style: Ctrl+a=show, Ctrl+m=move)
          # -s user: GUI Emacs 소켓 (agent daemon은 -s server 사용)
          "${mod}+m" = "exec --no-startup-id ${scratchpad-toggle} 'scratch-emacs' '${config.programs.emacs.finalPackage}/bin/emacsclient -c -s user'";
          "${mod}+Ctrl+a" = "scratchpad show";
          "${mod}+Ctrl+m" = "move scratchpad";

          # Browsers
          "${mod}+Shift+Return" = "exec firefox";
          "${mod}+Ctrl+Return" = "exec microsoft-edge";

          # Additional terminal (WezTerm)
          "${mod}+${alt}+Return" = "exec ${pkgs.wezterm}/bin/wezterm";

          # Emacs Everywhere: system-wide quick edit popup
          # 한/영 전환, 임시 변환, 외부 앱 입력창 다듬기에 사용.
          "${mod}+e" = ''exec --no-startup-id ${config.programs.emacs.finalPackage}/bin/emacsclient -s user --eval "(emacs-everywhere)"'';

          # Whisper PTT 워키토키 (F1 누르면 녹음, 떼면 전송)
          # DISABLED: F1 conflicts with Emacs/pi window switching
          # "F1" = "exec --no-startup-id ${whisperPttScript} start";

          # Resize mode
          "${mod}+r" = "mode resize";
        }
      ];

      #---------------------------------------------------------------------
      # Resize mode
      #---------------------------------------------------------------------
      modes = {
        resize = {
          # Vim keys
          h = "resize shrink width 10 px or 10 ppt";
          j = "resize grow height 10 px or 10 ppt";
          k = "resize shrink height 10 px or 10 ppt";
          l = "resize grow width 10 px or 10 ppt";

          # Arrow keys
          Left = "resize shrink width 10 px or 10 ppt";
          Down = "resize grow height 10 px or 10 ppt";
          Up = "resize shrink height 10 px or 10 ppt";
          Right = "resize grow width 10 px or 10 ppt";

          # Exit resize mode
          Return = "mode default";
          Escape = "mode default";
          "${mod}+r" = "mode default";
        };
      };

      #---------------------------------------------------------------------
      # Status bar (i3status - simpler, reliable tray support)
      #---------------------------------------------------------------------
      bars = [{
        statusCommand = "${pkgs.i3status}/bin/i3status -c ${i3status-conf}";
        position = "top";
        trayOutput = "primary";  # Enable system tray for fcitx5 indicator
        fonts = {
          names = [ fontName ];
          size = barFontSize * 1.0;
        };

        colors = {
          background = "#0f0f23";
          statusline = "#ffffff";
          separator = "#666666";

          focusedWorkspace = {
            border = "#00E5FF";
            background = "#00E5FF";
            text = "#000000";
          };
          activeWorkspace = {
            border = "#1a1a2e";
            background = "#1a1a2e";
            text = "#ffffff";
          };
          inactiveWorkspace = {
            border = "#0f0f23";
            background = "#0f0f23";
            text = "#888888";
          };
          urgentWorkspace = {
            border = "#FF6600";
            background = "#FF6600";
            text = "#FFFFFF";
          };
          bindingMode = {
            border = "#FF8C00";
            background = "#FF8C00";
            text = "#FFFFFF";
          };
        };

        # Raw i3 config for system tray
        extraConfig = ''
          tray_output primary
          tray_padding 4
        '';
      }];

      #---------------------------------------------------------------------
      # Startup applications
      #---------------------------------------------------------------------
      startup = [
        { command = "${pkgs.systemd}/bin/systemctl --user start flameshot.service"; notification = false; }
        # Keep the laptop display awake; manual and suspend locking still work.
        { command = "${pkgs.xset}/bin/xset ${if currentSystemName == "laptop" then "s off" else "s 10800 10800"}"; notification = false; }
        { command = "${pkgs.xset}/bin/xset ${if currentSystemName == "laptop" then "-dpms" else "dpms 0 0 18000"}"; notification = false; }

        # Lock screen setup
        { command = "${pkgs.xss-lock}/bin/xss-lock --transfer-sleep-lock -- ${pkgs.i3lock}/bin/i3lock --nofork"; notification = false; }

        # Wallpaper
        { command = "${pkgs.feh}/bin/feh --bg-scale ~/.config/nixos-wallpaper.png"; notification = false; }

        # Keyboard layout
        # { command = "${pkgs.setxkbmap}/bin/setxkbmap -layout us"; notification = false; }  # For English-only
        { command = "${pkgs.setxkbmap}/bin/setxkbmap -layout kr -variant kr104 -option korean:ralt_hangul -option caps:menu"; notification = false; }

        # SNI to XEmbed proxy (required for fcitx5 indicator in i3bar)
        { command = "${pkgs.snixembed}/bin/snixembed --fork"; notification = false; }

        # System tray applets
        { command = "${pkgs.networkmanagerapplet}/bin/nm-applet"; notification = false; }
        { command = "${pkgs.blueman}/bin/blueman-applet"; notification = false; }

        # Compositor managed by services.picom (see modules/picom.nix)
        # Can be toggled with Mod+c

        # Notifications are handled by services.dunst (see modules/dunst.nix)

        # Korean input method - fcitx5
        { command = "${pkgs.fcitx5}/bin/fcitx5 -d -s 3"; notification = false; }
        { command = "sleep 1 && ${pkgs.fcitx5}/bin/fcitx5-remote -s hangul"; notification = false; }

        # fcitx5 per-app 그룹 자동 전환 (wezterm → Default, 그 외 → Korean)
        { command = "$HOME/.local/bin/i3-fcitx5-group"; notification = false; }

        # [ARCHIVED] kime startup - kept for reference
        # Reason: kime X11 Consume blocks Hangul/S-Space from reaching Kitty/KKP (2026-04-11)
        # { command = "${pkgs.kime}/bin/kime"; notification = false; }

        # Auto-detect and apply monitor configuration
        { command = "${pkgs.autorandr}/bin/autorandr --change${lib.optionalString (currentSystemName == "thinkpad") " --default thinkpad"}"; notification = false; }

        # i3-swap-focus 데몬: Super+period로 마지막 두 창 토글
        # always=true + pkill 가드: i3 restart 후에도 데몬 재기동
        { command = "${swapFocusStartup}"; notification = false; always = true; }
      ];
    };

    # --release 바인딩은 keybindings map에서 지원 안 하므로 extraConfig로
    extraConfig = ''
      # Whisper PTT: F1 떼면 녹음 중지 + 전송
      # DISABLED: F1 conflicts with Emacs/pi window switching
      # bindsym --release F1 exec --no-startup-id ${whisperPttScript} stop
    '';
  };
}
