#!/usr/bin/env bash
# external-packages.sh — non-NixOS 외부 패키지 SSOT (설치 / 버전체크)
#
# 배경: pnpm 글로벌 패키지가 여러 곳(pnpm10 global/5, .tools, parent orphan shim)에
#   흩어져 있던 것을, 25.11→26.05 이관 + 오버레이 대청소와 함께 "한 곳"으로 일원화했다.
#   pnpm은 이제 NixOS가 소유한 단일 버전(26.05 네이티브 11.x)만 쓰고, 글로벌 shim은
#   ~/.local/share/pnpm/bin 에만 생성된다(~/.config/pnpm/rc: global-bin-dir 고정 +
#   manage-package-manager-versions=false 로 버전 스위칭 차단).
#
#   이 스크립트가 외부 패키지 목록의 SSOT다. 구 EXTERNAL_PACKAGES.md / ~/update-claude.sh
#   는 폐기(2026-07-02) — 문서는 썩는다. 목록은 코드 바로 옆 주석으로 산다.
#   run.sh 의 e)/E) 는 이 스크립트만 호출한다(목록을 run.sh 에 두지 않는다).
#
# 사용:
#   external-packages.sh check                # 설치/버전 상태 표시   (run.sh e)
#   external-packages.sh install <target>     # 설치/업그레이드        (run.sh E)
#     target = pnpm | harness | gog | uv | all
#
# ── 패키지 SSOT ──────────────────────────────────────────────────────────────
# [pnpm global]  nix pnpm 11.x. 설치: pnpm add -g <PNPM_PACKAGES>
#   clawhub                                   OpenClaw hub CLI
#   @steipete/summarize                       URL/미디어 요약 (summarize)
#   @openai/codex                             codex — curl 인스톨러가 GitHub API rate limit
#                                             (무인증 60/시간)에 걸려 403 나므로 pnpm으로 안전하게.
#   typescript                                TS 컴파일러 (LSP 서버와 별개)
#   @earendil-works/pi-coding-agent           pi — 최초 1회만. 이후 `pi update` 로 self-update.
#   wrangler                                  Cloudflare Workers CLI. 1층에서 내려온 사유(2026-09-30):
#                                             릴리즈가 주 단위로 나오는데 nixpkgs 26.05 는 4.93,
#                                             unstable 도 4.141 로 npm(4.144)을 못 따라간다. Cloudflare
#                                             기능이 몰려 들어오는 중이라 최신을 쓴다(GLG). npm판 workerd 는
#                                             glibc 동적 바이너리 — nix-ld(machines/shared.nix)로 `wrangler dev`
#                                             실측 통과. 회수조건: 릴리즈 속도가 가라앉으면 1층으로.
#   cf                                        공식 Cloudflare CLI(beta, 2026-09 출시, bin: cf·cloudflare).
#                                             전체 public API. nixpkgs 미패키징. 개인 토큰은 호출마다
#                                             `CLOUDFLARE_API_TOKEN=$(<~/.cf-token-glg) cf|wrangler …` (전역 export
#                                             금지). 권한 커버리지 진단은 agent-config cloudflare 스킬의 cf-doctor.
#
# [curl harness]  벤더 인스톨러 → 설치 후 self-update (우리가 버전에 관여하지 않음).
#   claude        https://claude.ai/install.sh            → ~/.local/bin/claude
#   antigravity   https://antigravity.google/cli/install.sh → ~/.local/bin/agy (바이너리 이름 agy)
#
# [release binary]
#   gog (gogcli)  openclaw/gogcli 릴리즈의 정적 linux_<arch> tarball 다운로드.
#     repo가 steipete → openclaw org로 이관됨(2026-07). 공개 prebuilt라 go 빌드 불필요.
#     ⚠️ 정적 링크가 핵심: 봇 컨테이너(Debian, nix store 없음)에서도 그대로 돈다.
#        `go install`(호스트 CGO=1)은 nix glibc에 동적 링크돼 컨테이너에선 loader 부재로
#        실행 실패한다(2026-07-15 확정 — 봇 배포가 이래서 막혔다). 릴리즈 정적본은 양쪽 OK.
#     → ~/.local/bin/gog (PATH). 스킬에 바이너리를 복제하지 않는다.
#     다른 호스트/봇 배포는 별도 확인하며 로컬 갱신만으로 완료로 간주하지 않는다.
#
# [uv tool] yt-dlp: 26.05의 Deno → rusty-v8 GN 빌드 실패가 시스템 rebuild를 막아 이관.
#   PyPI의 yt-dlp를 시스템 빌드와 분리한다. JS 런타임이 필요한 사이트는 별도 검증한다.
#   nixpkgs가 `broken` 마킹했다는 사실만으로는 여기로 내려오지 않는다. 무엇이 왜 깨지는지
#   먼저 재고, 우리 용도가 그 경로에 닿지 않으면 사유를 적은 오버레이로 1층에 담는다.
#   선례: datasette (2026-09-04) — asgi-csrf broken 이었으나 실패 지점이 multipart POST
#   파싱 한 곳뿐임을 확인하고 flake.nix 오버레이 + home.packages 로 갔다.
#
# 제거됨(2026-07-02, 쓰레기 정리 — 이제 안 씀):
#   gt/bd/bv/br (gastown+beads, 멀티에이전트/이슈트래킹) — plane/incidentcli 로 대체
#   CLIProxyAPI (Anthropic ToS 위반 소지) / gemini / ccr / cline /
#   @mariozechner gccli·gdcli·gmcli / grammy(라이브러리, 실행 bin 없음)
#   @github/copilot — 구독 레일 미사용으로 외부 패키지 목록에서 제거
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
info()    { echo -e "${BLUE}ℹ ${NC}$1"; }
success() { echo -e "${GREEN}✓${NC} $1"; }
warn()    { echo -e "${YELLOW}⚠${NC} $1"; }
error()   { echo -e "${RED}✗${NC} $1"; }

