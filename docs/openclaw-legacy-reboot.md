# 기존 Docker 재부팅 게이트 — 회귀 검증용

> 이 파일은 퇴역한 Docker 경로의 예제와 합성 회귀 테스트를 함께 보존한다. **현재 네이티브 Gateway나 일반 Oracle 재부팅에 실행하지 않는다.** 현재 절차는 [oracle-reboot](../.claude/skills/oracle-reboot/SKILL.md), 전체 맥락은 [전환 기준 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/.claude/skills/oracle-reboot/SKILL.md#4-최종-유휴-게이트와-재부팅--끊지-않고-같은-셸에서)이다. 예제 안의 § 참조는 그 원문 기준이다.

## 4. 최종 유휴 게이트와 재부팅 — 끊지 않고 같은 셸에서

**“봇이 방금 턴을 끝냈다”는 타이밍 정보이지 실제 유휴 게이트의 대체가 아니다.** 아래 예는 이전 Docker 런타임에서만 썼다.

- `gateway.suspend.prepare` 응답을 처음부터600 파일로 저장한다. requestId·suspensionId·expiresAtMs를 버리지 않는다.
- 다음 모두를 확인해야 한다: `status=ready`, 정수 `activeCount=0`, `blockers=[]`, 비어 있지 않은 suspensionId, **현재 시각보다 충분히 남은 만료 시각**.
- **TTL을 고정값으로 외우지 않는다.** 실제 응답의 expiresAtMs에서 현재 시각을 뺀 **남은 시간이 셧다운 예산 이상**이어야 한다. 예제 최소 예산은60초이며, 측정한 정지 지연/서비스 timeout이 더 길면 먼저 예산을 늘린다. TTL이 그 예산을 충족하지 못하면 멈추고 별도로 판단한다. 준비/설명/도구 왕복 뒤 오래된 ready를 재사용하지 않는다. 검증→재부팅 요청을 같은 셸에서 바로 수행한다.
- busy/unknown/파싱 실패/짧은 만료면 **재부팅하지 않는다.** 응답을 확인하고 취득한 suspensionId로 `openclaw gateway resume <suspensionId>`하여 풀거나 상태를 판독한다. 강제 턴 중단·맹목 재prepare/reboot 루프는 없다.

아래는 **이미 승인·권한·접속·복구/NEXT 준비가 끝난 때만** 쓰는 마지막 동작 예다. `$R`은 이번700 영수증 디렉터리의 절대경로다. 그 전에 boot ID와 승인 범위를 기록해 둔다. 인증이 필요한 규칙이면 prepare 전에 같은 TTY에서 `sudo -v`로 갱신하고, NOPASSWD인 규칙에는 일반 `sudo -v`를 불필요하게 요구하지 않는다. 권한 목록 조회와 실제 인증 가능성은 다르다. 예제는 서브셸로 격리되어 셸 옵션/umask가 SSH 로그인 셸에 남지 않는다.

```bash
(
set -euo pipefail
set -C  # 요청 ID/응답/실행 결과를 덮어쓰지 않는다.
trap 'printf "STOP at line %s; no automatic retry. Inspect receipt and own hold.\n" "$LINENO" >&2' ERR
umask 077
: "${R:?이번 영수증 절대경로를 먼저 지정}"
[[ "$R" == /* && -d "$R" ]]
[[ "$(</proc/sys/kernel/random/boot_id)" == "$(<"$R/boot-id.before")" ]]
[[ ! -e "$R/reboot-attempt.flag" && ! -e "$R/reboot-requested.flag" ]]
[[ ! -e "$R/suspend-prepare.final.json" ]]
[[ ! -e "$R/sudo-check.final.txt" && ! -e "$R/suspend-request-id.final" ]]
# §3에서 실제 규칙/인증을 끝낸 상태. prepare 전에 권한 목록도 다시 기록한다.
sudo -n -l /run/current-system/sw/bin/systemctl reboot > "$R/sudo-check.final.txt"
shutdown_budget_ms=60000  # 최소 예산; 더 긴 정지 지연은 이 값을 늘려 사전 판단한다.
show_resume() {
    python3 -I - "$R/suspend-prepare.final.json" <<'PY_RESUME'
import json, shlex, sys
try:
    x = json.load(open(sys.argv[1]))
except (OSError, ValueError):
    raise SystemExit('No readable suspensionId: inspect live state; do not guess/retry.')
sid = x.get('suspensionId') if isinstance(x, dict) else None
if not isinstance(sid, str) or not sid:
    raise SystemExit('No suspensionId: inspect live state; do not guess/retry.')
print('If reboot was NOT initiated, release this own hold after checking state:')
print(shlex.join(['docker', 'exec', 'openclaw-gateway', 'openclaw', 'gateway', 'resume', sid]))
PY_RESUME
}
request="oracle-reboot-$(date +%s)"
printf '%s\n' "$request" > "$R/suspend-request-id.final"
if docker exec openclaw-gateway openclaw gateway call gateway.suspend.prepare --json \
  --params "{\"requestId\":\"$request\",\"terminalPolicy\":\"preserve\"}" > "$R/suspend-prepare.final.json"; then
    :
else
    rc=$?
    show_resume || true  # CLI 실패여도 서버가 hold를 취득했을 수 있다.
    exit "$rc"
fi
if python3 -I - "$R/suspend-prepare.final.json" "$shutdown_budget_ms" <<'PY_GATE'
import json, sys, time
x = json.load(open(sys.argv[1]))
budget = int(sys.argv[2])
if not (budget >= 60000 and isinstance(x, dict) and x.get('status') == 'ready'
        and type(x.get('activeCount')) is int and x['activeCount'] == 0
        and x.get('blockers') == []
        and isinstance(x.get('suspensionId'), str) and bool(x['suspensionId'])
        and type(x.get('expiresAtMs')) is int
        and x['expiresAtMs'] > time.time() * 1000 + budget):
    raise SystemExit('STOP: gate not ready/valid or below shutdown budget. No reboot.')
PY_GATE
then
    :
else
    rc=$?
    show_resume || true
    exit "$rc"
fi
# 검증 뒤 다른 모델 턴/긴 작업을 끼우지 않는다. attempt는 요청/수락 증거가 아니다.
TZ=Asia/Seoul date --iso-8601=seconds > "$R/reboot-attempt.flag"
if sudo -n /run/current-system/sw/bin/systemctl reboot; then rc=0; else rc=$?; fi
printf '%s\n' "$rc" > "$R/reboot-command.exit"
if [[ "$rc" -ne 0 ]]; then show_resume || true; fi
exit "$rc"
)
```

이 예가 중간에 멈췄으면 저장한 응답/실행 결과를 판독하고 **resume 필요 여부부터** 처리한다. 출력된 resume은 자동 실행이 아니다. `reboot-attempt.flag`는 시도 전, `reboot-command.exit`는 반환 후 기록이며, 후자가 없으면 성공/실패를 추정하지 않는다. 명령 exit0도 요청 수락일 뿐 실제 재부팅 증거가 아니다. transport 단절·결과 불명에서는 부팅/서비스 상태부터 확인하며 자동 재시도하지 않는다. STOP 뒤에는 이전 hold를 판독/해제하고, 재시도가 승인된 경우에만 **새 `$R` + 새 boot-id.before**로 시작한다. 기존 영수증/flag를 지워 강제로 재실행하지 않는다.
