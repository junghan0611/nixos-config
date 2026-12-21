{
  description = "Junghan's NixOS configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Opt-in Node 26 only; leave the shared package baseline unchanged.
    nixpkgs-node26.url = "github:NixOS/nixpkgs/278fc0985ac9e8660f513971a9192699f0b63dd1";

    # Disk management
    disko = {
      url = "github:nix-community/disko/v1.11.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Home Manager for user environment management
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # TDLib 전용 unstable 입력. Telega와 stable TDLib 조합을 검증한 뒤 회수한다.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Ghostty 1.4.0 고정. 26.05와 기존 unstable 소비자 버전은 그대로 둔다.
    # GUI 프로필에만 적용(lib/mksystem.nix). ChatGPT는 26.11 stable로 회수했다.
    # stable이 Ghostty를 지원하면 이 input과 예외를 회수한다.
    nixpkgs-ghostty.url = "github:NixOS/nixpkgs/885ba4d038f10c3d17d7a92e8c3cc185b99c9158";

    # Retain the existing laptop Teams package pin during desktop-only updates.
    nixpkgs-herdr.url = "github:NixOS/nixpkgs/d5cc6833999746cffdfe0598f7bc801a57b887a9";
  };

  outputs = { self, nixpkgs, disko, home-manager, ... }@inputs:
  let
    # 26.05 이관: 커스텀 오버레이 제거.
    # ghostty/google-chrome/bun/scrcpy/microsoft-edge/pnpm 전부 26.05
    # 네이티브가 종전 unstable/pinned 이상으로 커버(edge 145 URL 수정,
    # chrome 148). 죽은 AI CLI 오버레이(codex/claude-code 등, 소비처는
    # 이미 pnpm global로 이전)와 claude-desktop(미사용) 삭제. zmx는 26.05에
    # 미등록이라 unstable 예외로 다시 추가했다. 이력은 ROADMAP.md.
    #
    # TDLib 요구 버전은 telega.el의 telega-tdlib-min-version으로 확인한다.
    # Ghostty는 별도 예외: GUI 프로필 한정으로 lib/mksystem.nix에서
    # nixpkgs-ghostty의 1.4.0을 공급한다(위 26.05 이관 설명은 당시 기준).
    overlays = [
      (final: prev: let
        unstable = import inputs.nixpkgs-unstable {
          inherit (prev.stdenv.hostPlatform) system;
        };
      in {
        inherit (unstable) tdlib;

        # Keep the explicit GUI/nox choices on the same 26.11 package set as mu.
        emacs-gtk = prev.emacs31-gtk3;
        emacs-nox = prev.emacs31-nox;

        # datasette — 로컬 sqlite를 브라우저 표로 여는 read-only 뷰어.
        # 주 소비처: Magit Forge 로컬 DB(~/doomemacs/.local/etc/forge/forge-database.sqlite).
        #
        # 왜 오버라이드가 필요한가(2026-09-04 실측): 26.05·unstable 양쪽 모두
        # `pkgs.datasette` 가 평가부터 거부된다. 의존 `asgi-csrf` 가
        # `meta.broken = python-multipart >= 0.0.26` 이고 nixpkgs의 multipart는 0.0.29다
        # (upstream simonw/asgi-csrf#38, asgi-csrf 최신도 0.11로 미해결).
        #
        # 마커를 그냥 지우지 않고 "무엇이 깨지는지"를 먼저 재봤다. asgi-csrf 테스트를
        # 돌리면 실패는 정확히 한 곳이다:
        #   asgi_csrf.py:291  TypeError: FormParser.__init__() got an unexpected keyword 'FileClass'
        # 즉 깨지는 것은 **multipart/form-data POST 파싱**뿐이다. 우리 용도(읽기 전용
        # 브라우징)는 GET 경로라 그 줄에 닿지 않는다 — forge DB 사본으로 실측 통과
        # (issue 164 rows / state='open' 57, query ~1.3ms).
        # 그래서 doCheck 을 끄고(위 한 테스트가 유일한 실패) broken 을 내린다.
        #
        # ⚠️ 경계: datasette 에서 **쓰기/폼 POST를 쓰는 순간 이 오버라이드는 부족하다**
        #    (write 플러그인, 로그인 폼 등). 그때는 오버라이드를 지우고 upstream 수정을 기다린다.
        # 회수 조건: `asgi-csrf` 의 broken 이 풀리면 이 블록을 통째로 지운다.
        datasette = prev.datasette.override {
          asgi-csrf = prev.python3Packages.asgi-csrf.overridePythonAttrs (o: {
            doCheck = false;
            meta = o.meta // { broken = false; };
          });
        };
      })
    ];

    # Helper function to create system configurations with home-manager
    mkSystem = import ./lib/mksystem.nix {
      inherit overlays nixpkgs inputs;
    };
  in {
    nixosConfigurations = rec {
      # Oracle Cloud ARM VM - full configuration with home-manager
      oracle = mkSystem "oracle" {
        system = "aarch64-linux";
        user = "junghan";
      };

      # Intel NUC x86_64 - full configuration with home-manager
      nuc = mkSystem "nuc" {
        system = "x86_64-linux";
        user = "junghan";
      };

      # Samsung NT930SBE Laptop - full configuration with home-manager
      laptop = mkSystem "laptop" {
        system = "x86_64-linux";
        user = "junghan";
      };

      cyborg = mkSystem "cyborg" {
        system = "x86_64-linux";
        user = "junghan";
      };

      tower = mkSystem "tower" {
        system = "x86_64-linux";
        user = "junghan";
      };

      cyborg-iso = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs.cyborgSystem = cyborg.config.system.build.toplevel;
        modules = [ ./modules/cyborg-iso.nix ];
      };

      # ThinkPad P16s Gen 2 (AMD) - full configuration with home-manager
      thinkpad = mkSystem "thinkpad" {
        system = "x86_64-linux";
        user = "junghan";
      };

    };
  };
}