# pnpm global SSOT — 이 배열이 곧 `pnpm add -g` 대상 집합이다.
PNPM_PACKAGES=(
    clawhub
    @steipete/summarize
    @openai/codex
    typescript
    @earendil-works/pi-coding-agent
    wrangler
    cf
    @pnp/cli-microsoft365
)

# check 표시용: "표시 라벨 → npm 패키지명" (버전 비교에 npm view 사용)
declare -A PNPM_CHECK=(
    [clawhub]="clawhub"
    [summarize]="@steipete/summarize"
    [codex]="@openai/codex"
    [pi-coding-agent]="@earendil-works/pi-coding-agent"
    [wrangler]="wrangler"
    [cf]="cf"
    [m365]="@pnp/cli-microsoft365"
)

# uv tool SSOT — 이 배열이 곧 `uv tool install` 대상 집합이다.
UV_TOOLS=(yt-dlp)

# ── preflight ────────────────────────────────────────────────────────────────
# pnpm 은 global-bin-dir(~/.config/pnpm/rc) 이 PATH 에 없으면 `add -g`/`list -g` 를
# 전부 거부한다: "The configured global bin directory ... is not in PATH".
# 이게 설치 실패처럼 보여서 레지스트리·캐시를 의심하게 만드는데, 원인은 PATH 다.
# (2026-07-13: ~/.env.local 이 v10 시절 PATH 스냅샷을 통째로 export 해서
#  $PNPM_HOME/bin 을 부모 $PNPM_HOME 으로 밀어내고 있었다. 시크릿 파일에 PATH 를
#  박지 않는다 — PATH SSOT 는 shell.nix 의 home.sessionPath.)
# 여기서는 진단만 하고 이 스크립트 실행 동안만 교정한다. 쉘 자체는 사용자가 고친다.
ensure_pnpm_bin_on_path() {
    local pnpm_bin="${PNPM_HOME:-$HOME/.local/share/pnpm}/bin"
    case ":$PATH:" in
        *":$pnpm_bin:"*) return 0 ;;
    esac
    warn "PATH 에 pnpm global-bin-dir 이 없다: $pnpm_bin"
    warn "  이 상태면 pnpm 은 모든 -g 명령을 거부한다. 이 스크립트 실행 동안만 PATH 에 붙인다."
    warn "  항구 수정: 로그인 쉘 PATH 를 통째로 덮어쓰는 곳이 없는지 확인(예: ~/.env.local 의 export PATH=)."
    # 뒤에 붙인다 — pnpm 은 "PATH 안에 있기만" 하면 된다. 앞에 붙이면 pnpm 글로벌의
    # 묵은 shim(예: @anthropic-ai/claude-code)이 curl 하네스(~/.local/bin/claude)를
    # 가려서, check 가 엉뚱한 바이너리의 버전을 보고한다.
    export PATH="$PATH:$pnpm_bin"
}

