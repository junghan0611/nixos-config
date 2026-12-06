---
name: nixpkgs-audit
description: "nixpkgs 채널/lock rev 수동 감사 — 리포별 flake.lock 선언, follows, 활성 흔적, 별도 핀 소비자, 고정 rev 간 버전 비교, 시스템과 devShell closure 중복을 읽기 전용으로 측정한다. 트리거: nixpkgs audit, 핀 감사, 채널 이관 전 조사, closure 중복, unstable 예외 회수."
user_invocable: true
disable-model-invocation: true
---

# nixpkgs-audit — 이관 전 읽기 전용 감사

수동 호출 전용. 산출물은 **조사 보고**이지 이관이 아니다.

## 경계

- 금지: build, switch, `flake update`/lock 갱신, `nix develop`, direnv reload, 코드 수정, GC·삭제, 커밋·푸시.
- `report`는 로컬 자료만 읽는다. 버전 비교는 공개 nixpkgs 메타데이터·소스 조회를 허용한다. 업무 자료나 로컬 리포 경로를 외부로 보내지 않는다.
- 보고서와 JSON은 로컬 전용이다. 리포 이름·업무 자료·비밀·내부 URL을 이 스킬이나 fixture, 공개 이슈에 넣지 않는다. 저장이 필요하면 gitignore된 위치를 쓴다.

## 한 번 호출하면

`/nixpkgs-audit` 요청에는 아래 수집기를 한 번 실행하고, 아래 보고 형식에 따라 **한 판**으로 답한다. 범위를 지정하지 않으면 `~/repos/gh`와 `~/repos/work`를 대상으로 삼고, 기기에 없는 디렉터리는 제외했다고 명시한다. 관심 리포의 고정 이유와 소비자는 파일에서 확인하며, 목표 rev가 지정되지 않으면 버전 비교는 미측정으로 둔다.

```bash
python3 -B .claude/skills/nixpkgs-audit/scripts/audit.py report \
  --repo "$PWD" "$HOME/repos/gh" "$HOME/repos/work"
```

`--repo`는 이 호스트의 시스템 flake 디렉터리다. 작업 디렉터리가 다르면 절대 경로를 쓴다. JSON 원본은 필요할 때만 로컬에 보관하고, 대화에는 우선순위·예외·미측정을 요약한다.

## 순서

`A=.claude/skills/nixpkgs-audit/scripts/audit.py`, `<root>`는 감사할 리포 묶음 디렉터리. 모든 출력은 정렬된 JSON이다.

1. **위치:** 기기, KST 시각, `nixos-version --json`. 측정은 이 기기에만 해당한다.
2. **선언/lock:** `python3 $A locks <root>... --host-lock <host-flake>/flake.lock`
   - `host_relation`: `same-rev` / `same-channel-other-rev` / `other-channel` / `rev-pin-or-unnamed` / `no-host`.
   - 간접 input의 nixpkgs와 `follows`도 포함한다. `unmeasured:*`는 그대로 보고한다.
   - `path:`·tarball 등 식별하지 못한 input은 빠질 수 있다. 의심되면 lock을 직접 읽는다.
   - `flake.nix`를 읽어 용도(devShell / package / NixOS / HM)와 고정 사유 주석을 적는다. 주석의 "같은 rev" 주장은 JSON과 대조한다.
3. **활성 흔적:** `python3 $A evidence <root>...`
   - direnv profile, 산출물 mtime, `run.sh`/Makefile/CI의 nix 명령 위치. 판정은 하지 않는다.
   - 보강(직접 확인): `/nix/var/nix/gcroots/auto`의 링크 대상, 리포를 cwd로 둔 프로세스, 문서, CI가 실제로 nix를 쓰는지.
   - 최근 커밋, 열린 셸, mtime 하나만으로 실사용을 확정하지 않는다. `nix develop` 일회 실행은 흔적이 없을 수 있으므로 흔적 없음 ≠ 미사용.
   - 우선순위: P0 = 실행 중이거나 최근 realise/산출 증거, P1 = 빌드 경로는 있으나 증거가 약함, P2/미확인 = 문서·선언뿐. 각 행에 근거를 단다.
4. **소비자:** `python3 $A consumers <host-flake>`
   - 텍스트 단서일 뿐이다. 오버레이의 `inherit`, `with ...; [ ]`, 호스트 조건문을 파일에서 직접 따라가 `input → 패키지 → 적용 호스트 → 고정 사유 → 회수 조건` 표를 만든다.
   - 주석이 말하는 적용 범위와 코드 조건이 다르면 코드를 기준으로 하고 차이를 보고한다.
5. **버전 비교(선택):** `python3 $A versions --rev <40hex> --rev <40hex> [--system aarch64-linux] go nodejs ...`
   - 이동하는 ref는 거부한다. 현재 rev는 lock에서 읽고, 목표 채널은 공개 `git ls-remote` 조회 결과의 전체 SHA로 고정해 보고한다.
   - 공개 NixOS/nixpkgs 소스가 store·캐시에 남을 수 있다. 평가는 IFD와 lock 쓰기를 막는다. 조회나 평가를 끝내지 못하면 `unmeasured`로 남긴다.
   - overlay 없는 순정 nixpkgs 평가다. 호스트 override, cache 적중, 동작 호환성은 미측정이다.
   - `eval-fail`의 사유(broken/insecure/platform)는 확인 전까지 미확인.
6. **closure 중복:** `python3 $A closure <repo>/.direnv/flake-profile-<hash> ...` (기본 `--system /run/current-system`, 필요 시 `/run/booted-system` 별도 실행)
   - 이미 realise된 것만 `nix path-info --offline`으로 읽는다. profile이 없으면 `미측정`; 채우려고 build/develop하지 않는다.
   - `same_path`만 실제 공유. `same_version_other_path`는 버전이 같아도 다른 산출물. 이름 분해는 휴리스틱이므로 원인은 `nix why-depends`로 확인한다.
   - path 수는 용량이 아니고, NAR 크기도 회수 가능량이 아니다.

## 보고 형식

1. 결론: 목표 채널 상태, 호스트 rev, 주의할 메이저 변화.
2. 선언/lock 표: 리포 | 선언 → lock rev | follows | 용도 | 호스트 대비.
3. 활성 우선순위와 근거. 수집기의 `nix_command_refs`는 문자열 단서일 뿐이며, 실사용은 위 수동 단계로 확인한다. flake 수를 리포 수로 읽지 않는다(중첩·산출 사본 가능).
4. 별도 핀/unstable 소비자 표.
5. 주요 후보 버전: 현재 → 목표.
6. 분류: **공통 핀 후보 / 유지할 예외 / 미사용·미확인**. 후보는 검증 전 제안이다.
7. 미측정: 비교한 프로필 수와 조사한 flake 수, 제외 root, 다른 기기·arch, lock 없는 flake, flake 없는 리포, cache, 런타임. 시스템 다중 버전은 출력 경로 이름 기반 후보이며 독립 패키지 수 또는 회수량이 아니다.

같은 채널 ≠ 같은 rev. 같은 버전 ≠ 같은 store path. 측정 / 파일에서 읽음 / 승계 주장을 구분해 적는다.

## 검증

```bash
python3 -B .claude/skills/nixpkgs-audit/tests/test_audit.py
```

fixture는 합성 데이터다. `locks`·`closure`·`evidence` 분류와 eval 가드를 확인하며, 실제 nix 평가는 포함하지 않는다.