# ── install ──────────────────────────────────────────────────────────────────
# pnpm 메타데이터 캐시만 삭제한다. 패키지 tarball(store)은 건드리지 않으므로
# 잃는 것은 재다운로드 수십 초뿐이다. pnpm 에는 npm 의 --prefer-online 에 해당하는
# 플래그가 없어서(11.x 기준 add 는 이를 거부한다) 캐시를 직접 비우는 게 유일한 수단.
purge_pnpm_metadata() {
    local cache_dir
    cache_dir=$(pnpm config get cache-dir 2>/dev/null || true)
    [[ -z "$cache_dir" || "$cache_dir" == "undefined" ]] && cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/pnpm"
    if [[ ! -d "$cache_dir" ]]; then
        warn "pnpm 캐시 디렉토리를 못 찾음: $cache_dir"
        return 1
    fi
    # v11/metadata, v11/metadata-full — major 버전 디렉토리는 pnpm 이 바뀌면 달라진다.
    find "$cache_dir" -mindepth 2 -maxdepth 2 -type d -name 'metadata*' -exec rm -rf {} + 2>/dev/null || true
    info "pnpm 메타데이터 캐시 삭제 (store 는 무사): $cache_dir"
}

install_pnpm() {
    ensure_pnpm_bin_on_path
    info "pnpm global (SSOT ${#PNPM_PACKAGES[@]}개) 설치/업그레이드..."
    if pnpm add -g "${PNPM_PACKAGES[@]}"; then
        success "pnpm global updated"
        return 0
    fi

    # 1차 폴백 — 묵은 메타데이터 캐시. pnpm 이 실제로 존재하는 하위 의존성 버전을
    #   "없는 버전"(ERR_PNPM_NO_MATCHING_VERSION)으로 오판해 설치 전체를 세우는 일이 있다.
    echo ""
    warn "일괄 설치 실패 — 메타데이터 캐시가 묵었을 수 있다. 캐시 비우고 1회 재시도."
    if purge_pnpm_metadata && pnpm add -g "${PNPM_PACKAGES[@]}"; then
        success "pnpm global updated (메타데이터 갱신 후)"
        return 0
    fi

    # 2차 폴백 — pnpm 은 패키지마다 별도 디렉토리에 설치하지만 `add -g A B C` 는 한 프로세스라
    #   첫 실패에서 뒤 패키지는 시작조차 못 한다. harness 와 같은 원칙으로 개별로 돌려
    #   한 놈의 upstream 사정이 나머지(codex 등)를 막지 않게 한다.
    echo ""
    warn "여전히 실패 — 패키지별 개별 설치로 폴백 (나머지는 계속 진행)"
    local fails=""
    for pkg in "${PNPM_PACKAGES[@]}"; do
        if pnpm add -g "$pkg"; then
            success "$pkg"
        else
            warn "$pkg 실패"; fails+=" $pkg"
        fi
    done

    echo ""
    if [[ -z "$fails" ]]; then
        success "pnpm global updated (개별 폴백)"
    else
        warn "pnpm 실패:$fails — upstream 레지스트리의 일시적 상태일 수 있다(재시도 가능)"
    fi
}

install_harness() {
    # 벤더 curl 인스톨러 (설치 후 self-update). 벤더별 독립 실행 —
    # 하나가 실패(네트워크/일시적 오류)해도 나머지는 계속 진행한다.
    # (다운로드→실행 2단계로 나눠 `curl|sh` 의 pipe 성공 마스킹도 방지.)
    info "harness(curl): claude / antigravity — 벤더별 독립 설치·업데이트..."
    local fails=""
    _harness_one() {
        local name="$1" url="$2" runner="${3:-bash}" tmp
        tmp=$(mktemp)
        if curl -fsSL "$url" -o "$tmp" && [[ -s "$tmp" ]]; then
            if "$runner" "$tmp"; then success "$name updated"; else warn "$name 인스톨러 실행 실패"; fails+=" $name"; fi
        else
            warn "$name 다운로드 실패 (건너뜀)"; fails+=" $name"
        fi
        rm -f "$tmp"
    }
    _harness_one claude      https://claude.ai/install.sh              bash
    _harness_one antigravity https://antigravity.google/cli/install.sh bash
    echo ""
    if [[ -z "$fails" ]]; then success "harness 전체 완료"; else warn "harness 실패:$fails (일시적일 수 있음 — 재시도 가능)"; fi
}

install_gog() {
    # gogcli 공개 릴리즈 정적 바이너리 (go 빌드 아님 — 정적본이라 봇 컨테이너와 공유 가능)
    info "gog (gogcli 공개 릴리즈) 설치..."
    local repo="openclaw/gogcli" arch json tag ver url tmp member installed_version
    case "$(uname -m)" in
        aarch64|arm64) arch="linux_arm64" ;;
        x86_64|amd64)  arch="linux_amd64" ;;
        *) warn "gog: 미지원 arch $(uname -m)"; return 1 ;;
    esac
    # 응답을 변수에 받는다: `curl | grep -m1`은 grep이 파이프를 조기에 닫아
    # curl이 SIGPIPE로 죽고 pipefail+set -e가 스크립트를 중단시킨다(2026-07-15 실측).
    json=$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest") \
        || { warn "gog: 릴리즈 조회 실패 (네트워크/rate limit)"; return 1; }
    tag=$(printf '%s' "$json" | grep -m1 '"tag_name"' | cut -d'"' -f4) || return 1
    if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        warn "gog: 릴리즈 태그 파싱 실패"; return 1
    fi
    ver="${tag#v}"
    url="https://github.com/$repo/releases/download/$tag/gogcli_${ver}_${arch}.tar.gz"
    tmp=$(mktemp -d)
    # 공식 tarball은 gog 또는 ./gog를 담는다. 정확히 한 파일만 선택한다.
    # 다운로드·압축·정적 링크·버전을 모두 확인하기 전에는 기존 설치를 건드리지 않는다.
    if ! curl -fsSL "$url" -o "$tmp/g.tgz" \
        || ! tar tzf "$tmp/g.tgz" > "$tmp/members"; then
        warn "gog 다운로드/압축 검사 실패 (URL: $url)"
        rm -rf "$tmp"; return 1
    fi
    member=$(grep -xE '(\./)?gog' "$tmp/members" || true)
    if [[ "$member" != "gog" && "$member" != "./gog" ]] \
        || ! tar xzf "$tmp/g.tgz" -C "$tmp" -- "$member" \
        || [[ ! -f "$tmp/gog" || -L "$tmp/gog" ]] \
        || ! file "$tmp/gog" | grep -q 'statically linked'; then
        warn "gog 실행 파일/정적 링크 검사 실패 — 기존 설치 유지"
        rm -rf "$tmp"; return 1
    fi
    if ! installed_version=$("$tmp/gog" --version) \
        || [[ "${installed_version%% *}" != "$tag" ]]; then
        warn "gog 버전 검사 실패 — 기존 설치 유지"
        rm -rf "$tmp"; return 1
    fi
    if ! install -Dm755 "$tmp/gog" "$HOME/.local/bin/gog"; then
        warn "gog 설치 실패"; rm -rf "$tmp"; return 1
    fi
    rm -rf "$tmp"
    # 옛 화석 정리: ~/go/bin/gog (구 go install 산물, PATH에서 ~/.local/bin 앞을 가림)
    if [[ -f "$HOME/go/bin/gog" ]]; then
        rm -f "$HOME/go/bin/gog"
        info "gog: ~/go/bin 화석 제거"
    fi
    success "gog $installed_version → ~/.local/bin/gog (정적)"
    return 0
}

install_uv() {
    if ! command -v uv >/dev/null 2>&1; then
        warn "uv 없음 — 건너뜀"
        return 0
    fi
    # 선언 우선: SSOT 배열에 있는데 안 깔린 것을 먼저 깐다. 예전엔 upgrade --all 만
    # 있어서 "선언은 있는데 이 기기엔 없는" 상태를 영영 고치지 못했다(설치된 게 0개면
    # upgrade --all 은 조용한 no-op 다).
    if [[ ${#UV_TOOLS[@]} -eq 0 ]]; then
        info "uv tools: 선언된 것이 없다 (SSOT 0개) — 건너뜀"
        return 0
    fi
    info "uv tools (SSOT ${#UV_TOOLS[@]}개) 설치/업그레이드..."
    local fails=""
    for tool in "${UV_TOOLS[@]}"; do
        if uv tool install "$tool"; then
            success "$tool"
        else
            warn "$tool 설치 실패"; fails+=" $tool"
        fi
    done
    uv tool upgrade --all >/dev/null 2>&1 || warn "uv tool upgrade 실패"
    if [[ -z "$fails" ]]; then success "uv tools updated"; else warn "uv 실패:$fails"; fi
}

# ── check ────────────────────────────────────────────────────────────────────
check() {
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e "${GREEN}External Packages — Version Check${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    local has_update=0

    echo ""
    echo -e "${YELLOW}[pnpm global]${NC}"
    ensure_pnpm_bin_on_path
    # `pnpm list -g` 는 한 번만 부른다. 실패하면 그 사실을 삼키지 않는다 —
    # 예전엔 실패 출력이 비면서 전 패키지가 "not installed" 로 오탐되고,
    # 그 분기가 has_update 를 세우지 않아 마지막에 "패키지 최신" 이라는
    # 거짓 성공까지 찍혔다.
    local glist
    if ! glist=$(pnpm list -g 2>&1); then
        error "pnpm list -g 실패 — 아래가 진짜 원인이다(레지스트리 문제가 아니다):"
        echo "$glist" | sed 's/^/      /'
        has_update=1
    fi
    for label in clawhub summarize codex pi-coding-agent wrangler cf m365; do
        local pkg="${PNPM_CHECK[$label]}" cur lat
        # `├── <pkg>@<ver>` 에서 npm 이름으로 정확히 집는다 — 라벨 부분일치(cf)와
        # 프리릴리즈 버전(1.0.0-beta.5)을 `[\d.]+$` 로는 못 읽는다.
        cur=$(grep -oP "── \Q$pkg\E@\K\S+" <<< "$glist" | head -1 || true)
        lat=$(npm view "$pkg" version 2>/dev/null || true)
        if [[ -z "$cur" ]]; then
            echo -e "  ${RED}✗${NC} $label: not installed (latest: ${lat:-?})"
            has_update=1
        elif [[ "$cur" == "$lat" ]]; then
            echo -e "  ${GREEN}✓${NC} $label: $cur (up to date)"
        else
            echo -e "  ${YELLOW}⬆${NC} $label: $cur → ${lat:-?}"
            has_update=1
        fi
    done

    echo ""
    echo -e "${YELLOW}[curl harness] (self-update — 버전만 표시)${NC}"
    # 라벨 → 실제 바이너리명 (antigravity 의 바이너리는 agy)
    declare -A HARNESS_BIN=( [claude]="claude" [antigravity]="agy" )
    for label in claude antigravity; do
        local bin="${HARNESS_BIN[$label]}"
        if command -v "$bin" >/dev/null 2>&1; then
            echo -e "  ${GREEN}✓${NC} $label ($bin): $("$bin" --version 2>/dev/null | head -1)"
        else
            echo -e "  ${RED}✗${NC} $label ($bin): not installed"
        fi
    done

    echo ""
    echo -e "${YELLOW}[release binary] (설치 버전만 표시)${NC}"
    if command -v gog >/dev/null 2>&1; then
        echo -e "  ${GREEN}✓${NC} gog: $(gog --version 2>/dev/null | head -1)"
    else
        echo -e "  ${RED}✗${NC} gog: not installed"
    fi

    echo ""
    echo -e "${YELLOW}[uv tools]${NC}"
    if command -v uv >/dev/null 2>&1; then
        # 설치된 것을 나열하는 게 아니라 "선언된 것이 있는가"를 본다 —
        # 나열만 하면 SSOT에 있는데 이 기기에 없는 상태가 초록으로 안 보이고 그냥 사라진다.
        local ulist
        ulist=$(uv tool list 2>/dev/null || true)
        [[ ${#UV_TOOLS[@]} -eq 0 ]] && echo "  (선언된 uv tool 없음 — 전부 1층에 있다)"
        for tool in "${UV_TOOLS[@]:-}"; do
            [[ -z "$tool" ]] && continue
            local uver
            uver=$(grep -m1 "^$tool " <<< "$ulist" | awk '{print $2}' || true)
            if [[ -n "$uver" ]]; then
                echo -e "  ${GREEN}✓${NC} $tool: $uver"
            else
                echo -e "  ${RED}✗${NC} $tool: not installed (install uv)"
                has_update=1
            fi
        done
    else
        echo -e "  ${RED}✗${NC} uv not found"
        has_update=1
    fi

    echo ""
    if [[ $has_update -eq 1 ]]; then
        warn "미설치/업데이트 대상이 있습니다: install <pnpm|uv|all> (위 ✗/⬆ 참고)"
    else
        success "외부 패키지 최신."
    fi
}

# Headless vendor bundle (includes its own Node); no GUI or service activation.
install_orca() (
    set -euo pipefail
    local arch tag archive tmp dest link pending
    case "$(uname -m)" in
        aarch64) arch=arm64 ;;
        x86_64) arch=x64 ;;
        *) echo 'Unsupported Orca architecture' >&2; exit 1 ;;
    esac
    [[ $(uname -s) == Linux ]]
    tag=$(gh release view -R stablyai/orca --json tagName --jq .tagName)
    [[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
    archive="orca-server-linux-$arch.tar.gz"
    dest="$HOME/.local/opt/orca-server-${tag#v}"
    link="$HOME/.local/bin/orca"
    mkdir -p "${dest%/*}" "${link%/*}"
    tmp=$(mktemp -d "${dest%/*}/.orca-install.XXXXXX")
    pending="${link%/*}/.orca-link-${tmp##*.}"
    trap 'rm -rf -- "$tmp"; rm -f -- "$pending"' EXIT
    if [[ ! -e $dest ]]; then
        gh release download "$tag" -R stablyai/orca -p "$archive" -p orca-server-sha256sums.txt -D "$tmp"
        (cd "$tmp"; awk -v name="$archive" '$2 == name || $2 == "*" name' orca-server-sha256sums.txt | sha256sum -c -)
        mkdir "$tmp/payload"
        tar -xzf "$tmp/$archive" -C "$tmp/payload" --strip-components=1
        [[ $("$tmp/payload/bin/orca-ide" --version) == "${tag#v}" ]]
        mv -T -- "$tmp/payload" "$dest"
    fi
    [[ $("$dest/bin/orca-ide" --version) == "${tag#v}" ]]
    if [[ -e $link || -L $link ]]; then
        [[ -L $link && $(readlink "$link") == "$HOME"/.local/opt/orca-server-*/bin/orca-ide ]]
    fi
    ln -s "$dest/bin/orca-ide" "$pending"
    mv -Tf -- "$pending" "$link"
    success "Orca $tag ready at $link; running servers are not restarted"
)

# ── dispatch ─────────────────────────────────────────────────────────────────
case "${1:-}" in
    check) check ;;
    install)
        case "${2:-}" in
            pnpm)    install_pnpm ;;
            harness) install_harness ;;
            gog)     install_gog ;;
            orca)    install_orca ;;
            uv)      install_uv ;;
            all)     install_pnpm; install_harness; install_gog; install_uv
                     echo ""; success "전체 설치/업그레이드 완료" ;;
            *) error "사용법: external-packages.sh install <pnpm|harness|gog|uv|orca|all>"; exit 1 ;;
        esac
        ;;
    *)
        error "사용법: external-packages.sh <check|install <target>>"
        exit 1
        ;;
esac
