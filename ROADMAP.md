# ROADMAP — nixos-config / OpenClaw 운영 이력

> 이 파일은 **버전·업그레이드·운영 결정 이력의 SSOT**. 지나간 사건 기록은 AGENTS.md에 흩지 않고 여기에 모은다.
> AGENTS.md는 *현재 운영 상태*만, NEXT.md는 *다음 할 일*만, 이 파일은 *어떻게 여기까지 왔는가*를 답한다.
>
> 관련:
> - [AGENTS.md](AGENTS.md) — 현재 운영 상태 / 정체성 / 책임 경계
> - [NEXT.md](NEXT.md) — 다음 손에 잡힌 단계 (휘발성 후속)
> - [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md) — 함정 카탈로그 (활성/비활성/역사)

---

## 2026-12-30 — Cyborg 카카오톡 로컬 검수 완료

- NixOS 26.11의 Wine WoW64 11.0과 서명·해시를 검증한 카카오톡 Windows 설치본으로 구성했다. [Cyborg 스크립트](scripts/cyborg-kakaotalk.sh)에 전용 Wine prefix, 앱 메뉴 항목, Pretendard 저장창 글꼴 설정을 묶었다. 초기 Wine과 prefix 점유량은 합계 약 1.71 GiB였다.
- GLG가 직접 기기를 인증하고, 채팅 갈무리, 카카오톡 입력창의 한글 입력, Wine 저장창의 한글 파일명 표시, `K:`로 받은 첨부 열기를 확인했다. `K:`는 `~/.local/share/kakaotalk/received`에 연결된다.

## 2026-11-25 — OpenClaw 기억 색인 BGE-M3 전환 (Qwen 부채 정리)

- GLG 직접 승인("응응 내가 승인했어", "잠시 백업이고 끝나면 바로 지워")으로 실무 코디 `20261123T183855-3783fb`가 단독 writer로 진행했다. 운영 코디 `20261008T152203-145c2f`가 범위를 정했고, Terra `20261125T213209-b1f85c`가 읽기 전용으로 교차 확인했다. 6봇 memory search를 `qwen/qwen3-embedding-8b` 4096d에서 `baai/bge-m3` 1024d로 바꿨다. 영수증은 비공개 `~/openclaw/backups/embed-bge-m3-20261125/`.
- GLG의 원칙은 "정본은 세션과 memory 문서, sqlite 색인은 날려도 된다"였다. 실측해 보니 11.10에서는 세션 원본이 같은 봇 DB 안에 있었다(bbot `transcript_events` 5,000행·441세션, 디스크 일반 `.jsonl` 0). 그래서 파일 삭제 대신 공식 `memory reset`으로 파생 색인과 캐시만 비웠다.
- 21:38:48 정지 → 오프라인 백업 1.4GB → one-off CLI로 `config set`·봇별 `reset`·`index`(canary gemini) → 22:04:26 start → 22:06:42 RPC ok(+136s) → 22:08:32 healthy, RestartCount 0. 6봇 모두 meta `baai/bge-m3`·1024d이고 합계 10,619 chunks다. 세션 원본은 봇마다 백업과 해시로 대조해 보존을 확인했고, 백업은 GLG 지시대로 22:08에 지웠다. 비용은 $0.05 미만으로 추정했다($0.01/M).
- 덤으로 6봇 DB가 1.48GB에서 0.63GB가 됐다(NEXT §기억축의 cache orphan 부채). 재색인이 cold 세션을 hot으로 되살리는 부수 효과가 있었다(내용 동일). 함정은 [gotchas](docs/openclaw-gotchas.md) 「11.10 기억 색인 BGE-M3 전환」에 있다. Andenken 수확·재색인은 cyborg에서 따로 진행 중이다.

## 2026-11-25 — Cyborg 메인 작업 환경 이관

- Cyborg를 설치하고 SSD 부팅을 확인한 뒤, 기존 노트북에서 데이터와 작업 환경을 이관했다. USB 복원 중 연결 끊김과 I/O 오류가 발생한 아카이브는 LAN으로 다시 보내 체크섬을 대조했다.
- 사용자 TTF 16개를 옮겨 `fc-match`로 확인했다. GPG 비밀 키는 표준 입력 파이프 대신 새 기기의 대화형 터미널에서 가져와 `pass` 복호화를 확인했다. 세션 전송 검증과 기존 매니페스트의 누락 포인터는 별개로 남겼다.
- 이번 사례를 바탕으로 [새 PC 이관 가이드](docs/new-pc-migration.md)를 만들었다. 다음 기기에서는 그때의 장치와 도구를 다시 확인하고, 바뀐 절차는 가이드에 반영하되 이번 기록은 이력으로 남긴다.

## 2026-11-14 — claude-cli 봇 모델 정리(Sonnet 5 → 5.5)와 현재값 SSOT 단일화

- 컷오버 이튿날 검수를 하다가 glg와 mini가 `claude-sonnet-5`, 즉 Sonnet 5로 서빙되고 있다는 것을 확인했다(jsonl `message.model`, 11.3 alias 표). GLG가 claude-cli 유효본을 sonnet 5.5, opus 5.5, fable 5.2로 한정하는 정책을 정했고, W3가 `config patch` 1회(24경로)와 hot reload 1회로 정리했다. pre-models 사본은 비공개 `~/openclaw/backups/models-cleanup-20261114/`에 있다. 격리 probe 3회(glg와 mini는 sonnet-5-5, main은 opus-5-5) 모두 claude-cli였고 모델이 일치했으며 fallbackUsed=false였다. #195265 증상은 나타나지 않았다.
- 노트북에서 "오라클 OpenClaw 9.x"라는 정보가 보인 원인을 추적했다. 현재 버전을 단정하는 문장이 여러 문서에 흩어져 있었다(W1 인벤토리: 틀린 CURRENT 3곳, 시점 불명 다수). 그래서 **현재 운영 버전은 ORACLE.md `LIVE` 줄 하나, 봇과 모델의 현재값은 ORACLE 봇 표 하나**로 정했다. 다른 문서에는 시점을 표기하고 SSOT를 링크하게 했다. openclaw와 openclaw-update 스킬에 SSOT 지도와 "바꾸면 같은 세션에서 갱신한다" 규칙을 넣었다.
- 기억축을 읽기 전용으로 검수했다. 6봇 인덱스가 chunking 5에서 동결돼 있었다. 신규 행 0, 임베딩 비용 0이고, Andenken export 스키마는 호환된다.
- 뒷정리(GLG 승인): cold A, 1918f03e, 10.x 이미지 5개, cold24, Doctor bak 8개를 삭제했다. 결과는 `/` +2.5GB, `/home` +2.8GB다. 이 정리 직후에는 `b3bbcd9c` + cold B만 복귀 짝으로 남았다.
- 후속 퇴역(GLG 승인): 10.9-cc322 이미지에 이어 마지막 cold B 아카이브(1,380,924,853B)도 삭제했다. cold B 삭제의 실측 회수량은 `/` 1,381,007,360B이고 `/home` 회수는 없다. 운영 11.3 데이터·컨테이너와 컷오버 영수증·메타데이터는 그대로다. 이 컷오버의 10.9 전체 데이터 복귀점은 더 이상 없으며, 코드나 이미지를 다시 빌드하는 것으로 해당 데이터를 복원할 수 없다.

## 2026-11-13 — OpenClaw 10.9→11.3 메이저 컷오버 (비선형, 다운타임 2회)

- GLG가 11.3 이전을 지시했다. 운영 코디는 pi-durable `20261008T152203-145c2f`, 실무 코디는 pi entwurf Opus `20261113T210713-a2ea0f`가 맡았다. 실행 워커는 전부 entwurf ACP Claude 형제였다: 소스 판독 Sonnet W1 `…7b4bc5`·W2 `…9e4ee2`, 유일 Docker writer Opus W3 `…2983f6`, 교차 리뷰 Opus W4 `…127407`. entwurf 0.53.0 ACP 실전 검증을 겸했다.
- 대상: 정식 stable `v2026.11.3` = `847611dc`, arm64 base `adc5f5e9…`. 11.3은 11.2에 hotfix 96건을 얹은 패치판이고, 11/09 보류 사유 경로의 blob 12개는 11.2와 같았다. 따라서 메이저 절차를 따랐다: state v20→v22, agent v25→v27, memory chunking 5→6. preflight는 diverged FAIL이었다.
- GATE-1: base pull → 11.3 Docker dist에서 hotfix 재판정(RED 존속) → **v5 3사본 이식**. `collectCronGeneratedSessionKeys`가 main chunk, 53MB sqlite-store worker 번들, worker chunk에 각각 있었다. W4 교차리뷰에서 Blocker 0, Defect 2를 실측으로 닫았다. 스코프 단언을 강화한 rev3로 candidate `85a21cf5…`를 만들었다. validate valid였지만 모델 존재는 검사하지 않는다.
- 격리 리허설은 GLG가 용량 때문에 취소했다. 그러나 ACP steer가 실행 중 turn에 닿지 않아(아래) W3가 옛 지시대로 cold A와 리허설 일부를 실행했다. 사본 Doctor는 exit 0에 682초, bak 1.61GB(bind 안), `.update-captures` 1.6GB(컨테이너 쓰기층)였다. 공간선 5GiB에서 코디가 lab 컨테이너만 정지했다.
- 컷오버: 22:26 memento 실제 완료 → idle gate → stop 22:42:37 → **cold B** sealed(1,380,924,853B, sha `1b3bac0b…`, manifest 54,753) → `restart: "no"` override로 recreate → Doctor 498초 → RPC ok, 다운타임 645.8초. 기동 때 claude·glg가 동시에 startup inspection에 들어가 **glg가 upstream #195208로 degraded**됐다(수정 #195216은 main에만 있음).
- 복구: 같은 컨테이너를 idle gate 뒤 `docker restart` 1회 → **tini ELOOP**로 exit 1. restart:no였으므로 재시도 없이 정지했다(23:49:12). GLG 추가 승인으로 수동 `docker start` 1회를 해서 tini를 통과했고, claude만 inspection을 거쳐 recovered됐다. glg 오류 0, RPC ok 23:59:5x로 두 번째 다운타임은 약 10.7분이었다. 안정 관측 뒤 `docker update --restart unless-stopped`(recreate 없음).
- 이튿날 검수: memento 01:29·04:28·07:28·10:32 모두 ok/delivered, 11.3에서 claude-cli `claude-fable-5-2` 실서빙 확인. verify(v5 대응)는 PASS 43 / FAIL 1(기존 큐 행) / UNKNOWN 0. memory 인덱스 6봇 전부 chunking 5로 동결됐고 신규 행 0, 임베딩 비용 0이었다. memory_search deny 때문에 repair가 발화하지 않는다(가설).
- 사건 2건(영향과 복구): (1) live 조기 정지 238초. 지시보다 이른 창에 cold A를 만들었고 같은 컨테이너로 복구했다. (2) 취소된 lab 리허설이 진행됐다. live 영향은 없었다. 원인은 steer/follow_up이 busy ACP Claude 형제의 turn을 끊지 못한 것이다(7–28분 지연). entwurf #162(실행 중 진행 비가시)·#163(busy 형제 중단 수단 부재)으로 접수했다. 이후 실행 GO는 GLG 승인과 수신 확인 뒤 한 통만 보냈다.
- 미수정 원인 3축: ACP 취소 지연, upstream #195208, tini ELOOP. 복귀 짝은 이미지 `b3bbcd9c…`와 cold B다. 영수증: 비공개 `.agent-reports/openclaw-v2026.11.3-review/`, `~/openclaw/backups/{candidate,cold-a,rehearsal,cutover}-11.3-20261113/`.

## 2026-11-13 — Claude Code 2.1.288→2.1.322, bbot·메멘토 Fable 5.2

- GLG가 bbot과 메멘토를 Fable 5.2로 옮기라고 요청했다. 실행은 Opus(Claude Code), 범위와 게이트는 pi-durable 코디가 정했다. OpenClaw는 10.9에 그대로 두었다. 10.10/11.x는 스키마 v22/v27로 가는 비선형 메이저이므로 별도 판단이다(비공개 `.agent-reports/openclaw-v2026.11.2-review/`).
- 원인: 컨테이너의 Claude Code 2.1.288은 `claude-fable-5-2`를 몰랐다. 10.9 anthropic 정적 카탈로그에도 이 모델이 없다. claude-cli backend는 alias에 없는 모델 id를 그대로 `--model`로 넘긴다.
- 이미지: Dockerfile에서 claude-code 핀 한 줄만 바꿨다. 2.1.322는 npm integrity `sha512-oP7oW4vM…`로 확인했다. base digest는 `bfa6ab15…`로 그대로이고 pull은 없었다. 기억 패치 v4 applied/verified, behavior assertions 12개를 통과했다. 새 candidate는 `b3bbcd9c…`다.
- 교체: 유휴 게이트(ready, activeCount 0, blockers [], TTL 119초)를 통과한 뒤 retag하고 recreate를 1회 했다. RPC ok까지 337초가 걸렸다. tini ELOOP가 3회 나왔고, 새 컨테이너 RestartCount 3에서 멈췄다. verify 결과는 PASS 38 / FAIL 1 / UNKNOWN 0이다. FAIL은 10-27 이후 계속 남아 있는 session 실패행(count 1, oldestFailedAt 동일)이다. 기준값을 넓히거나 행을 지우지 않았다. 교체 뒤 자기 suspensionId의 status는 `running`이었다.
- 설정: hot reload로 bbot `model.primary`와 `models["anthropic/claude-fable-5-2"].agentRuntime.id=claude-cli`를 바꿨다. CLI가 `meta.lastTouchedVersion`도 함께 갱신했다. 메멘토 cron은 model override를 5-2로 바꾼 뒤 enable했다. 다음 실행은 07:26:52 KST이고, 켠 직후 바로 실행되지는 않았다.
- 검증: GLG가 승인한 bbot 격리 1턴(배달 없음)이 `runner=cli`, `winnerProvider=claude-cli`, `winnerModel=claude-fable-5-2`, `fallbackUsed=false`, `stopReason=completed`로 끝났다. 소요 3.5초. 다른 claude-cli 봇이 2.1.322와 맞는지는 자연 턴으로 본다.
- 롤백 짝: `openclaw-custom:10.9-candidate-20261030`(`709acab4…`), 비공개 `~/openclaw/backups/swap-10.9-cc322-20261113/`의 config pre-swap과 cron 메타다. 메멘토를 되돌리려면 `cron edit --model anthropic/claude-fable-5-1`와 `disable`을 쓴다.

## 2026-10-30 — OpenClaw 10.8→10.9 마이너 교체, 깨움 설계는 별도 판단

- 운영자가 Opus 교차검토와10.9 업그레이드를 승인했다. Opus는 릴리스 독립 검토·candidate 준비, pi-durable 코디는 사전 상태·실제 교체·최종 검수·문서를 맡았다. 깨우기/퇴근/기억/검증 설계는10.9 기준 [#13](https://github.com/junghan0611/nixos-config/issues/13)으로 분리했다. 역할·주기·기억/보존 정책은 변경하지 않았다. 업데이트 본체에는 모델 smoke·수동 cron·강제 색인·로그인·삭제·commit/push를 섞지 않았다. 이후 임시 정리와 공개 릴리스는 별도 승인받아 마감했다.
- preflight exit0: state20/agent25 선언 동일, ahead43/behind0, ARM64 `bfa6ab15…` label revision=tag `8b18b557…`. 실제 candidate `709acab4…`, Node24.22.1/SQLite3.53.4는 이전 실행 환경과 같다. 격리 config는 양쪽 valid·경고 동일, config schema는2548012B 바이트 동일이다. 원전은 비공개 `.agent-reports/openclaw-upgrade-20261030/`, candidate 검증은 `~/openclaw/backups/candidate-10.9-20261030/`.
- 기억 패치: source blob `5cbb0ea1`은 여전히 미수정이다. 새 Docker dist의 corpus `CP0kHK5p` 원본 `e53053ae…`·결과 `839ae12e…`, helper `984caee8…` 동일. 상수/마커만 이식했다. 미패치 baseline GREEN12→기본 RED→구버전 가드 거부→이식 GREEN12/멱등을 확인했고 코디도 실제 candidate에서 별도 default exit0/negative baseline exit1을 재현했다. 파서·runner·Utility·Corepack10.33.0은 그대로다.
- 교차검토 발견: main PR176234만 읽으면 FTS 복구를 offline Doctor 전용으로 오해할 수 있다. 실제10.9 backport에는 #176833의 제한된 기동 복구도 포함된다. 정확 태그의 canonical FTS-only 판별·배타 lease·백업·원본 table row 미삭제 조건을 양쪽이 읽었다. schema 동일이 모든 기동 DB 쓰기0을 뜻하지 않는다. 현재 수집한 기동 로그에는 FTS-rebuild/quarantine 문구0이며 강제 index/Doctor를 실행한 것은 아니다.
- 교체12:38:15KST: 새 native ready/activeCount0/blockers[]·TTL82485ms, config/기존이미지/candidate 재대조 뒤 retag/recreate1회. RPC첫ok12:42:49로 약274초다. 초기 tini ELOOP2회 뒤 RestartCount2, MaxListeners(exit listeners11)1회가 관측됐으며 원인 해소 증명은 아니다.
- 사전·사후·첫 자연 실행 뒤 verify 모두 **39PASS/1FAIL/0UNKNOWN**. 이번에는 교체 전 native health 원본을 남겼다. 기존 outbound/session 실패의 count·oldestFailedAt 요약이 교체 전후 같아 관측한 증분0이다. 원인·귀속은 미확정이고 행 삭제·reset·기준 확장 없이 FAIL로 남겼다. live config 바이트 동일, 활성5채널·provider 중지 정책·공개면 검수 통과. glg/mini/bbot dirty는 별도 미해결이다.
- 첫 자연 B 실행은13:26:53→13:45:35KST,1122477ms(18분42초)로 ok/succeeded/delivered다. 실제 로그의 Claude CLI/Fable5.1·useResume=false와 Telegram send 성공을 대조했다.54관측샘플 모두RestartCount2, 읽기오류0. 기동부터 해당 실행까지 MaxListeners1회·tini2회 유지, FTS-rebuild/quarantine 문구0. 실행 구간에는 auth-unknown·slow SQLite reclamation·slow session lifecycle 경고가 각각1회 남았다. 직전10.8 실행889138ms보다 길지만 단일 표본으로 속도/품질/경고 개선 여부를 판정하지 않는다. 추가 모델 smoke·수동 cron 없이 자연 실행만 봤다.
- 정확 집합 승인을 받은 뒤 재생성 가능한 임시2폴더와 끝난 helper7세션을 정리했다. UID/파일 집합/해시/PID/자식/cwd/FD를 직전 재확인하고 helper부터 종료했다. 원전 목록과 릴리스 본문은 작은600 영수증으로 먼저 보존했다. 대상 allocated·root 가용량 증가 실측은 모두5,275,648B, home은 영수증 기록 구간에8KiB 감소했다. 직전10.8 `3623dcc2…`·더 이전10.7 `e122cbd2…`와 DB24 cold24+7e39 복귀 짝, candidate/pre-port/실패 영수증·Opus 시민은 보존했다. prune/GC·다른 리포 자산 정리는 하지 않았다.

## 2026-10-27 — OpenClaw 10.7→10.8 마이너 교체, 기억 패치 v4 재이식

- GLG가 취침 전 10.7→10.8 업그레이드를 승인했다. 실행은 Opus(Claude Code), 코디·교차검수·DM은 pi-durable 코디가 맡았다. 승인 범위에 모델 smoke, 수동 cron, 재색인, 로그인/권한 변경, 삭제/prune, push는 포함되지 않는다. 비공개 영수증은 `.agent-reports/openclaw-upgrade-20261027/`.
- 판정: preflight exit 0. `schemaVersions`가 10.7·10.8 모두 `{state:20, agent:25}`. compare ahead 188 / behind 0, ARM64 digest `b1b6f18b…`, label revision = tag commit `dc2523e5`. pull한 이미지의 package schema와 node v24.22.1, pnpm 12.15.0도 확인했다.
- 계약 검토:
  - #178742(sandbox로 분류된 위임 child의 host CLI backend 거부): 6봇 모두 `sandbox explain` 결과 mode=off, sessionIsSandboxed=false, sandbox 컨테이너 0 → 현재 구성에서는 발동하지 않는다. 미래의 모든 child에 대한 보장은 아니다. hardening을 피하려고 설정을 바꾸지 않았다.
  - #183618: 명시 `accounts.default`가 있어 기존 동작이 유지된다.
  - #180075: CLI history owner 변경 시 fallback을 멈춘다. 우리 fallbacks는 `[]`.
  - #183765 `managedNativeTools`: 선택 항목이고 켜지 않았다.
  - config schema 전체 diff는 added 13(전부 anthropic `managedNativeTools`) / removed 0 / changed 0. CHANGELOG에 breaking/migration 선언은 0이다. compare 파일 목록은 300개에서 잘렸다. 관심 커밋은 태그 diff를 개별 조회했고, 격리 config validate(10.7·10.8 모두 valid, 경고는 같은 active-memory 1건)와 schema diff는 보조 근거다. 300개 밖의 runtime·auth·권한 변경 전체를 검토한 것을 대신하지 않는다.
- 기억 hotfix: 상류 소스 blob `5cbb0ea1`이 10.7과 같아 미수정이다. 10.8 Docker dist에서 corpus chunk는 `BQbjaNeO`(원본 `ad97f096…`)이고, helper `CDyBC9Gn`은 `984caee8…`로 바이트 동일하다. 10.7 패치본과의 차이는 의존 chunk import 이름과 패치 줄뿐이다. 상수만 이식했다(결과 `2d36b2c3…`, marker `(10.8)`). 오프라인 게이트: 미패치 baseline GREEN12 / 기본 RED / 구 10.7 스크립트 fail-closed / 이식본 GREEN12, 멱등. 빌드 안에서 applied/verified와 12 단언 통과. companion6 OK, selftest 100/100.
- 공개 미러의 `test-summarize-bot.py`는 10.7 때 '12 behavior' 갱신이 빠져 '10'을 기대하고 있었다. 이번에 12로 맞췄다(10.7 qualification 사본과 같은 1줄).
- 교체 23:08 KST: `gateway.suspend.prepare` ready / activeCount 0 / blockers [] (TTL 약 115초 남음) → `latest` 재태그 → recreate 1회. tini ELOOP 1회(재시작 1, 원인 미확인) 뒤 RPC health ok까지 272초. 기동 Doctor 경고는 10.7 native 영수증과 같은 대상·개수다(아카이브 누락 8, acpx, xai refresh, zai Unknown model 등). 새로 보인 것은 `MaxListenersExceededWarning`(exit listeners 11) 1회로, 관찰 대상이다.
- 검증(모델 호출 없음): verify PASS 39 / FAIL 1 / UNKNOWN 0. FAIL은 `deliveryQueues.failed`의 두 번째 `session` 실패행(completed_permanent, 페이로드 없음)이다. 기록된 enqueued/failed 시각은 10-27 16:07 KST로 교체보다 7시간 이르다. 그러나 교체 전 health 스냅샷이 없어 '교체 전부터 있었다·회귀가 아니다'는 확정할 수 없다. 새 버전의 정리가 이전 시각을 가진 행을 만들었을 가능성도 배제하지 못한다. 원인·귀속은 미확정이고, DB와 verify 기준값은 바꾸지 않았다. 메타는 상태 DB를 읽기 전용으로 1회 직접 조회해 얻었다(방법은 영수증 `db-read-method.md`). 이후 직접 조회는 멈췄다.
- 첫 자연 bbot memento(10-28 01:26:52 → ≈01:42:00 KST, 모델·수동 cron 호출 없이 watcher로만 관측): `cron runs` ok / succeeded / delivered, consecutiveErrors 0, claude-cli `claude-fable-5-1`, duration 908264ms(10.7 직전 595215ms보다 김, 1회 표본·원인 미조사). ok/delivered는 실행·배달 사실이지 memento 품질 판정이 아니다. 로그에 경고색 줄 3종(`history refused across auth boundary: reason=auth-unknown`, `slow SQLite reclamation`, `slow session lifecycle`)이 있으나 10.7 비교 영수증이 없어 신규 여부 미확정. 사후 verify-2 PASS 39 / FAIL 1(같은 failed 행, 증감 0), RestartCount 1·MaxListeners 1회 유지, mini·bbot memory dirty 유지.
- 롤백: 같은 스키마인 `openclaw-custom:10.7-candidate-20261025`(`e122cbd2…`) 재태그 + 같은 idle gate. DB24 복귀 짝(cold24 + 7e39)은 그대로 보호한다.

## 2026-10-25 — OpenClaw 10.4→10.7, 별도 승인된 비선형 메이저 전환

- GLG가 정확 commit `157d8c2bc3ea2fa183afdc11088e69690bf8e64e`의 비선형 전환과 state20/agent24→25, cold 복원·격리 검증을 함께 승인했다. 기본 선형 preflight와 원래 FAIL은 유지했다. 이 작업의 비공개 영수증은 `.agent-reports/openclaw-upgrade-20261025/`이며 값·개인 본문은 공개 기록에 옮기지 않는다.
- 정지 writer의8입력 범위를 cold `state-20-agent24.tar.zst`(1,174,483,759 bytes, SHA `b096f3ad…`)로 봉인했다. old7e39의 별도 restore24 config/native-owner admission과7DB 스키마24 metadata를 확인한 뒤, network-none 별도 clone을 candidatee122의 native Doctor로 이관했다. actual 쓰기 직전 원본/cold 재대조 exit0도 확인했다(`cold/sealed.json`, `restore24-reviewed-admission.json`, `actual-prewrite-cold-compare.json`).
- 실제 원본도 native Doctor만 이관했으며 사본을 덮어 승격하지 않았다. agent DB7개 모두25·각 owner 일치, state20 유지, 독립 config JSON validtrue와 native owner JSON oktrue/checksRun1/findings0이다. seventh claude DB도 native owner가 처리했으며 unused로 치워버리지 않았다(`actual-native-stage-complete.json`, `actual-reviewed-metadata.json`).
- Workshop은 propose→명시off, approvalPolicy 정식 제거다. maxPending은 원래 없었다. 이전 pending/quarantined4묶음을 agent별 비활성 archive로 내보냈고 draft/support5파일 바이트가 cold24와 같다. 옛 제안/수동승인 큐 기능이 유지되는 것은 아니다. config 이관 차이는 meta.lastTouchedVersion과 두 Workshop 경로만이며 primary/fallback/defaults·provider 중지 정책은 보존했다. mode unset→auto나 SIWC 전환·재로그인·index reset은 하지 않았다(`actual-config-diff-classification.json`).
- 기억 패치는10.7 한정 v4: 미패치 baseline GREEN/기본 RED를 확인한 뒤 import1줄+classifier1호출만 바꿨다. 상류 cycle 전파를 보존하여12개 behavior 단언을 통과했다. 최소 공개 context의4파일만 runtime/public mirror로 배포했다. node-user의 summarize guard/alias·extract-only·Corepack offline pin qualification과 offline verifier100fixtures도 통과했다. Andenken pin/deps/parser를 바꾸지 않았고 새 base의 pnpm default12.15.0도 유지했다(옛10.4의 default와 버전이 같다는 뜻은 아니다).
- 실제 image는 `e122cbd2…`, ARM64 base `3cf9182f…`다. latest를 한 번 재태그하고 Gateway 하나만 recreate했다. 초기 restart2 뒤 RPC 준비·66.7초 안정성을 관측했다. 원인 미확인 tini/ELOOP의 수정 판정은 아니다(`gateway-ready-stable.json`).
- **전체 verifier는 녹색이 아니다.** 원래24 비교는37PASS/2FAIL/1UNKNOWN(검토한 migration3paths), 별도 post-native/pre-gateway activation 비교는38PASS/2FAIL/0UNKNOWN이다. 추가 startup config drift0과 전체 업그레이드 변경0을 혼동하지 않는다. 두 cron 실패는 cold24/current25의 counter7/4·최종실행·duration·nextRun·status 및 비공개 오류 동등성이 같았다. Bbot만 rate-limit marker가 있고 family 원인은 미확정이다. reset·수동 재실행·FAIL→PASS 변경 없이 운영 예외로 남겼다(`cron-before-after-metadata.json`, `verification-manual-review.json`).
- 승인된 mini 실응답 검수도 성공으로 닫지 못했다. 첫 RPC는 backend 전용 옵션 때문에 runId 입장 전 거절됐고 공개 exact-image guard/우리 probe5종 count0으로 model0을 확인했다. 해당 옵션을 제거한 정상 operator 요청을 같은 idempotency/session key로1회 보냈으나 native Claude 사용한도 응답으로 종료됐다. deliverfalse/message tool disabled, 추가 추론·다른 모델·키 우회·embedded fallback0이다. 이 차단은 provider 후속으로 남긴다(`mini-preflight-no-admission-proof.json`, `mini-smoke-admitted.*`).
- 복귀 세트는 **검증된 cold24 + `openclaw-custom:10.4-corepack-20261019` (`7e39b0b2…`)**다. migrated25에 old 이미지 단독 start 금지. 호스트 CLI home·이후 토큰 회전/새 대화까지 복원한다는 보장은 아니며, 복귀 전 현재 실행의 idle gate와 새 데이터 보존을 다시 판단한다. 보호 cold/실원본/필수 실패·차단 증거와 현재·과거 정상 이미지는 정리 범위 밖이다. commit/push는 별도 승인 사항이다.

## 2026-10-16 — OpenClaw 10.3→10.4 마이너 교체 (GLG 방식), 기억 패치 v3 재이식

- 10.3과 같은 GLG 마이너 규칙(cold archive·리허설·복원 시험 없음)이다. 실행은 Opus, 코디·검수는 Sol(pi-durable)이 맡았다.
- 판정: preflight exit 0. `schemaVersions`가 10.3·10.4 모두 `{state:20, agent:24}`다.
  compare는 ahead 83 / behind 0, ARM64 digest `e79f0168…`, label revision `383c124`.
  compare API가 파일 300개에서 잘리므로 git/trees API로 다른 하위 트리만 내려가 431파일 전체를 얻었고, 런타임 경로는 blob diff로 직접 확인했다.
  - auth: Doctor의 OAuth sidecar 거부 조건이 "참조된 sidecar"로 좁아졌다(#165420). 쓰기 경로는 변화 없다.
  - Doctor tailscale 전제조건 note는 `mode=off`라 해당 없다.
  - standalone plugin onStartup은 `load.paths=[]`라 해당 없다.
  - claude-cli live session key에서 account·auth profile이 빠졌다(#167241). agentId별 분리는 유지된다.
  - 확인한 diff 범위에서 우리 config·auth·plugin·권한 설정을 바꿔야 할 요구는 없다고 판독했다. CLI 경로의 실대화 검증까지 끝났다는 뜻은 아니다.
- 기억 hotfix v3: 상류 소스 blob이 10.3과 같다. 미패치 10.4 dist에서 `--baseline` GREEN, 기본 모드 RED여서 회수하지 않고 이식했다
  (`CuTed983` 원본 `54d5a1f1…` → 결과 `6ac93a1e…`, helper `34c459c8…` 동일). 빌드 안에서 10/10.
- 디스크: 10.2 이미지 삭제(GLG 승인) 직후의 df 이득은 40KiB였다. 10.2 base의 distinct layer 36개를 build cache의 `from local` 레코드가
  0B 표기로 붙잡고 있었다(10.2 빌드 시점 레코드 44개가 단독 보유로 전환). 이후 GLG가 직접 공간을 정리했다.
  재개 시 root 여유는 16.7GiB였고, pull −3.65GB, build −1.10GB였다.
- 교체 17:13–17:19 KST: idle gate ready/active 0 → `latest` 재태그 → recreate.
  재시작 0(이번 관측에서 tini ELOOP 없음. 10.4가 원인을 고쳤다는 판정은 아니다) → startup Doctor → RPC health ok 371초.
  `openclaw.json` 경로 diff 0은 설정 내용 변경이 없다는 뜻일 뿐, 쓰기가 전혀 없었다는 증명은 아니다.
  Doctor는 delivery state 1 row를 정규화했다. 새 `.bak`은 0개다. Doctor 경고는 10.3과 같은 대상·개수다(canonical archive 누락 8파일 동일).
  `~/.openclaw.update-captures/` 1.2G는 컨테이너 층의 휘발성 사본이다. 지속 보존·복원 검증은 하지 않았다.
- 검증(모델 호출 없음): verify PASS 32 / FAIL 0 / UNKNOWN 0. Telegram 6/6, hotfix sha 일치, 8+3 URL·comments ping.
- 롤백면: 이미지 `openclaw-custom:10.3-candidate-20261014`(retag + recreate). 10.2 이미지는 삭제됐다.
- 교체 직후 미측정 후속은 실대화, 자연 cron, Control UI·Android였다. 교체 영수증만으로 이를 닫지는 않았다.
- 사후 접속 확인(코디가 읽은 Opus의 17:45·17:48 전달): GLG가 Android에서 갱신된 TLS 지문을 재신뢰한 뒤 연결 성공을 직접 확인했고, Control UI도 접속·사용이 괜찮다고 직접 확인했다. 재페어링·서버·설정 변경 없이 기본 접속 관찰을 닫았다. 성공한 WS 요청들은 측정됐지만 UI·Android 중 어느 연결인지 서버 로그만으로는 식별하지 못했다. 모든 UI 패널·도구 권한을 검증한 것은 아니며, 스킬 제안 패널 요청 오류는 NEXT에 별도 관찰로 남겼다.

## 2026-10-14 — OpenClaw 10.2→10.3 마이너 교체 (GLG 방식), 기억 패치 v3

- GLG 결정: *"마이너 버전 업데이트 백업 롤백 준비하지 않고 게이트웨이 안돌때 하면될거야. 리허설 할필요 없고
  이미지 가져와서 교체하는 식으로"*. 그래서 cold archive·Doctor 리허설·복원 시험 없이 교체만 했다. 절차는
  `.claude/skills/openclaw-update`로 승격했다(자동화 없이 체크리스트와 함정표, 읽기 전용 점검 스크립트 둘).
- 판정: `package.json openclaw.schemaVersions`가 10.2·10.3 모두 `{state:20, agent:24}`.
  compare는 ahead 90 / behind 0(선형)이다. ARM64 digest는 `c9af5b53…`, label revision은 `59cb447`.
  10.3 수정 중 우리에게 해당하는 것(claude-cli MCP 도구 권한 #165432, CLI 도구 이름 #153032,
  Doctor OAuth 보존 #170256, ChatGPT 1000 close #167512)은 커밋 diff로 범위를 확인했다.
  #169412는 `/model` 선택 검사만 고친 것이라 runtime pin 정리의 근거가 아니다.
- 기억 hotfix v3: 상류 소스 blob이 10.2와 같아 여전히 미수정이다. 10.3 이미지 dist에서 다시 측정했다
  (`DoL7k8z2` 원본 `65545cac…` → 결과 `ad1a3fe1…`, helper `34c459c8…` 동일).
  미패치 상태에서 `--baseline` GREEN, 기본 모드 RED. 빌드 안에서 패치 후 10/10.
- 디스크: 9.8 이미지 2개를 지우고(GLG 승인) 7일 넘은 build cache 2.05GB를 정리했다. 이미지를 지워도 cache가 레이어를
  붙잡아 공간이 안 생기는 것을 실측했다. root 여유 6.6G → 11G → 교체 후 7.1G.
- 교체 11:59–12:04 KST: idle gate ready/active 0 → `latest` 재태그 → recreate. 기동 tini ELOOP 4회 자동 회복 →
  startup Doctor → RPC health ok 307초. Docker health badge는 12:07(약 8분)에 healthy.
  기동 Doctor가 만든 `.bak`은 0개이고 `openclaw.json` 변경 경로도 0개다.
- 검증(모델 호출 없음): Telegram 6/6, plugin errors 0(zai global 로드, codex disabled 유지),
  sessions indexed=eligible 6/6, 8+3 URL·comments ping, turnwatch 미완료 턴 0.
- 롤백면: 이미지 `openclaw-custom:10.2-candidate-20261012`(retag + recreate). 9.8로 돌아갈 이미지는 삭제됐다.
- 사후 영수증: 첫 자연 bbot 메멘토(13:26)는 `ok/delivered`, 695초, `claude-fable-5-1`로 완료됐다. 근거는 Opus의 `cron.runs limit 6` 측정 전달(13:39 KST)이며, Gateway healthy·restarts=4 유지도 같은 전달에 포함됐다. 이어 GLG가 제공한 B의 13:38 Telegram 원문으로 실제 메멘토 처리·발행·배달을 보강 확인했다. 원문과 개인 일기 내용은 공개 기록에 옮기지 않았다. 첫 수동 실대화·가족 cron 도구 권한·기억 수렴·Control UI WS·Android는 이 영수증으로 닫지 않는다.

## 2026-10-12 — OpenClaw 9.8→10.2 직행, cron-parent 기억 패치 v2

- 10.2(`b8952d4`)를 9.9·10.1을 건너 직접 올렸다(운영 컷오버 2026-10-12). 9.8 대비 shared state **v19→v20**, agent DB **v24 유지**.
  base는 ARM64 digest `904a62cb…`로 고정하고, 동반 도구도 live 실측 값으로 핀했다(claude-code 2.1.288, summarize 0.25.0,
  yt-dlp 2026.8.19, jsonschema 4.26.0).
- 기억 hotfix는 9.8판을 그대로 쓸 수 없어서 10.2 번들 기준으로 다시 썼다(v2). 원본·결과·helper SHA를 고정했다.
  patch 전 baseline은 parent admission에서 RED, patch 후 10/10이다. 상류 10.2도 미수정(ORACLE §Memory admission hotfix).
  커밋 전에 helper digest 상수 이름을 `KEY_SHA`→`HELPER_SHA256`으로 바꿨다(gitleaks `generic-api-key` 오탐).
  이미지 안 사본(sha `884d7e66…`)과 리포 사본(`94d33e95…`)은 이 이름만 다르고, 결과 SHA `ca089fb0…`는 같다. 다음 재빌드 때 일치시킨다.
- 격리 검증 순서: idle 정지 → cold 사본 → 9.8 재기동 → 사본에 `--network none` Doctor →
  schema 19→20 / config bookkeeping 4경로만 변경 → archive 전체 복원 → 9.8 admission ok / state 20 거부.
  - 첫 회수 판정은 150초 deadline이 180초 간격 health badge를 기다리다 실패했다. RPC `health.ok` 기준으로 고쳤다.
  - 두 번째 시도는 Doctor가 exit 2로 끝났다(10.2의 `doctor --json`은 read-only lint라 `--fix`와 함께 못 쓴다; 9.8의 이름은 `--lint`).
  - 사본 Doctor가 OAuth refresh를 시도했다. 그래서 복사 상태로 하는 모든 실행에서 `--network none`은 필수다.
- 컷오버 18:21–18:32 KST: idle gate → 정지 → stopped-writer archive 1.52GB(`tar -d` live 비교 0) → `latest` 재태그
  → recreate. 기동 Doctor와 ready까지 350초, 재시작 0, ELOOP 0. 기동 Doctor는 DB 사전 백업 `.pre-startup-migration-*.bak`
  1.09GiB를 live config 안에 남겼다(보존 중).
- 검증: `openclaw.json`은 bookkeeping 4경로 외 무변경(보호 10섹션 동일). Telegram 6/6 connected.
  6봇 무배달 smoke 모두 `ok`·`fallbackUsed=false`. sessions indexed=eligible 6/6, 8+3 서빙 URL 기대값 일치.
  Control UI WS·Android·첫 자연 cron·실제 `memory_search`는 사후 관찰로 남겼다.
- 롤백면: `openclaw-custom:9.8-dirty-fix` + 비공개 `~/openclaw/backups/pre-10.2-cutover-20261012T181929/`.
  CLI home(`~/.claude` 등)과 컷오버 뒤 OAuth 토큰은 범위 밖이다.
- 정리(GLG 승인): 9.7 롤백 이미지, 9.8 pre-dirty-fix 이미지, `pre-9.8` cold state, 검증 사본·archive, 복원 scratch를 지웠다.
  `/` 3.1G→7.9G, `/home` 5.8G→11G.

## 2026-10-03 — OpenClaw 9.7→9.8, main·gpt를 GPT-6.1 Sol로

- 9.8(`fc23bc8`)은 **마이그레이션 0**: 두 이미지 dist의 state `toVersion:19`·agent DB 24 동일, 라이브 설정
  사본 `config validate` 양쪽 valid, 스키마 차이는 `silentReply.internal` 제거뿐(미사용). 그래서 오프라인
  Doctor 없이 idle 확인 → 정지 → cold backup(1.4G, SHA·zstd 검증) → 이미지 승격 → recreate.
- 첫 정지가 심볼릭 compose 프로젝트명 때문에 no-op이었다. 라이브 상태를 뜬 백업은 폐기하고,
  `docker-compose.yml`에 `name: openclaw-config`를 고정한 뒤 다시 했다(gotchas §9.8).
- 17:02:38 recreate → tini ELOOP 3회 자동 재시도 → 17:04:36 ready. 기동 Doctor 변경은 cron store 정규화뿐이고
  `openclaw.json` 무변경, cron 2개 그대로. Telegram 6계정 `works`, healthy, claw 302·tailnet 200.
- 모델: `modelPolicy.allow`에 `openai/gpt-6.1-sol` 추가(1번 catch-all `gpt-5.6-terra` 유지), main·gpt primary
  교체. 6봇 무배달 격리 실응답 전부 `ok`·`fallbackUsed=false`(main·gpt는 6.1-sol, 4–5초). `sessions.patch`는
  6.1-sol을 codex harness 요구로 거부해 Android node 세션의 옛 5.6-sol 핀은 남겼다.
- 9.6 이미지 세트와 중복 9.7 태그를 지우고 빌드캐시를 비워 `/` 여유 12G→16.6G. 남은 롤백면은
  `openclaw-custom:9.7-rollback` + 비공개 `~/openclaw/backups/pre-9.8-20261003T165528/`.
- 후속(GLG 승인): 짝 잃은 `pre-9.7` cold state(1.4G) 은퇴(`/home` 여유 19G). 9.8에서 core에서 번들 플러그인으로
  옮겨진 `github`(Control UI 공개 GitHub 링크 미리보기·읽기 전용 리더)를 `plugins.allow`에 추가 — 재시작 없이
  `Plugin replacement applied: github`, Telegram 6계정 `works` 유지.

## 2026-10-02 — OpenClaw 9.6→9.7

- 유휴 전수 확인 후 정지 백업·오프라인 Doctor·재기동. shared state **18→19**, agent DB
  **7개 23→24**, `quick_check` 전부 `ok`. 롤백은 9.6 이미지와 pre-9.7 cold state 전체가 한 짝이다.
- 첫 Doctor가 4월의 빈 Telegram thread-bindings 파일 2개를 거부했다. 정확히 빈 배열임을 확인해
  백업으로 이동하고 재실행. Node 실행의 일시적인 symlink 오류는 절대경로 실행으로 회피했다.
  자세한 재현·경계는 [gotchas](docs/openclaw-gotchas.md) §9.7.
- 보호 설정 비교: 모델·bindings·memory·fallback 유지, 기존 xAI provider의 `enabled:true`
  명시화만 허용. main의 실제 primary는 `openai/gpt-5.6-sol`(이번 업글에서 바꾸지 않음).
- 10:27:40 gateway ready, healthy·재시작 0, Telegram **6계정 works**. 6봇과 선택 Grok 모두
  무배달 격리 실응답 성공(약 5–8초). Claude CLI 2.1.287·Python jsonschema 실행 확인.
- bbot autopilot **10:29:43→10:44:46, ok**. Telegram 답변 실수신은 사용자 확인.
  Android 기존 기기 등록 재사용·connected 확인, 폰 앱은 node surface 기준 2026.8.2.
- Doctor JSON은 경고 2건(기존 plaintext secret-bearing config, LAN bind)으로 `ok:false`,
  오류 finding은 0건. `/dashboard` Telegram 명령 충돌은 별도 후속으로 남긴다.
- 영수증: 비공개 `~/openclaw/backups/pre-9.7-20261002T101825/`의 전체 cold archive+SHA,
  Doctor pass1/3 로그 및 `verify/`. 공개 리포에는 인증·DB·설정코드를 넣지 않는다.

## North Star — 이 repo는 무엇인가

멀티 디바이스 NixOS 저장소(`oracle` / `nuc` / `laptop` / `thinkpad`)이자, **Oracle 클라우드 VM 위 OpenClaw 봇 런타임의 운영 mother repo**.

- 호스트는 단단하게, Docker는 교체 가능한 런타임으로.
- 가족이 쓰는 봇(glg)이 끊기지 않게 — Oracle 작업은 서비스 신뢰성 작업이다.
- 예산 사고(과거 10만원 Gemini 임베딩 폭탄)는 컨테이너 안이 아니라 호스트 키 수명주기에서 차단.
- 운영 실패는 [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md)에, 버전·결정 이력은 이 파일에 기록해 다음 세션이 반복하지 않게.

---

## 2026-07 스냅샷 위치 — `v2026.7.2` (현재 운영 버전은 [ORACLE.md](ORACLE.md) LIVE 줄)

`v2026.5.31`(첫 CalVer) 이후 `v2026.6.2`·`v2026.6.4`·`v2026.6.10`·`v2026.6.13`을 거쳐 현재. 이번 스냅샷의 큰 줄기: **NixOS 25.11(EOL 2026-06-30) → 26.05 "Yarara" 디바이스 베이스 이관** — 오버레이 대청소 + pnpm 전역 단일화 + 외부패키지 `scripts/external-packages.sh` SSOT화 + 패키지 통제 3층 모델(AGENTS.md §2.5). 안전 순서로 완료: thinkpad(x86 canary) switch+재부팅 → oracle `nixos-rebuild build .#oracle`(aarch64 게이트, closure 선실체화) → switch → **재부팅 콜드부팅 GREEN**(gen #59 current·#58 25.11 롤백 보존, `systemctl --failed` 0, 12컨테이너 자동복구, caddy 6-세트 서빙, openclaw 6봇 healthy). 변경 목록은 [CHANGELOG.md](CHANGELOG.md), 다음 할 일은 [NEXT.md](NEXT.md). 봇 런타임 이력은 아래.

**인프라 형상**
- **디바이스 4종**: `oracle`(aarch64 클라우드 VM, headless, 봇 런타임) / `nuc`(home server) / `laptop`(Samsung NT930SBE) / `thinkpad`(work GUI). i3는 oracle 제외 GUI 디바이스에만, oracle은 headless 프로파일.
- **Docker 스택 (Oracle, 설정값까지 공개)**: openclaw · forge · caddy · remark42 · homeassistant · geworfen · umami · autoheal (+ 비활성 mattermost/synapse). nixos-config 커스텀만으로 이 oracle 형상을 재현 가능 — 반년+ 담금질한 공개 인프라.
- **NixOS 채널**: `nixos-26.05` "Yarara" + home-manager 26.05 (stateVersion 25.05 고정 — 최초 설치 마커, 올리지 않음). **v2026.7.2에서 25.11→26.05 이관 완료**(25.11 EOL 2026-06-30 전). 26.05 이관 때 오버레이를 비웠으나 이후 26.05가 못 따라오는 것만 `nixpkgs-unstable` input으로 되살렸다 — 현재 예외는 **tdlib / zmx / emacs(31.1)** 셋뿐이고, 사유는 `flake.nix` 주석과 아래 운영 결정 이력에 있다. oracle은 `build .#oracle` 게이트 후 switch·재부팅까지 검증.

**봇 런타임 요약**
- OpenClaw **2026.7.1**(2026-07-14), healthy, boot config warnings 0, plugins 14/errors 0 (mattermost 번들 외부화 → 죽은 엔트리 제거).
- **Codex lane: gpt `openai/gpt-5.6-sol`, glg(가족) `openai/gpt-5.6-terra`** (2026-07-14 7.1 업글에서 5.5→5.6 승격, 2단 probe 검증). 5.5는 롤백용 카탈로그 + allowlist catch-all 1번.
- main `anthropic/claude-opus-4-8`, **bbot `claude-fable-5`(2026-07-12 재승격), mini `claude-sonnet-5`(2026-07-12)** — claude-cli runtime canonical, per-agent auth inherit.
- 전 봇 OpenClaw 네이티브 provider/runtime — **ACP 제거 완료**(2026-06-10, gemini→`google` google-gemini-cli OAuth). third-party ACP 의존 0.

**문서·릴리즈 체계**
- AGENTS.md(현재 상태) / NEXT.md(다음) / ROADMAP.md(이력·서사) / CHANGELOG.md(무엇이 바뀌었나, CalVer) + 디바이스 핸드북 ORACLE.md·THINKPAD.md + docs/openclaw-gotchas.md(함정).
- 릴리즈: agent-config `tag-release` 스킬(CalVer `vYYYY.M.D`) + `commit` 스킬(daily loop). `v2026.5.31`이 첫 적용.

---

## OpenClaw 업그레이드 이력

> 절차 / 검증 / 함정은 사이클별로 박는다. 활성 함정은 [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md)로 승격된다.

### 2026.11.10 (2026-11-25, GREEN) — 메이저 컷오버

운영 코디 `20261008T152203-145c2f`가 검수를 맡겼고, 실무 코디 Claude Code Opus `20261123T183855-3783fb`가 단독 writer로 진행했다. GLG 승인은 두 번이었다. 하나는 "문제 크게 없으면 진행해", 다른 하나는 Auto-B 권한 변화를 보고한 뒤의 "괜찮아 그냥 가자 메멘토비는 괜찮다"·"시간넉넉허니까 업그레이드 진행쭉 가라"다. preflight는 11.9 MINOR(36/38, ahead 13), 11.10 FAIL이었다. 11.10은 main 11-16 분기 계열이라 diverged(ahead 8309 / behind 1993)이고 state 36→40 / agent 38→42다. 11.9는 대안 정보로만 남겼다. 11.8의 #202984(Doctor 문구 수정)는 11.10에 없다.

- hotfix v6 (11.10): corpus-policy blob `ff6b892`는 여전히 미수정이었다. 분류기 사본은 4개에서 3개로 줄었다(sqlite-store 번들 사본 소멸). helper export 글자는 `x`/`S`/`p`다. 미패치 base는 baseline GREEN / default RED였고, 빌드 안에서 12 × 3 GREEN이었다. candidate `67683ca9…`(claude 2.1.322), base arm64 `b9410d97…`.
- 격리 validate는 `skills.workshop` Unrecognized 1건만 거부했다(예측한 그대로). `--network none` 리허설은 hot 스냅샷에 복사된 gateway-owner lease 때문에 처음에 거부됐다. 사본에서만 `recover-lock --confirm`으로 풀었다. 11.8 정상 정지에서 lease 해제를 확인한 뒤 11.10이 in-place로 36→40 / 38→42를 마쳤다(RPC ok 227초). config 변경 경로 9개를 예측했고 Skill Workshop은 off로 보존됐다.
- 정지 사유 1건: Doctor가 CLI 예약 실행에 owner-only 도구를 준다고 보고했다. Auto-B(`toolsAllow: ['*']`)의 권한이 넓어진다. 보고했고 GLG가 A안(그대로 수용)을 골랐다. allowlist는 바꾸지 않았다.
- 교체: 18:36:46 idle gate ready → 18:37:00 정상 정지, lease 0행 → 18:39:13 cold B `/var/tmp/openclaw-cold-11.10/cold-b-state36-agent38.tar.zst` 봉인(1,282,886,587B, manifest 50958 = 원본, `zstd -t` ok) → 18:39:25 restart:no override로 recreate → 기동 Doctor in-place 마이그레이션 → RPC ok(대기 465초) → `docker update --restart unless-stopped`, RestartCount 0.
- 판정: verify PASS 42 / FAIL 2 / UNKNOWN 1. FAIL 2개는 11.8과 같은 기존 항목이다(deliveryQueues 10-27 session 행, gemini heartbeat config 경로). UNKNOWN은 config 경로 9개이고 리허설과 같다. 첫 verify의 eventLoop degraded(cpu)는 재측정에서 PASS했다. telegram 5/5, hotfix 사본 3 + helper 3 PASS. cron 6개 정의 불변, 책상 세션 불변, Skill Workshop plugin loaded·off, state user_version 40. Doctor는 google-gemini-cli 프로필 1건을 "realm unresolved"로 변경 없이 남겼다.
- 뒷정리(GLG 직접 "태그릴리즈 그리고 뒷정리 바로 해줘"): Doctor `.bak` 11개(0.55GB), 리허설 사본 `/var/tmp/oc-1110-rehearsal`(3.4G, auth 사본 포함), `/tmp/oc-1110-{review,build}`, BuildKit 캐시 1.206GB. `/` +3.55GB(28.4G free), `/home` +0.59GB(17.9G free). **롤백 짝은 남겼다**: 11.8 이미지 `697e7bbe…` + base `1333535099ca…` + cold B. 영수증은 비공개 `~/openclaw/backups/swap-11.10-20261125/`.

### 2026.11.8 (2026-11-24, GREEN) — 마이너 교체

GLG 직접 요청("응 바로 가자 오푸스 옆에 있다 진행 맡겨")을 운영 코디 `20261008T152203-145c2f`가 전했고, 실무 코디 Claude Code Opus `20261123T183855-3783fb`가 단독 writer로 openclaw-update 스킬 마이너 순서대로 진행했다. preflight MINOR(state36/agent38 동일, ahead 314 / behind 0, arm64 `3d081c5d…` label revision 일치). 이미지 package.json도 36/38이고 config schema는 11.7과 바이트 동일했다(경로 7,352). 같은 config의 격리 validate 경고 집합도 11.7 이미지와 같았다. 릴리즈 노트에서 config·auth·plugin 계약 변화는 찾지 못했다.

- hotfix v6 (11.8): corpus-policy blob `ff6b892`와 helper 청크 3개는 바이트까지 같다. 분류기 사본 4개의 바이트와 파일명 3개만 바뀌었다. 미패치 base는 baseline GREEN / default RED였고, 빌드 안에서 12 × 4 GREEN이었다. candidate는 `697e7bbe…`다.
- 교체: 21:46 idle gate ready → SKILL §1-7 plain compose recreate 21:46:55 → tini ELOOP 1회 자동 회복 → RPC ok 21:52:46(+348s), RestartCount 1. 라벨의 compose 파일은 plain 하나가 됐지만 config-hash `39799277…`는 `config --hash` `361991b7…`와 여전히 달랐다(함정 ④, 원인 미확인).
- 판정: verify PASS 44 / FAIL 2 / UNKNOWN 0. FAIL 2개는 11.7과 같은 기존 항목이고, Doctor config 변경은 0이었다. 누락 전사 경고는 11.3 영수증과 같은 대상이었다. 책상·enabled cron·플러그인은 교체 전후 같았다. 첫 자연 메멘토는 11-25 02:30 ok·delivered(386초, claude-cli, fallback 없음)였다.
- 뒷정리(GLG 집합 승인): 11.7 이미지·base, `/tmp/oc-1108`, live와 같은 pre-swap 사본을 지웠다. `/`는 +425MB에 그쳤는데, 지운 레이어를 BuildKit 캐시가 붙잡았기 때문이다. 11-25 GLG 승인으로 BuildKit 캐시 전체(2.517GB)를 회수하자 `/` +3.17GB가 됐다. **롤백 이미지는 없다** — 11.7이 필요하면 Dockerfile 이력 digest로 재빌드한다. 영수증은 비공개 `~/openclaw/backups/swap-11.8-20261124/`.

### 2026.11.7 (2026-11-23) — 메이저 컷오버, heartbeat 퇴역

GLG 직접 지시로 실무 코디 Claude Code Opus `20261123T183855-3783fb`가 실무팀을 꾸렸다: W1 Terra `20261123T184603-22551d`(소스 판독), W2 Opus `20261123T184507-93321c`(교차 검수). 운영 코디 `20261008T152203-145c2f`는 범위·결정만 맡았다. Sonnet 형제는 서비스 장애로 GLG가 닫고 Terra로 대신했다. GLG 결정: entwurf 책상 호환은 이번 통과 조건이 아니다(차후 entwurf 검수 몫), 다른 운영 기능과 복구 기준은 그대로.

- 대상: `v2026.11.7` = `e31bbf05`, arm64 base `fb0f19c9…`(label revision 일치). 계보는 11.4→11.5 한 곳에서만 갈라진다(ahead 11811 / behind 1779). 11.5→11.6→11.7은 선형이고 선언 스키마 점프(state 22→36 / agent 27→38)도 전부 11.5다. preflight는 diverged FAIL이었다.
- GATE-1: hotfix 대상 corpus-policy blob `ff6b892`는 그대로였고, 11.7 dist에서 분류기 사본이 **3→4**로 늘었다(`config/sessions/transcript-session-transcript-corpus-policy-*.mjs` 신설). 미패치 base는 `--baseline` GREEN, default RED였다. **v6** 4사본을 이식했다. main 청크가 함수를 export하지 않게 바뀌어 테스트는 main을 located block + 렉시컬 스코프 증명으로, policy 청크를 실제 export로 실행한다. 1글자 바인딩은 식별자 경계로 찾는다(W2: 거짓 GREEN 방향의 약화 아님). 빌드 안에서 12 assertions × 4 GREEN이었고 candidate는 `9ead8629…`다.
- **config 계약 변화**: 격리 validate가 `agents.defaults`·`entries.gemini`·`entries.bbot`의 `heartbeat`를 Unrecognized key로 거부했다. 11.7에서 heartbeat는 퇴역했고 정기 깨움은 automation job이다. 소스 판독(W1·코디 독립 일치, W2 반례 없음): 명시 heartbeat 에이전트만 대상이고 `0m`은 disabled로 옮겨지며 새로 활성화되는 job은 0이다(`doctor-heartbeat-legacy.ts:97-120`, `doctor-heartbeat-cadence-migration.ts:185-201`, `doctor-heartbeat-monitors.ts:66-75`).
- 정리: GLG 승인으로 `/home`에서 4.68GB를 회수했다(npm 캐시·도구 캐시·copilot·uv prune·`rv-s54-amend`).
- 컷오버: 19:00:51 idle gate ready → 19:00:56 stop -t 60(exit 0) → **cold C**(`/var/tmp/openclaw-cold-11.7/cold-c-state22-agent27.tar.zst` 1,272,479,182B, sha `aec94b91…`, config+auth-profile-secrets 50,611 엔트리, 141초; W2 블로커 반영으로 auth-profile-secrets 포함) → 19:03:31 restart:no override로 recreate → Doctor → **RPC ok 19:09:19(+340s)**, 정지부터 다운타임 8분 23초. ELOOP 0, RestartCount 0, #195208 경합 없음. Doctor 보고 state 36/36, agent 7개 38/38, pending 0.
- 판정: cron 단언 PASS(enabled 집합 불변, monitor 2개 heartbeat→agentTurn disabled, 새 job 0). verify 1차는 telegram 4/5·eventLoop degraded였는데 기동 직후 측정이라 그랬다. 2차는 **PASS 43 / FAIL 2 / UNKNOWN 1**이고 모두 설명된다: deliveryQueues는 11.4 교체 전과 동일한 기존 2행, config heartbeat 검사는 키 퇴역, 바뀐 config 경로는 heartbeat 3 + Doctor bookkeeping 3. 19:19:42 `docker update --restart unless-stopped`(recreate 없음).
- Doctor 산출물: `.pre-startup-migration` bak 9개 + `doctor-cron` bak 1개 = 1.50GB(/home)이고 soak 뒤 승인 정리 대상이다. `workspace-gemini/HEARTBEAT.md`는 job scratch로 이관됐다. `agents/claude` 디렉터리가 entries 밖이라는 알림이 있었다. compose config-hash는 plain과 다르다(함정 ④ 재현).
- 같은 날 GLG가 깨움 표준 방향을 정했다(#13, #10 흡수): 모든 봇을 하나의 규칙으로 깨운다, 모든 봇에 책상, memento/이어 가기는 역할·비용으로, 닷(glgdot)에게 집, OpenClaw로 최대한 커스텀. 정본 초안은 [docs/openclaw-wake.md](docs/openclaw-wake.md)다.
- 남은 것: 첫 자연 memento 20:30 관측, verify heartbeat 계약 갱신, bak 정리와 cold C 보존 기간 결정, GPT 회사 계정 재인증 → [NEXT.md](NEXT.md) §OpenClaw 11.7.

### 2026.11.4 (2026-11-16, GREEN) — 마이너 교체

GLG 직접 지시("지금 시작하자. 단, acpx는 안쓴다"), 운영 코디(145c2f)에 통지 후 openclaw-update 스킬 순서대로 진행. preflight MINOR(state22/agent27 동일, ahead 220). hotfix v5는 상류 blob `ff6b892` 미수정이라 재이식 — 같은 세 사본, 청크 이름만 바뀜, helper 바이트 동일. idle gate ready → recreate 17:58:32 → RPC health ok 18:08:21(9분 45초), RestartCount 0, ELOOP 0, startup 경합 없음. verify PASS 43 / FAIL 1(10-27 session 실패 행, 11.3과 동일) / UNKNOWN 0, config 변경 경로 0. entwurf 책상 pinnedAt 유지. acpx는 재설치하지 않았다(2026.11.3 disabled 그대로). 롤백 이미지 `11.3-candidate-20261113`(같은 스키마). 11.4에 memory rebuild 수정(#196378)이 들어와 memory 동결 판단의 선택지 A 조건이 풀렸다(재구축 자체는 별도 승인).

### 2026.8.1 (2026-08-31, GREEN) — **오프라인 마이그레이션 컷오버**. 버전 bump 가 아니었다

7.1-2(8/04) → 8.1(8/31). 사이 stable 없음(6.34 는 백포트). **한 달치 메이저 + breaking 2건**이라 "이미지 핀
한 줄"로 가는 종래 절차가 통하지 않았다. 게이트웨이를 **26분 정지**하고 오프라인으로 옮겼다
(20:36:40 stop → 21:02:32 8.1 healthy → 21:15:54 최종 이미지 recreate).

**왜 어려웠나**: 실패가 전부 `healthy` 로 보였다. 컨테이너 healthy + 텔레그램 6/6 `works` 가 찍히는 동안
봇은 답을 못 하거나(7·10), 정체성 없이 답하거나(8), 계정에 소유자가 없었다(9). 그리고 의존 사슬이라
하나를 풀어야 다음이 드러났다. 11겹 전체와 재현 절차는
[docs/openclaw-gotchas.md](docs/openclaw-gotchas.md) "조용한 실패 11겹".

**사전 준비 (issue #7, 8/31 낮)**: 격리 lab 2개로 5번(ownership)·1~4번(config/state migration)을 미리 잡았다.
lab 이 못 잡은 것은 6·7(cold archive 에 `credentials/`·`exec-approvals.json` 미포함)과 8·9·10
(lab 은 `--network none` 이라 **실제 턴을 한 번도 안 돌렸다**). **lab 은 절반을 준다 — 나머지 절반은 라이브 턴에서만 나온다.**

**사람이 정한 config 편집 6건** (자동 수선 대상이 아니다 — 전부 정책 결정. 실측: 백업 config ↔ 라이브 config 대조):

| 편집 | 이유 |
|---|---|
| `agents.ownership = "explicit"` | 8.1 스키마가 6에이전트·default 마커 0 을 거부 (`zod-schema.agents.ts:79-85`) |
| `bindings` 에 `telegram:default → main` | 위 결정의 귀결. 7.1 은 암묵적 기본 에이전트가 받아줬다 |
| `plugins.allow` 에서 `phone-control` 제거 | 8.1 에서 은퇴 → boot WARN. "Warn = Error" |
| `skills.workshop` 명시 (`autonomous.mode:"off"` · `approvalPolicy:"pending"` · `allowSymlinkTargetWrites:false`) | 8.1 이 미설정 기본값을 `auto` 로 뒤집는다(#115576). 우리 스킬 트리는 agent-config SSOT 로의 심볼릭이라 자율 쓰기 경로를 열어둘 수 없다 |
| 6봇 **workspace 명시** | 8.1 은 미지정을 `workspace/<agentId>` 로 해석 → main 이 `workspace/` 의 IDENTITY/AGENTS/MEMORY 를 통째로 잃었다 (11겹 표 8번) |
| `openai/gpt-5.6-{terra,sol,luna}.agentRuntime = openclaw` | 8.1 이 "codex 플러그인 비활성 + codex 런타임 해상"을 경고→**거부**로 승격 (11겹 표 11번). 2026-08-07 GLG 결정의 완결 |

나머지 17건 semantic 변환(`memorySearch→memory.search`, `agents.list→agents.entries`,
`models→modelPolicy.allow` 등)은 8.1 startup config repair 가 결정적으로 수행했다. **lab config 를
통째로 복사하지 않았다** — doctor 가 model auth/wizard 경로도 건드리기 때문.

**codex 런타임 — 2026-08-07 결정이 미완이었음이 드러났다.** 그때 `plugins.entries.codex.enabled=false` 로
껐지만 `openai/gpt-5.6-*` 세 모델은 `{}` 인 채라 **여전히 Codex 런타임으로 해상**되고 있었다. 7.1 은 doctor
경고 7건으로 봐줬고 우리는 그걸 소음으로 취급했다. 8.1 은 fail-closed 한다(#110447) → gpt 봇 + **6봇 공유
subagents** + active-memory 가 죽는다. 세 모델에 `agentRuntime:{id:"openclaw"}` 를 명시해 결정을 완성했다.
doctor 경고 7 → **0**. 과금 안전은 사전 확인됨 — OpenAI API 키가 env 에 없고 `openai:…[openai/oauth]`
구독 프로필뿐이라, 어느 쪽을 골라도 종량제로 샐 수 없었다.

**이미지 — 8.1 과 무관한 조용한 실패 하나가 겹쳤다.** base 가 npm 11.13.0 → **12.0.2** 로 올라갔고, npm 12 는
install script 를 `allowScripts` 로 기본 차단한다. `@anthropic-ai/claude-code` postinstall 이 안 돌아
`bin/claude.exe` 가 **500B 에러 shim**(7.1 은 285457336B)으로 남았다 — 빌드 로그엔 error 가 아니라
`npm warn install-scripts` 만. claude-cli 봇 4개가 매 턴 spawn 1.1초 만에 죽는데 빌드·부팅·채널은 전부 통과했다.
Dockerfile 을 3단으로 고정: `--allow-scripts` + `node install.cjs`(멱등) + **`claude --version` 빌드 게이트**.
게이트가 핵심이다 — 없으면 다음 bump 에서 같은 회귀가 또 조용히 지나간다.

**검수 (3층 전부 통과)**: 컨테이너 healthy·restart 0 / 채널 6/6 `works` / **6봇 격리 프로브** — main(opus-5)
glg(sonnet-5) mini(sonnet-5) bbot(fable-5) gemini(copilot gemini-3.7-flash) 정체성·모델 정확.
gpt 는 ChatGPT **5h 쿼터 100% 소진**(22:12 리셋)이라 `rate limit` 으로 막혔다 — 런타임 도달은 확인됐고
서빙 최종 확인은 쿼터 창 이후로 남겼다. 방어선 유지 확인: catch-all #1 `openai/gpt-5.6-terra`,
`modelPolicy.allow` 7개, workshop `off`, dreaming `false`, `dmScope` 유지, 6봇 워크스페이스·모델 prefix 불변.

**롤백면**: `openclaw-custom:7.1-rollback` 이미지 + `backups/pre-8.1-cutover-20260831T203708/`
(1.8G cold: openclaw.json·agents·state·plugin-state·tasks·cron + `ROLLBACK.sh`). 마이그레이션된 state 로는
롤백하지 않는다 — cold 백업이 롤백 원본이다.

### 2026.7.1 (2026-07-14, GREEN) — **GPT-5.6 진입 + 봇 모델 재배치**

6.11 다음 stable. **월간 대형 롤업**(2,018 PR / 3,063 기여 / 532 contributors) — 6.x 계열의 유지보수 patch들과 성격이 다르다. breaking 섹션 없음, 릴리즈 기조 자체가 "안전한 업그레이드"(마이그레이션·플러그인 수리를 gateway ready 보고 *전에* 끝내고, 읽을 수 없는 `openclaw.json`은 교체 거부). 절차 동일: `Dockerfile` `FROM ...:2026.6.11 → :2026.7.1`(두 사본 동기) + `docker compose build` + `up -d --force-recreate`. 봇 유휴 확인 후 gateway 정지하고 진입(GLG 지시).

**핵심 — GPT-5.6 세 티어**: `openai/gpt-5.6-{sol,terra,luna}` (sol=flagship·bare `openai/gpt-5.6` 별칭 / terra=균형 / luna=저가·고속). 전부 272k·text+image·`xhigh`/`max` reasoning. **limited preview**지만 우리 Codex OAuth 워크스페이스는 세 티어 전부 카탈로그 등재 + 서빙 확인. 명시적 모델 핀은 릴리즈가 건드리지 않는다(fresh 설정만 5.6 기본값 픽업) — 업글 직후 glg/gpt는 `gpt-5.5` 그대로였다.

**모델 재배치 (GLG 결정)**: gpt → `openai/gpt-5.6-sol`, glg(가족) → `openai/gpt-5.6-terra`. main(`opus-4-8`)·bbot(`fable-5`)·mini(`sonnet-5`) 현행 유지. **승격 절차는 5.28/fable-5 원칙 그대로 2단**: ① primary 유지한 채 `--model` 오버라이드 격리 probe(`--deliver` 없이 → 실사용자 노출 0)로 서빙 선검증 → sol/terra 둘 다 `fallbackUsed=false` ② promote 후 오버라이드 없는 라이브 턴으로 재확인(`winnerModel=gpt-5.6-{sol,terra}`, fallback 0). 5.5는 per-agent 카탈로그에 롤백용 보존, **allowlist catch-all 1번 자리도 `gpt-5.5` 유지**(정체성 훼손 최소 catch-all 원칙). **배치 근거는 단가 그 자체다 — 이 승격은 비용 인상이 아니다.** 토큰 단가(API $/1M in/out): 5.5 = $5/$30, **sol = $5/$30(동일 단가, 상위 모델)**, **terra = $2.50/$15(절반, 5.5와 경쟁 가능한 성능)**, luna = $1/$6(1/5, 단 성능 우위 미보장). 즉 gpt는 값을 더 안 내고 상위 모델을 얻었고, **가족봇 glg는 오히려 싸졌다**. luna는 경량 lane(subagents/recall) 후보로 남겨둠([NEXT.md](NEXT.md)). ⚠️ 비교는 **토큰 단가**로 하라 — 메시지당 크레딧(5~40, 프롬프트 길이 의존)과 1M당 크레딧을 섞으면 비용 방향을 거꾸로 읽는다(이번에 실제로 헛짚었다가 GLG가 정정).

**gemini 함정 — 모양이 바뀌었다**: 컨테이너 자동 마이그레이션은 gemini를 **안 건드렸다(드리프트 0)**. 대신 read-only `doctor`의 **changes-preview에 재작성이 "대기"로 찍힌다** — *"Moved agents.list.gemini.model legacy runtime primary refs to canonical provider refs"*. 즉 7.1의 위험은 업글이 아니라 **`--fix` 버튼 자체**다. `--fix` 금지 원칙 유효(추가로 이번 릴리즈의 doctor는 "retired 모델명 병합"도 수행 — 우리 롤백용 카탈로그 `sonnet-4-6`/`opus-4-8`/`gpt-5.5`가 병합 대상이 될 수 있다). agy/antigravity provider는 7.1에도 미등장 → OAuth prefix 기준선 유지.

**메모리 마이그레이션 (이번 사이클의 유일한 실질 리스크)**: legacy `~/openclaw/config/memory/*.sqlite` → per-agent SQLite 통합. main/glg/gpt/bbot은 이미 per-agent 저장소를 쓰고 있어 레거시 사이드카만 `.migrated` 아카이브됐고, **gemini(41 source/670 chunk)·mini(36/125)만 실제 이관**. 검증: 4096d(qwen3-embedding-8b) 유지, main 316 / glg 3,650 / gpt 862 chunk 인덱스 정상, `memory search` 실검색 통과. `.migrated` 원본 ~1.4G는 롤백 대비 보존.

**번들 외부화 — mattermost** (pi-shell-acp·deepseek 6.9에 이은 세 번째): boot `Config warnings`에 "plugin not installed: mattermost". 우리 엔트리는 `enabled:false` 죽은 설정이라 `config unset plugins.entries.mattermost`로 제거 → **WARN 0 복귀**. `channels.mattermost`(botToken 보유)는 dead 설정으로 남음 → NEXT.md.

**검증**: `OpenClaw 2026.7.1` healthy, **boot config warnings 0**, plugins 14 loaded/errors 0, skills 42 eligible/missing 0. 6봇 drift 0. claude-cli 3봇(main/mini/bbot) headless auth OK(oauth) + bbot 라이브 `claude-fable-5 fallbackUsed=false`. 전 봇 `fallbacks: []` 유지. 백업 `config/openclaw.json.bak-pre-7.1-20260714`. 롤백: Dockerfile FROM 6.11 환원(주석 보존) + rebuild·recreate.

### 2026.6.10 (2026-06-24, GREEN)

6.9 다음 stable **한 칸** — 유지보수·견고화 patch (250 commits, 대부분 CI/test/`chore(deadcode)`/crabbox·parallels 빌드 격리, 운영 영향 4그룹뿐). 방침(GLG) 동일: **gemini-cli 안 쫓음**(403 DOWN 유지), **claude-cli + codex 서빙 유지가 목표**, **`doctor --fix` 미사용**(read-only `doctor`만, surgical `config set/unset`). Docker 절차: `~/openclaw/Dockerfile` `FROM ...:2026.6.9 → :2026.6.10`(runtime SSOT = openclaw-config repo, nixos-config `docker/openclaw/Dockerfile` 미러 동기) + `docker compose build --pull && up -d --force-recreate`. codex plugin stock 자동 6.10. 빌드 전 디스크 85%(15G) → builder prune로 build cache 3.4G 회수 **80%(20G)**.

**무엇이 바뀌나 — 운영 영향 4그룹** (Breaking 없음, 릴리즈 노트 명시 + compare에 schema/migration breaking commit 부재):
- ① **Fast mode for conversations** (유일한 사용자 가시 신기능): 짧은 대화 턴은 fast mode, 긴 런은 normal 복귀. codex/claude-cli/ACP 전반에서 retries·fallback·progress event에 fast-mode state 유지 + Codex service-tier clear & auto fast status 렌더. **config 키 0** — 6.10 디폴트 수용(런타임 자동 발현, 드리프트 없음).
- ② **hook registry trusted-policy 보존** (#94545): `before_tool_call`이 composed live plugin registry를 일관 사용 — approval workflow용. 우리 approval 비활성이라 영향 적음. + codex projected-context-after-hooks 견고화 다수.
- ③ **provider plugin registry refresh after setup installs** (#95792): first-time onboarding에서 외부 provider(deepseek/groq/cerebras) 설치 후 stale registry로 auth가 끊기던 것 fix. 우리 onboarding 안 함 → 직접 무관, deepseek 부활 시 `plugins install` 흐름에 도움.
- ④ **cron delivery awareness for target sessions** (#93580) + 채널 전환 시 stale channel-origin 누수 차단. cron 쓰면 순이득.
- 비해당: Zai GLM-5.2 reasoning levels / StepFun ClawHub / Gemini schema deadcode 제거.

**gemini 드리프트 0 — `doctor --fix` 미사용 효과 (6.9 패턴 유지)**: read-only doctor가 gemini 마이그레이션을 *제안*만 하고 미적용. 단 이번 6.10 doctor 제안은 6.6/6.8의 `google/`(api-key 금지경로) 재작성과 **달리** "canonical provider refs + **google-gemini-cli runtime 선택**" 방향 — 우리 baseline(`google-gemini-cli/`)과 정합. 그래도 `--fix` 안 했으므로 현 상태 그대로 유지(403 DOWN, agy 이관 대기).

**검증**: `OpenClaw 2026.6.10`, healthy(t+20s), **config warnings 0**(non-loopback bind 경고만 — LAN bind 의도·상시·무해). 모델 6봇 drift 0: main/bbot `claude-opus-4-8`, mini `sonnet-4-6`, glg/gpt `gpt-5.5`, gemini `google-gemini-cli/gemini-3.1-pro-preview`(403 DOWN). probe: `anthropic/claude-opus-4-8`(claude-cli OAuth) **ok·6s** / `claude-cli/claude-opus-4-6 ok·2.7s` / codex `openai via codex status=usable`(anthropic usage 5h 81%·Week 77% 여유) / gemini `google-gemini-cli/...` auth→**403 insufficient scopes**(예상된 DOWN) — **claude+codex 서빙 라이브 확인**. telegram→agent end-to-end는 oracle libtdjson 부재로 GUI 측 GLG ping으로 확인. 백업: `config/openclaw.json.bak-pre610-20260624T151838`. 롤백: Dockerfile FROM 6.9 환원(주석 보존) + rebuild·recreate.

### 2026.6.9 (2026-06-22, GREEN)

6.8 다음 stable **한 칸** — 유지보수·견고화 patch. 방침(GLG): **gemini-cli 안 쫓음**(403 DOWN 유지 수용), **claude-cli + codex 서빙 유지가 목표**, **`doctor --fix` 미사용**(설정 통째 재작성 위험 — read-only `doctor`만 보고 surgical `config set/unset`). Docker 절차: `~/openclaw/Dockerfile` `FROM ...:2026.6.8 → :2026.6.9`(runtime SSOT = openclaw-config repo, nixos-config `docker/openclaw/Dockerfile` 미러 동기) + `docker compose build --pull && up -d --force-recreate`. codex plugin stock 자동 6.9. 빌드 전 디스크 97%(3.7G) → builder/dangling prune로 **78%(21G)** 확보(빌드캐시 9.7G 회수).

**⚠️ Breaking — strict plugin discovery crash loop (봇 다운 → 고침)**: 6.9의 "Gateway plugin discovery at startup"이 startup에서 plugin path를 **strict 검증** → 죽은 `plugins.load.paths`(`.../pi-shell-acp/plugins/openclaw`, 존재 X)를 **hard-fail**로 거부하며 게이트웨이 crash loop(가족봇 다운). 6.8까지는 경고였던 게 6.9에서 치명. `doctor --fix` 없이 죽은 path만 surgical 제거(`plugins.load.paths: []`, 엔트리는 disabled 유지) → restart 복구. **업글 전 `plugins.load.paths` 죽은 경로 선제 점검**이 교훈.

**Provider 외부화 정리 (Standalone official provider plugins)**: 6.9가 perplexity/discord/deepseek를 **번들 → 외부 npm 패키지**로 분리 → 미설치 "not installed" 경고. **perplexity 웹검색은 설치 안 함** — 우리 6봇은 전부 spawned-CLI 런타임이라 검색은 런타임 내장(codex=Codex Hosted Search, claude-cli=Claude WebSearch)으로 충당, OpenClaw perplexity 도구는 redundant(7일 무호출 실측). 따라서 죽은 config를 surgical 제거: `tools.web.search`(perplexity sonar) + `plugins.entries.{discord,perplexity,deepseek}` + `plugins.allow.{deepseek,perplexity}` → **config warnings 0**. deepseek 부활 시 `openclaw plugins install @openclaw/deepseek-provider` + entry/allow 재추가 필요(외부화로 절차 변경).

**gemini 드리프트 0 — `doctor --fix` 미사용의 효과**: 6.6/6.8에서 매 업글마다 `doctor --fix`가 gemini를 `google/`로 재작성하던 드리프트가, 이번엔 `doctor --fix`를 안 돌려서 **발생 안 함**. gemini는 `google-gemini-cli/gemini-3.1-pro-preview` 그대로 유지(403 DOWN, agy 이관 대기 — 안 쫓음).

**검증**: `OpenClaw 2026.6.9`, healthy(t+15s), **config warnings 0**, 13 plugins(active-memory/anthropic/browser/canvas/codex/device-pair/file-transfer/google/memory-core/openai/phone-control/talk-voice/telegram). 모델 6봇 전부 보존(drift 0): main/bbot `claude-opus-4-8`, mini `sonnet-4-6`, glg/gpt `gpt-5.5`, gemini `google-gemini-cli/...`(403 DOWN). probe: `anthropic:claude-cli=OAuth ok·3s`, `openai/gpt-5.5 ok·5.4s`(codex usage 5h 99%/Week 72%) — **claude+codex 서빙 라이브 확인**. telegram→agent end-to-end는 oracle에 libtdjson 부재로 GUI 측 GLG ping으로 확인. 롤백: Dockerfile FROM 6.8 환원(주석 보존) + rebuild·recreate.

### 2026.6.8 (2026-06-17, GREEN)

6.6 다음 stable **한 칸** (6.7은 beta만, 6.6→6.8=373 commits) — 유지보수·견고화 patch. Docker 절차: `~/openclaw/Dockerfile` `FROM ...:2026.6.6 → :2026.6.8`(runtime SSOT = openclaw-config repo, nixos-config `docker/openclaw/Dockerfile` 미러 동기) + `docker compose build --pull && up -d --force-recreate`. codex plugin stock 자동 6.8.

**직접 이득**: Telegram rich delivery(표/리스트/expandable blockquote/의도된 줄바꿈 보존 — 주 채널, 전 가족봇) + memory 견고화(과대 임베딩 배치 431 분할·full reindex rollback/cache 복구·QMD transient 유지) + Codex/Claude replay 복구(OpenAI reasoning-sig·Anthropic thinking-sig recovery, heartbeat dedupe, auto-reply final reply, unknown OpenAI selector 거부) + OAuth image-default를 Codex로 라우팅(우리 `gpt-image-2` 정합) + Hono 4.12.25 패치. **비해당**: Copilot tool-streaming / LM Studio binary-thinking / NFS WAL / WhatsApp·Slack·Discord·Feishu.

**마이그레이션 — doctor --fix 의무 유지**(SQLite auth 마이그레이션 연장선): 실행 결과 Plugins Errors 0 / Skills Eligible 42·Blocked 0, 3봇 Anthropic auth GREEN(`anthropic:claude-cli=OAuth`, 공유 `~/.claude` mount 함정 미재발), openai/codex 서빙 ok.

**⚠️ doctor가 일으킨 gemini 드리프트 (6.6에 이어 6.8에서도 실측·되돌림)**: `doctor --fix`가 또 gemini를 `google-gemini-cli/gemini-3.1-pro-preview` → `google/gemini-3.1-pro-preview` + agent `models` 맵에 `google/...{agentRuntime:google-gemini-cli}` 추가로 **자동 재작성**. `google/`는 api-key(나노바나나 이미지 전용) 금지경로라 되돌림(`config set agents.list.3.model.primary google-gemini-cli/...` + `config unset agents.list.3.models["google/..."]` + restart). **agy 이관 진행 중이라 이 드리프트는 doctor --fix마다 반복 — 6.8 릴리즈에 agy/antigravity provider 없음 확인**(gemini는 403 OAuth 스코프로 DOWN 유지, agy 연동 대기). 절차·경계는 ORACLE.md gemini 함정 블록.

**우리쪽 접점 스모크**: force-recreate 후 `emacs-agent` env·소켓 주입 GREEN(`emacsclient -s /run/emacs/server -e "(+ 6 8)"` → `14`, 6.6 보안 하드닝 경로 유지). Telegram 6봇 provider 시작 + isolated polling ingress 정상, 에러 0.

**검증**: `OpenClaw 2026.6.8`, healthy(t+15s), doctor Errors 0. 모델: main/bbot `claude-opus-4-8`, mini `sonnet-4-6`, glg/gpt `gpt-5.5`, gemini `google-gemini-cli/gemini-3.1-pro-preview`(되돌림, 403 DOWN). probe: claude-cli/codex 서빙 ok·gemini 403 그대로. 롤백: Dockerfile FROM 6.6 환원(주석 보존) + rebuild·recreate.

### 2026.6.6 (2026-06-13, GREEN)

6.5 다음 stable **한 칸** — 보안 경계 강화 위주 patch. Docker 절차: `~/openclaw/Dockerfile` `FROM ...:2026.6.5 → :2026.6.6`(runtime SSOT = openclaw-config repo, nixos-config `docker/openclaw/Dockerfile` 미러도 동기) + `docker compose build && up -d`. codex plugin stock 자동 6.6.

**핵심 주의 — 보안 하드닝의 우리쪽 접점**: "host 환경 상속 / MCP stdio / sandbox bind / Codex HTTP 접근" 경계가 조여짐. oracle custom 빌드에서 유일하게 닿는 곳은 **`emacs-agent.sh` 의 env·소켓 주입** — recreate 후 스모크: `PI_EMACS_AGENT_SOCKET=/run/emacs/server` + `emacsclient` 바이너리 생존 확인 GREEN(하드닝이 주입 경로 미침해). **직접 이득**: Telegram 라우팅/스트리밍/콜백 신뢰성 수정(주 채널) + 무단 DM 텍스트 캐시/프롬프트 컨텍스트 미포함(cross-DM 계열 하드닝) + 세션 재바인드 후 stale approval followup 제거. **운영 변경**: compaction 기본 타임아웃 180s 단축(명시 설정 존중).

**마이그레이션 — doctor --fix 의무 유지**: "SQLite 인증 마이그레이션 검증 후 정리"(6.5 SQLite 이전의 연장). 실행 결과 Errors 0, 3봇 Anthropic auth GREEN(공유 `~/.claude` mount 함정 미재발), openai/codex 서빙 ok.

**⚠️ doctor가 일으킨 gemini 드리프트 (실측·되돌림)**: `doctor --fix`가 gemini를 `google-gemini-cli/gemini-3.1-pro-preview` → `google/gemini-3.1-pro-preview` + `agentRuntime.id=google-gemini-cli`로 **자동 재작성**. `google/`는 api-key(나노바나나 이미지 전용) 금지경로라 되돌림(config set primary + models 맵 엔트리 unset). agy 이관 진행 중이라 이 드리프트는 당분간 반복 예상 — 아래 운영 결정 이력 참조.

**검증**: `OpenClaw 2026.6.6`, healthy, doctor Errors 0. 모델: main/bbot `claude-opus-4-8`, mini `sonnet-4-6`, glg `gpt-5.5`(이번 재승격), gpt `gpt-5.5`, gemini `google-gemini-cli/gemini-3.1-pro-preview`(되돌림, OAuth 스코프-403 별도 — GLG device-code 재로그인 대기). 롤백: Dockerfile FROM 6.5 환원(주석 보존) + rebuild·recreate.

### 2026.6.5 (2026-06-10, GREEN)

릴리즈 트레인이 **월별 patch 넘버링으로 전환** — 6.2~6.4 stable 부재, 6.1(6/3) 다음 stable이 곧 6.5(6/9). 따라서 6.1 → 6.5 는 **stable 한 칸**. Docker 절차: `~/openclaw/Dockerfile` `FROM ...:2026.6.1 → :2026.6.5` + `docker compose build --pull && up -d --force-recreate`. codex plugin은 stock(번들)이라 base bump와 함께 자동 6.5.

**우리 직접 이득 (이 hop을 택한 이유)**: Anthropic/Codex/ACP/agent recovery 대거 수정 — stream start 이벤트를 `message_start`까지 지연시켜 **prompt-cache 만료·Gateway restart 후 extended-thinking 복구**(#90667/#90697), compaction 후 stale thinking signature 제거, **빈 completion handoff 거부**, parent streaming-off override 보존, Codex 세션/스레드 마이그레이션 엣지케이스(#90729 외). + **MCP tool-result 강제 coercion**(`resource_link`/`audio`/malformed image를 materialize 경계에서 text화 → Anthropic 400·세션 히스토리 오염 방지, #90710/#90728). + message-tool send가 delivery로 카운트(#90123). ROADMAP에 박힌 EPIPE·빈응답·streaming-off 계열의 정공 수정 묶음.

**Breaking/마이그레이션 — auth profiles → SQLite (#89102, 의무 확인)**: auth 저장 형식이 per-agent JSON → SQLite로 이전. 업그레이드 후 `openclaw doctor --fix` 실행 → `openclaw-agent.sqlite` 생성, 구 `auth-profiles.json`/`auth-state.json`/`auth.json`은 `*.sqlite-import.<ts>.bak`로 보존(데이터 손실 0). 검증 결과 **stale OAuth shadow 미발생** — 모든 봇 `anthropic:claude-cli: expiring(7h)`(정상 만료 advisory, 자동 refresh), `Headless Claude auth: OK(oauth)`. 공유 `~/.claude` mount 함정(2026-05-31·6.1 사례)이 이번엔 재발 안 함. cron legacy JSON → SQLite도 doctor preflight 자동 마이그레이션.

**안심 포인트**: 위험한 **session-metadata SQLite 마이그레이션은 6.5 beta train에서 의도적 보류**(JSON-backed 유지) — 가장 큰 마이그레이션 리스크가 빠진 릴리즈.

**신규 WARN — pi-shell-acp provider 카탈로그 (gemini ACP)**: 6.5 strict provider 검증이 `plugins.entries.pi-shell-acp` 의 `provider must be an object` 를 새로 잡음(stub provider는 정상 registered). gemini ACP는 이미 **삭제 예정**이라 무관 — 오히려 삭제 근거 강화. **→ 2026-06-10 gemini 네이티브 전환 + pi-shell-acp 제거로 이 WARN 해소**(아래 운영 결정 이력). 그 외 WARN: non-loopback bind(harmless 기존)·Personal Codex CLI assets isolated-homes(harmless info).

**검증**: `OpenClaw 2026.6.5`, ready 5.2s, **14 plugins**(6.1의 13 + 신규 `openai` 플러그인 — Codex/OpenAI provider 분리), healthy. doctor **Errors 0**. 모델 전부 보존: main/bbot `claude-opus-4-8`, mini `sonnet-4-6`, glg `gpt-5.4`(전날 강등 유지), gpt `gpt-5.5`. 디스크 8.9G(91%, 약간 빠듯 — 추후 generation 정리 여지). 롤백: Dockerfile FROM 6.1 환원(주석 보존) + rebuild·recreate.

### 2026.6.1 (2026-06-04, GREEN)

별도 host-native(비-Docker) 레퍼런스가 같은 hop을 먼저 밟아 **3봇 GREEN** 으로 검증한 뒤 oracle(Docker) 적용. "삽질을 먼저 해둔" 선검증 사이클. Docker 절차: `~/openclaw/Dockerfile` `FROM ...:2026.5.28 → :2026.6.1` + `docker compose build --pull && up -d --force-recreate`. **codex plugin은 base image 번들이라 자동 6.1** — host-native 의 `pnpm -g add openclaw@latest && openclaw plugins update @openclaw/codex` 동시 업글(버전 mismatch = `listRegisteredPluginAgentPromptGuidance is not a function`) 함정 **비해당**.

**핵심 breaking — codex lane 401 → doctor --fix canonical migration (의무)**: 6.1이 *"public OpenAI API-key profiles 를 native Codex app-server auth 로 취급하지 않음"* 으로 바꿔, codex lane(glg `openai/gpt-5.4` · gpt `openai/gpt-5.5`)이 `api.openai.com 401` 로 깨질 수 있다. `openclaw doctor --fix` 가 **"Migrated legacy OpenAI Codex auth profile config to the canonical OpenAI provider"** (`~/.openclaw/agents/main/agent/auth-profiles.json` → provider `openai`, backup `.openai-provider-unification`) 로 복구. 업그레이드 직후 `doctor`가 `Legacy openai-codex/* session route state detected. needs repair` 로 표면화 → `--fix` 적용 후 소멸. (NEXT §6 "업그레이드 직후 doctor --fix 의무"의 6.1 사례.)

**state migration (6.1 자동, SQLite 통합)**: plugin install index + 500 plugin-state sidecar + task registry/delivery/flow rows + telegram update-offset/sent-message/dispatch-dedupe 전부 → shared SQLite, legacy 는 `.migrated` 로 archive(데이터 손실 없음). 1건(`telegram.bot-info-cache/bbot`)은 shared state 에 6 rows 이미 존재해 sidecar in-place 유지 — harmless WARN.

**per-agent stale OAuth shadow 정리**: `doctor --fix` 2회차가 bbot/gemini 등 per-agent 복사본 5건을 `Removed stale OAuth auth profile shadow … inherits main auth` 로 제거 — oracle `~/.claude` 공유 mount 패턴(아래 "운영 결정 이력" 2026-05-31 항목과 동일 메커니즘, 6.1에서도 재확인). 제거 후 bbot 재호출 GREEN.

**SecretRefs advisory (6.1 신규) = oracle 비해당**: secret(telegram/openai/openrouter) 전부 `.env` 경유라 `openclaw.json` 에 평문 없음 → advisory 미발생. 그 host-native 레퍼런스는 mattermost 토큰이 평문이라 `plaintext secret-bearing config → SecretRefs` advisory 가 떴던 것(`openclaw secrets configure` 권고, action 아님). mattermost 컨테이너 주소 churn(그 레퍼런스 고유) 도 oracle 비해당.

**tokenjuice/Copilot externalize**: 6.1이 official npm plugin 으로 분리. 우리 미설치라 무관 — 설치해도 `agentToolResultMiddleware` 가 bundled-only 게이트(registry origin≠bundled 거부)라 거부됨(그 레퍼런스가 시도→롤백으로 검증).

**검증**: `OpenClaw 2026.6.1`, ready 4.9s, 13 plugins, healthy. doctor **Errors 0 / Missing requirements 0**. 라이브 headless(`openclaw agent --agent <id> --json`, `--deliver` 없이): glg `winner=openai/gpt-5.4 fallbackUsed=false runner=embedded`(실 한국어 응답), gpt `openai/gpt-5.5`, main+bbot `claude-cli/claude-opus-4-8 runner=cli`, mini `claude-cli/claude-sonnet-4-6 runner=cli`. gemini(ACP route, 빈응답 미해결, 삭제 예정)는 회귀 대상 아님 — skip. WARN 분류: non-loopback bind(harmless 기존)·discord 미설치(harmless)·Personal Codex CLI assets isolated-homes(harmless info). 롤백: Dockerfile FROM 5.28 환원(주석 보존) + rebuild·recreate.

### 2026.5.28 (2026-05-31, GREEN)

Docker rebuild: `~/openclaw/Dockerfile` `FROM ...:2026.5.27 → :2026.5.28` + `docker compose build --pull && up -d --force-recreate`. codex plugin은 stock(번들)이라 base bump와 함께 자동 5.28. 디스크 제약 대비 dangling prune 선행(3.38GB 회수, `/` 82%).

5.28 핵심: **Claude Opus 4.8 정식 카탈로그**(`anthropic/claude-opus-4-8`, default+alias:opus) — 05-29 승급 때의 legacy `claude-cli/*` prefix가 비로소 canonical `anthropic/* + agentRuntime claude-cli`로 정착하는 전제 / doctor가 non-canonical `api_key` auth profile을 canonical로 재작성 + **per-agent auth health 라벨**(stale OAuth shadow 진단) / Codex model migration 시 explicit agentRuntime pin 보존 / Claude CLI transcript probe retry · live tool progress watchdog. Breaking(우리 비해당): Haiku 4.5→Sonnet 자동 migrate 중단, workspace dotenv provider credential 무시.

**Breaking 함정 (crash loop 발생)**: 5.28이 `agents.defaults.agentRuntime`(defaults 직속 top-level 키)를 **Unrecognized key로 거부** → recreate 직후 게이트웨이 `Invalid config / Gateway failed to start` crash loop(봇 다운). 원인은 정공법 편집이 아니라 5.27이 받던 기존 defaults 형태. 해소: defaults 직속 `agentRuntime` 제거(우리 claude 모델은 이미 model-scoped `agentRuntime: claude-cli`를 가져 무해 — 오히려 pi-shell-acp/deepseek가 default runtime을 잘못 상속하던 latent bug 제거). 재현 시 업그레이드 직후 `openclaw doctor`로 정확한 invalid 필드 확인 후 surgical 제거 → restart. (NEXT §6 "업그레이드 직후 doctor --fix 의무"의 구체 사례.)

검증: `OpenClaw 2026.5.28`, ready 4.6s, 13 plugins, healthy. 라이브 headless(`openclaw agent --agent <id> --json`, `--deliver` 없이): main `winner=claude-cli/claude-opus-4-8 fallbackUsed=false runner=cli`, bbot 동일(opus-4-8), mini `claude-cli/claude-sonnet-4-6`. doctor Errors 0 / Missing requirements 0. 롤백: Dockerfile FROM 5.27 환원(주석 보존) + rebuild·recreate.

### 2026.5.27 (2026-05-29, GREEN)

별도 host-native(비-Docker) 레퍼런스 배포가 먼저 5.27 검증 완료한 것을 reference로 oracle(Docker) 적용. Docker 절차는 `~/openclaw/Dockerfile` `FROM ...:2026.5.22 → :2026.5.27` + `docker compose build --pull && up -d --force-recreate` 한 번. **codex plugin은 `stock:codex/index.js`(베이스 이미지 번들)라 base bump와 함께 자동 5.27** — host-native 레퍼런스의 별도 `@openclaw/codex` 버전 정합 함정 비해당.

5.27 핵심: Codex OAuth compaction을 OpenAI-Codex 경로로 라우팅(host-native 레퍼런스가 맞은 `No_API_key_found_for_provider_openai during compaction` 수정 — oracle glg/gpt/subagents/active-memory recall lane 영향) / Codex runtime model 선해결 / app-server client 생존성 / gateway hot path cache / **신규 strict 검증**(gateway timeout·model limit·directory limit·message option·webhook의 loose·malformed numeric 거부 — 우리 config 스캔 string-numeric 0건, 통과) / memory embedding provider registration deprecated(compat, 기능 영향 없음).

검증: `OpenClaw 2026.5.27`, codex plugin 2026.5.27, ready 5.4s, 12 plugins, healthy. 라이브: main `winner=claude-cli/claude-opus-4-7 fallbackUsed=false`("hi"), glg `winner=openai-codex/gpt-5.4 fallbackUsed=false`("안녕", compaction/API-key 에러 0 → **OAuth 재인증 불필요**). memorySearch 308 chunks(4096d)·의미검색 score 정상. telegram 6봇 isolated polling 기동. 유일 WARN = `plugins.entries.discord` 미설치(harmless, 기존 잔재). 롤백: Dockerfile FROM 5.22 환원(주석 보존) + rebuild·recreate.

5.27 후에도 **bbot/gemini(pi-shell-acp ACP 경로)는 빈 응답** — child 정상 spawn/exit(code=0) + context budget(1M) 계산까지 OpenClaw 메커니즘은 정상인데 claude가 0 토큰 반환. ANTHROPIC_API_KEY UNSET(OAuth Max 경로 정상)이라, 이는 5.27 탓이 아니라 2026-05-26 기록된 기존 이슈 — pi-shell-acp가 same Claude SDK를 wrap → Anthropic third-party harness 식별 → extra usage 풀 강제 → 빈 응답. (→ bbot은 같은 날 claude-cli native로 전환, 아래 "운영 결정" 참조.)

### 2026.5.22 (hop, `8a2f8ef` stamp)

claude-cli provider가 raw `@anthropic-ai/sdk@0.97.1`(API client만)로 슬림화 — `claude` binary 별도 install 필요(`npm i -g @anthropic-ai/claude-code` Dockerfile RUN). 5.20까지는 `@anthropic-ai/claude-agent-sdk` v0.3.143(SDK + 번들 binary) 자동 install이었음. **EPIPE 함정**: 5.22 image는 `claude` binary 안 들고 옴 → `command:"claude"`가 PATH에서 못 찾으면 child 4ms 만에 exit → parent stdin EPIPE → "⚠️ Agent failed before reply". Dockerfile에 명시 필요. (상세 incident: [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md))

### 2026.5.12 (2026-05-15)

codex provider 외부화 + model ID 정규화 + OAuth profile 암호화 + plugins.allow 명시 — 정공법 4종(아래 "운영 결정 이력") 모두 적용. ready 8.8s, 10 plugins(5.7의 9 + codex), 6봇 polling 정상 기동. Telegram isolated polling 6 spool dir로 분리(`/home/node/.openclaw/telegram/ingress-spool-{default,glg,gpt,gemini,mini,bbot}`) — 5.12 신규 "isolated polling, durable local spooling". memory streaming RSS 252→27 MiB. memorySearch(`qwen3-embedding-8b` via OpenRouter, 4096d) 한글 query 정상 매칭 검증.

**Trip-up**: 첫 boot 후 default 봇 `getMe` fetch-timeout 1건 → isolated polling cycle stuck → restart로 해소. 5.12 isolated polling은 일시적 timeout에 polling thread를 죽일 수 있어 boot 직후 fetch-timeout 발생 시 즉시 restart 필요(per-account isolated restart는 CLI 옵션 없음).

### 2026.5.7 (2026-05-08 두 번째)

Codex OAuth 라우트 보존(5.5 doctor rewrite 버그는 5.6에서 revert). `agent model: openai-codex/gpt-5.4` 그대로. ready 5.7s, 6 텔레그램 봇 정상 기동.

### 2026.5.2 baseline (2026-05-08)

ACPX externalize(`@openclaw/acpx` beta), 우리는 disabled. active-memory disabled. 6 agents 임베딩 baseline: 총 2540 chunks(1234 memory + 1306 sessions).

---

## 운영 결정 이력

### OpenClaw 기본 모델 gpt-6.1-sol, agy·acpx 원복 (2026-11-16)

gemini를 agy(Antigravity 구독)로 살리려는 #17 시도가 Telegram DM-topic 바인딩 결함에서 멈췄다. `/acp spawn --bind here`는 `<chat>:topic:<thread>`로 저장하는데 개인 봇 DM의 inbound는 scope `dm`을 bare chat id로 계산해, status는 ACP를 보이는데 일반 턴은 네이티브 모델로 갔다. GLG는 "정확히 되는 길로 해야돼 — 안되면 뭔가 만들지 않도록하자"로 원복을 정했다. 원복하면서 GLG가 gemini 보존 모델과 전체 기본·subagents·catch-all을 `openai/gpt-6.1-sol` 하나로 모았다(terra·glm은 더 안 씀). 그 전 ORACLE.md에 남아 있던 2026-08-04 시점 분기(ORACLE에서 이관):

- main: Anthropic Max via canonical `anthropic/claude-opus-5` + `agentRuntime claude-cli` (Claude Code CLI spawn, `default_claude_max_20x` rate tier)
- glg / mini / bbot: 같은 Anthropic Max claude-cli 경로 (glg=`claude-sonnet-5`, mini=`claude-sonnet-5`, bbot=`claude-fable-5-2`)
- gpt: Codex OAuth ($100 plan) — `openai/gpt-6.1-sol` (2026-10-03, 9.8)
- gemini: 네이티브 `google-gemini-cli` provider OAuth (Pro 쿼터, API 아님 — `google/` api-key와 별개 provider). 2026-06-10 ACP→네이티브 전환

### bbot memento — cron 유지, 3h → 6h (2026-11-14·15)

**bbot 결정(11-14, GLG·B 호스트 좌석 합의 — cron 유지):** 메멘토(매 비트 fresh)를 유지한다. 3h 주기는 프롬프트 캐시 TTL보다 길어 연속 세션이 순비용이다(B 측정: fresh 바닥 ≈77K cache-write). 연속성은 세션이 아니라 **부르는 길**로 준다: 순서 정본은 깨움 파일 `workspace-bbot/scripts/heartbeat-wake-message.md`, 흔적은 `memory/<날>.json`·`scripts/trail`·aionsclubs `bricks/index.jsonld`. **표준 heartbeat로 옮기지 않는다** — 페어 검수(20261114T155300-dadd32, v2026.11.3 소스)에서 heartbeat는 분 단위 닻이 없고(bbot :41:42 고정), 같은 agent가 바쁘면(GLG↔bbot DM 중) 비트를 skip하며, 기본 prompt가 NO_REPLY를 지시하고, 24h 동일문 중복 억제가 붙는다. B의 `beat-census`·`harvest-sessions`는 세션 키가 아니라 opener의 cron id 문자열로 비트를 찾으므로 heartbeat 전환 시 깨진다. cron도 11.3 공식 automation이다. 15:46 cron `e94ed49d` payload를 깨움 파일 `6922e75`(sha256 `414c3b75…`)에 동기화했다(바뀐 경로는 message만, 영수증 `~/openclaw/backups/swap-10.9-cc322-20261113/`). **진행:** 16:4x GLG 직접 승인으로 cron `--message`를 B의 3줄 포인터(311 B)로 교체했다(바뀐 경로는 message만, 롤백용 `cron-memento.pre-pointer-20261114.json`). 19:26 첫 포인터 비트: ok 113.5s·fable-5-2·delivered, B transcript 판독상 첫 호출이 깨움 파일 읽기였고 여섯 순서·형제들의 판·memory 커밋까지 돌았으며 끝말 한 통이라 되돌리지 않았다. **6h 전환(11-15 07:47, GLG 직접 승인·B 합의; B 스크립트 정렬 workspace-bbot `9694af1` — census 슬롯 07:47 경계로 3h 격자/시계 시각 분할, inbox·house-board 6h):** cron `30 2,8,14,20 * * *` Asia/Seoul `--exact`, id 유지, 마지막 3h 비트 07:27·첫 6h 비트 08:30([automations](docs/openclaw-automations.md)). **남은 관측:** 08:30 첫 6h 비트 ok/delivered, 11-16 02:30 첫 6h day-close. 승격 관문(깨움 파일 마지막 커밋 표시·「GLG가 있는 턴에서만 고친다」)은 B가 넣었다. 다른 봇 깨우기는 봇별로 따로 잰다(entwurf #160 이후). heartbeat 함정은 [gotchas 11.3 절](docs/openclaw-gotchas.md).

### Emacs 30.2 → 31.1, unstable 예외 세 번째 (2026-09-02)

Emacs 31.1이 릴리스되고 Doom의 권장 버전이 31로 올라갔다. 26.05에는 **`emacs31` attr 자체가 없다**
(26.05 attrNames는 `emacs30*`뿐) — 그래서 tdlib/zmx에 이어 **오버레이 예외 세 번째**로 emacs를 unstable에서
끌어온다. 현재 lock된 `nixpkgs-unstable`(`ac6b216`)이 이미 31.1을 갖고 있어 flake update 없이 잡혔고,
cache.nixos.org에 x86 gtk3/nox·aarch64 nox가 전부 있어 로컬 빌드가 0이다.

**바꾼 것은 이름 두 개뿐**: `emacs-gtk = unstable.emacs31-gtk3`, `emacs-nox = unstable.emacs31-nox`.
`pkgs.emacs`는 일부러 두었다 — `pkgs.mu`의 빌드 입력이라 전역 override하면 mu가 로컬 재빌드된다.
elisp 세트도 26.05를 그대로 쓴다(HM이 `pkgs.emacsPackagesFor`를 부르므로 자동). unstable epkgs를 끌어오면
mu4e가 1.14.3이 되어 26.05 `mu`(1.12.13)와 어긋난다 — 그 조합이 실제로 빌드되는 것까지 확인하고 골랐다
(`emacs-gtk3-with-packages-31.1` → `GNU Emacs 31.1`, vterm/mu4e 로드 확인).

**thinkpad switch GREEN**: 받아온 경로는 `emacs-nox-31.1` 하나(99 MiB), 나머지 44개는 system/HM glue, mu
재빌드 없음. 곁다리로 `pkgs.emacs`를 emacsclient 하나 때문에 붙들고 있던 i3 scratchpad를
`programs.emacs.finalPackage`로 옮겨 **세 번째 emacs 클로저(1.0 GiB)를 없앴다**. 안 쓰는 vterm/mu4e와
메일 도구(mu/isync/offlineimap)는 주석 처리 — doom 쪽에서 이미 꺼져 있어(`init.el:136/208/210`) nix가
아무도 require하지 않는 걸 실어 나르고 있었다.

**전환 직후 걸린 것 하나**: `ep`(pi 데몬 TTY)가 `Face inheritance results in inheritance cycle:
gnus-group-news-low`로 죽었다. nix가 아니라 **Emacs 31이 새로 넣은 face 순환 검사**다 —
`strings emacs-31.1`엔 그 문자열이 있고 `emacs-30.2`엔 없다. doom-themes가 `gnus-group-news-low-empty`를
`gnus-group-news-low`에 상속시켰는데, 후자의 spec이 display-conditional이라 프레임 생성 중 어떤 clause에도
안 맞으면 Gnus 자체 defface(`:inherit gnus-group-news-low-empty`)로 폴백해 고리가 닫힌다. upstream이
`d114523`(2026-08-21)로 이미 고쳐둔 버그였고, 우리 포크 **체크아웃**만 3월(`b48cc73`)에 멈춰 있었다.
포크 `ko` 브랜치는 당일 upstream 머지로 정렬됐다. 교훈은 NEXT.md에 남겼다 — doom이 로드하는 것은
`~/repos/gh/<pkg>`가 아니라 `~/doomemacs/.local/straight/repos/`의 별개 클론이다.

oracle/nuc/laptop은 각자 rebuild할 때 따라온다(후속은 NEXT.md).

### `acp-zombie-reaper` 은퇴 (2026-09-01)

2026-04-18 acpx 0.5.3 누수(upstream PR #245) 대응으로 호스트에 손설치했던 user timer를 **은퇴**시켰다.
보호 대상은 2026-06-10 ACP 제거로 이미 사라졌고, 8.1 이미지에는 acpx가 아예 설치돼 있지 않다(dangling 심링크만 잔존).
PR #245도 머지되지 않고 2026-04-21 CLOSED — 스크립트 주석의 "still OPEN"은 화석이었다.

4월 누수기(reap 58건, 한 tick에 3~5개) 이후 잡힌 17건은 **전부 단발 오폭**이었다. Phase 1이 argv 부분문자열로
`claude-agent-acp`를 고르는 탓에, 그 문자열이 프롬프트에 들어간 **평범한 Claude Code 세션**까지 15분마다
SIGTERM 대상이 됐다. entwurf 이슈 #72("ACP child가 tool-loop 중간에 죽는다", 8개월 미해결)의 진짜 원인이
이것이었고, 그 판에서 역추적돼 이 호스트로 돌아왔다.

- 조치: `systemctl --user disable --now acp-zombie-reaper.timer`. 스크립트·유닛 파일은 화석으로 보존.
- 셋 다 repo 밖 손설치라 oracle 전용 — nuc/laptop/thinkpad에는 존재하지 않는다.
- 함정의 전문·실측·재발 방지 원칙은 [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md) §활성 최상단.

### gemini 챗봇 → GitHub Copilot (2026-08-27)

GLG 결정: Google Gemini 구독 안 함. gemini-cli는 deprecated라 응용하지 않음. Copilot이 제미나이 서빙 레일.

- 모델: `github-copilot/gemini-3.7-flash`. 플러그인 stock `@openclaw/github-copilot` 재활성, `plugins.allow` 14개(github-copilot 복귀). 새 GitHub device-code 로그인(8/16 제거 때 샌 토큰 재사용 금지).
- 격리 probe: `winnerModel=gemini-3.7-flash fallbackUsed=false` 후 primary 승격. 텔레그램 DM `/model` 정렬까지 한 쌍.
- catch-all 1번 `openai/gpt-5.6-terra` 유지. `google/` api-key·`google-gemini-cli/` 챗 경로 금지 유지. `doctor --fix` 금지 유지.
- 8/16 "Copilot 전면 제거" 결정을 이 날짜로 뒤집음. 이력은 아래 항목에 보존.

### github-copilot 전면 제거 (2026-08-16)

GLG 결정("이제 안 쓴다"). Premium 쿼터도 0% 소진 상태였고, `github-copilot` 프로필은 2026-04-22 routing에서 gemini가 `github-copilot/gemini-3.1-pro-preview`로 돌던 시절의 잔재였다(gemini는 2026-06-10 네이티브 `google-gemini-cli`로 이관 — 아래 항목). 그 뒤로 서빙 경로 0인 채 토큰만 남아 있었다.

- **제거 범위 네 층**: 라이브 config 3곳(`auth.profiles."github-copilot:github"` / `plugins.entries.github-copilot` / `plugins.allow` 14→13개) → auth sqlite 3곳(`auth_profile_store.primary.profiles` / `auth_profile_state.primary.lastGood` / `usageStats`) → 호스트 `~/.copilot/`(Copilot CLI 흔적, 파일 5개). 백업 `openclaw.json.bak-copilot-purge-20260816T102602` + `backups/openclaw-agent.sqlite.bak-copilot-purge-20260816T102602`.
- **🔴 함정 — `config unset`은 자격증명을 안 지운다.** config의 `auth.profiles`는 *선언*이고 토큰 실물은 `agents/main/agent/openclaw-agent.sqlite`에 산다. unset + gateway restart를 마친 뒤에도 `models status`가 `github-copilot … token:ghu_…`를 그대로 출력했다 — CLI에 프로필 삭제 명령이 없어(`models auth`는 add/list/login/order/paste-*/setup-token뿐) **sqlite를 직접 손봐야 완결된다**. gateway stop → JSON 편집 → start 순서로 처리. copilot 한정 얘기가 아니라 **모든 provider 은퇴에 해당하는 절차**다.
- **검증**: gateway healthy, `models auth list` 3개(anthropic/openai/google-gemini-cli)만, `models status`에 copilot 문자열 0, 텔레그램 6채널 전부 `works`, 모델 카탈로그 11개 불변, gemini `google-gemini-cli/` prefix 유지.
- **문서는 이력을 남겼다**: 현재-상태 서술(ORACLE.md 과금 경로·env 표)만 갱신하고 change history(이 항목, CHANGELOG, `docker/openclaw/Dockerfile` 업글 로그, `docker/openclaw/README.md`의 2026-04-22 routing 표, `openclaw.json.reference` 2026.4.8 스냅샷)는 보존했다. 지우면 gemini 경로 이동사가 사라진다.
- **잔여 부채**: 제거 과정에서 토큰 2종(`ghu_…` provider token, `gho_…` CLI OAuth)이 에이전트 세션 트랜스크립트에 평문 노출 → GitHub 쪽 revoke 필요(NEXT.md).

### bbot fable-5 재승격 + mini sonnet-5 승격 (2026-07-12)

6.11 라이브에서 **bbot `opus-4-8` → `claude-fable-5`**, **mini `sonnet-4-6` → `claude-sonnet-5`** 승격. 둘 다 claude-cli 구독 동적 해결(재빌드 불필요), primary 경로 서빙 검증 `fallbackUsed=false`.

- **fable-5 서빙 재개**: 2026-06-13엔 Fable 5가 구독/CLI에서 서빙 실패(auto-fallback deepseek 정체성 훼손)로 opus-4-8 환원했으나, upstream v2026.6.6 adaptive-thinking 어댑터 fix([issue #91805](https://github.com/openclaw/openclaw/issues/91805) / [PR #91882](https://github.com/openclaw/openclaw/pull/91882)) + 현재 6.11에서 서빙 재개 확인(claude-cli, thinking=high 강제, Opus 4.8 안전 폴백).
- **안전 승격 절차**: primary=opus 유지한 채 `agent --agent bbot --model anthropic/claude-fable-5`를 isolated session·no-deliver로 돌려 `winnerModel=claude-fable-5 fallbackUsed=false success` 확인 → 그 뒤에만 primary=fable로 promote. 정체성 훼손을 실사용자에 노출하지 않는 gate.
- **오버라이드 게이트 재확인**: `--model` override 허용 = `agents.defaults.models` 글로벌 카탈로그(per-agent `models`는 runtime 바인딩 전용). fable을 defaults.models 끝(catch-all #1=gpt-5.5 불변)에 등록해 probe 개방 + `/model fable` 전 봇 개방 — 2026-05-26 "override allow-list가 primary 기준" 함정과 정합.
- **6.11 hot-reload 부분성**: `config set`이 agents.list를 파일에 hot-reload하나 gateway serving/override-allowlist 인메모리는 restart라야 rebuild. idle 확인 후 `docker compose restart`.

### gemini 네이티브 부활 + ACP 완전 제거 (2026-06-10)

gemini는 그간 **유일한 ACP 잔존 봇**으로 `pi-shell-acp/gemini-3.1-pro-preview`(외부 gemini CLI를 ACP child로 spawn)에 의존했고, child ~2s 무출력 exit(빈응답, [pi-shell-acp #27](https://github.com/junghan0611/pi-shell-acp/issues/27)) 미해결로 "삭제 후보"였다. 6.5 업그레이드 조사 중 **OpenClaw 네이티브 `google` provider(stock 익스텐션, enabled)** + **`google-gemini-cli` OAuth**가 이 박스에 이미 깔려 있음을 확인 → ACP 우회 없이 정공법 부활.

- **API 아닌 Pro 쿼터 — provider prefix가 과금 경로를 가른다**: `google`(api-key, env `GEMINI_API_KEY`)와 `google-gemini-cli`(OAuth 구독, `usage: Pro 100% left · Flash 100% left`)는 **별개 provider**. 모델 ID prefix가 결정 — `google/gemini-…`=api-key, **`google-gemini-cli/gemini-…`=OAuth**. Pro 쿼터를 쓰려면 모델을 `google-gemini-cli/gemini-3.1-pro-preview`로 둔다. `GEMINI_API_KEY`는 어떤 챗 모델도 안 가리키고 이미지(나노바나나) 전용.
- **함정 (frequently-breaks 사례, 2026-06-10 실착)**: 처음엔 `google/gemini-3.1-pro-preview` + `auth.order.google=["google-gemini-cli:…"]` 핀으로 OAuth를 강제하려 했으나 **안 먹었다** — `auth.order`는 *같은 provider 내* 프로필 순서지 cross-provider 선택이 아니다(`google`≠`google-gemini-cli`). 헤드리스 `openclaw agent --json` 테스트는 `provider=google-gemini-cli`로 보였는데, 그 순간 OpenClaw가 config에 **transient `agentRuntime.id=google-gemini-cli`** 를 끼워넣은 상태였고, 이후 restart 사이클에서 그게 빠지자 텔레그램 `/status`가 **`🔑 api-key (env: GEMINI_API_KEY)`** 로 드러났다. **교훈: hot-reload가 config를 계속 다시 쓰므로 헤드리스 1회 관측 ≠ 안정 런타임 — `/status`의 `🔑` auth 라인이 진실.** 해소: 모델 prefix `google-gemini-cli/`로 변경 + `auth.order.google` 제거 → `/status` `🔑 oauth`. 추가로 `defaults.models`에 OpenClaw가 자동 파생한 `google/gemini-…`(api-key prefix + OAuth runtime 혼합) 잔재도 `google-gemini-cli/`로 정정, config 전수검사로 `google/` 0 확인. `GEMINI_API_KEY`의 이미지 경로 영향은 여전히 미재검증([NEXT.md §1](NEXT.md)).
- **밑단 creds**: `~/.gemini`가 이미 `active: gtgkjh@gmail.com`(Pro, `antigravity-cli/` 동거). OpenClaw 프로필만 옛 junghanacs(stale)라 **공식 `openclaw models auth login --provider google-gemini-cli`(TTY 인터랙티브)** 로 gtgkjh 동기화. `--device-code`는 이 provider에 없는 메서드라 실패(`Unknown auth method`) → 인터랙티브 메서드 메뉴에서 `sync`(기존 `~/.gemini` creds import, 브라우저 불필요) 선택이 정답.
- **에이전트 canonical 전환**: `model.primary=google-gemini-cli/gemini-3.1-pro-preview`, `fallbacks:[]`(안 되면 안 씀 — 정공법 원칙), agentRuntime 없음(provider prefix가 runner=cli 바인딩). 라이브 검증: `provider=google-gemini-cli model=gemini-3.1-pro-preview fallbackUsed=false stopReason=completed refusal=false` + 실 한국어 응답 + `/status` `🔑 oauth`(옛 ACP 빈응답·api-key 둘 다 탈출).
- **pi-shell-acp 제거**: 사용처 0 → `plugins.entries.pi-shell-acp.enabled=false`(런타임 14 plugins에서 빠지고 `google` 자리잡음) + main의 죽은 `pi-shell-acp/*` picker 3개 제거. **함정: 엔트리를 *삭제*하면 기본 로드로 복귀**(2026-06-10 확인) → acpx처럼 엔트리 present + `enabled:false` 유지가 정답. doctor Errors 0.
- **forward 리스크**: gemini-cli는 Antigravity(agy)로 통합 예정. 그땐 OpenClaw 업스트림(`antigravity`/agy provider)을 따라 프로필만 마이그레이션 — 손으로 creds 복사하는 우회가 아니라 공식 provider 추적. `~/.gemini/antigravity-cli/` 이미 존재로 계정 entitlement 준비됨.

### gemini agy 이관 드리프트 실측 + glg 5.5 재승격 (2026-06-13)

6.6 업그레이드 중 위 "forward 리스크"가 **드리프트로 현실화**. 이 항목은 *흔들림을 사안으로 고정*하는 닻 — gemini 설정이 또 바뀌어 보일 때 "버그"가 아니라 "agy 이관 사안"으로 인지하기 위한 좌표.

- **doctor가 gemini를 금지경로로 자동 재작성 (실측)**: `doctor --fix`(6.6)가 `model.primary`를 `google-gemini-cli/gemini-3.1-pro-preview` → `google/gemini-3.1-pro-preview`로, `models` 맵에 `google/gemini-3.1-pro-preview { agentRuntime.id: google-gemini-cli }`를 추가. `google/`는 api-key(나노바나나 이미지 전용) provider라 **금지경로**. agent list는 google/를 가리키는데 카탈로그/probe엔 깨끗이 안 잡히는 **모호 상태** → 되돌림(`config set primary google-gemini-cli/…` + `config unset 'agents.list.<idx>.models["google/…"]'` + restart). 라이브 `google-gemini-cli/` 복원 확인.
- **운영 원칙 (ORACLE.md per-agent auth 함정에 박음)**: ① 업글/`doctor --fix` 후 `agents list`로 gemini prefix 재확인, `google/`면 되돌림. ② **이건 한시적 방어** — 자꾸 바뀐다고 당황 말 것, "agy 이관 사안"으로 인지·검토. ③ agy 이관 공식화(gemini-cli 완전 deprecate) 시 `google-gemini-cli/` 전제 전체를 한 번에 재작성 — 그때가 진짜 이사. 그 전까지 OAuth(`google-gemini-cli/`)가 기준선.
- **별건 — OAuth 스코프-403**: 이번 세션에서 gemini 무응답의 직접 원인은 드리프트가 아니라 `gtgkjh@gmail.com` OAuth 프로필의 `insufficient authentication scopes [403]`(토큰 만료 아님). fix는 device-code 재로그인(`models auth login --agent main --provider google-gemini-cli --device-code --force`, headless라 GLG 수동) — 노트북 작업으로 이월.
- **glg 가족봇 5.4 → 5.5 재승격**: 2026-06-10 강등(cross-DM 판단 과잉 억제·비용 1/2)의 되돌림. **cross-DM 가드(원문-only 전달 규칙) 완료로 강등 사유 해소** → 가족 실무 답변 품질 우선. `config set agents.list.<glg>.model.primary openai/gpt-5.5` + restart. 기본값 변경은 **신규 세션부터** — 세션은 telegram user-id 단위로 분리되고 각 세션이 저장된 model을 유지하므로, 진행 중 DM(예: 아내 세션)은 `/model` 또는 세션 리셋 전까지 5.4 유지(영향 격리 확인).

### Opus 4.8 canonical 정공법 + per-agent auth inherit (2026-05-31)

05-29의 `claude-cli/<id>` prefix는 4.8 공식 카탈로그 지원 전의 legacy 표기였다. 5.28이 `anthropic/claude-opus-4-8`를 정식 Anthropic 카탈로그 모델로 추가하면서 **canonical 정공법으로 전환**:

- **canonical 형태**: `anthropic/claude-opus-4-8` + `agentRuntime: { id: "claude-cli" }`. provider prefix(`anthropic/`)는 카탈로그 식별자일 뿐 **과금 경로가 아니다** — 과금은 runtime이 결정한다(`claude-cli`=구독 `claude -p`). main/bbot=opus-4-8, mini=sonnet-4-6. 전환 대상은 3봇뿐인데, **oracle은 `subagents.model`이 `openai/gpt-5.4`(Codex)**라 subagent엔 claude auth가 불필요(별도 host-native 레퍼런스는 subagent가 claude sonnet이라 claude 직접 안 쓰는 보조 봇까지 login 필요했던 것과 갈리는 자리).
- **레거시 정리(헷갈림 제거)**: config 전체에서 `claude-cli/*` prefix 0, `opus-4-7`·`opus-4-6` 0(defaults.models 포함, opus는 4.8만), ACP-route `pi-shell-acp/claude-*` picker 엔트리 제거(第3자 harness 과금 풀 → Claude 경로 이중화 해소), legacy `anthropic:default`(token) 프로필 제거(top-level + per-agent bbot/mini). gemini/codex용 `pi-shell-acp/gpt-*`·`gemini`는 유지(gemini 거취 별건).
- **auth는 공식 플로우만**: `openclaw models auth --agent <id> login --provider anthropic --method cli`(TTY, GLG 수동). paste-token·auth-profiles.json 수기편집·`--set-default` 트릭 안 씀.
- **per-agent auth 분기 — host-native 레퍼런스와 정반대 결론**: GLG가 bbot/mini에 login해 per-agent `anthropic:claude-cli` 프로필을 만들었으나, **oracle은 Docker라 `~/.claude`가 전 봇 공유 mount** → main 프로필만 갱신되고 bbot/mini의 login-시점 복사본은 frozen → 5.28 doctor가 **stale OAuth shadow**로 진단. `openclaw doctor --fix`가 이를 제거하고 **main의 갱신되는 auth를 inherit**시킴. 제거 후 재호출에서 bbot/mini 여전히 GREEN(claude-cli/opus-4-8·sonnet-4-6). → 별도 host-native 레퍼런스의 "봇 수만큼 login 유지"는 **공유 mount가 없는 host-native 전제**라 oracle엔 그대로 적용 안 됨. login 단계 자체는 필요(top-level `anthropic:claude-cli` + `order.anthropic` 등록 = 정공법 기반)했고, doctor가 per-agent 복사본만 정리한 것.
- **검증**: doctor Errors 0 / Missing 0, "Headless Claude auth: OK (oauth)", auth profile `anthropic:claude-cli (provider claude-cli)`. 3봇 라이브 GREEN.
- **부수 발견(별건)**: doctor가 `google-gemini-cli` per-agent 프로필(glg/gpt/gemini/bbot/mini)도 같은 stale shadow로 플래그 — 기존 cruft, claude 아님, gemini 삭제 예정이라 거취 결정 때 정리(NEXT §1).
- **과금 변화 예고**(모델 표기 무관, `claude -p` 경로 공통): ~2026-06-15부터 구독 plan 한도 차감 → 월 Agent SDK 크레딧 소진 후 standard API rate. pi-shell-acp ACP 경로도 동일 크레딧 대상.

### claude-cli native 전환 + opus 4.8 (2026-05-26 ~ 05-29)

OpenClaw native first-class Claude path. Codex와 짝.

**결제 분리의 핵심**: pi-shell-acp가 같은 Claude SDK를 wrap하면 Anthropic이 **third-party harness로 식별** → extra usage 풀로 강제(2026-05-26 pi 테스트: `400 You're out of extra usage`). OpenClaw native claude-cli는 same SDK를 direct import → **Pro/Max 한도로 인식**(자기인식 응답: "Anthropic의 공식 CLI 도구인 Claude Code 환경에서 작동 중", `rate_limit_event.isUsingOverage=false` 검증). 같은 SDK라도 import 깊이 한 단계 차이로 결제 풀이 달라진다.

**1M context (2026-05-26 발견)**: Claude Code 환경(`claude-cli` provider)에선 sonnet 4.6 / opus 4.7/4.8 모두 1M context로 잡힘(`/status` "Context: 159k/1.0m"). third-party API 직접 호출 시 200k와 대조. native claude-cli path는 결제 풀 + capability(1M ctx) 둘 다 third-party와 다른 자리.

**claude-cli 전환 방법**: model.primary를 `claude-cli/<id>`로 바꾸고 agent `models` 카탈로그에 `"claude-cli/<id>": {}` 등록하면 끝 — plugins.allow/entries 수동 등록 불필요(코어 내장 runtime alias, 모델 ID 등장만으로 auto-enable). **함정**: `--model claude-cli/...` CLI override는 "not allowed for agent"로 막힘(override allow-list가 primary 기준) — primary로 지정하면 정상.

**invocation 디테일**: 실제 호출은 `claude -p`(`--input-format stream-json --output-format stream-json --session-id <id> [--resume]` + `--permission-prompt-tool stdio` + `--verbose`). 세션 jsonl은 `~/.claude/projects/-<cwd-encoded>/<session-id>.jsonl` — 호스트 `~/.claude/projects/`와 컨테이너 `/home/node/.claude/projects/`가 mount 공유라 호스트 Claude Code 세션과 같은 디렉토리에 섞임(sub-dir 격리). OAuth는 `/home/node/.claude/.credentials.json`의 `claudeAiOauth`(refresh_token 자동 갱신). workspace-aware skills 정상 — claude code SDK가 workspace cwd를 root로 보고 skill discovery.

타임라인:
- **2026-05-26** — main `claude-cli/claude-opus-4-7` + mini `claude-cli/claude-sonnet-4-6` 텔레그램 turn GREEN. workspace-aware skill 호출 정상.
- **2026-05-29** — bbot `pi-shell-acp/claude-opus-4-7` → `claude-cli/claude-opus-4-8` 전환. third-party harness extra-usage 빈응답 탈출, Max 한도 인식. claude ACP 경로 정리 완료(gemini만 ACP 잔존).
- **2026-05-29 (GLG 결정)** — main(default) + bbot opus 4.8 승급, 4.7 폐기. 컨테이너 `claude` 바이너리 2.1.156이 `--help`에 `claude-opus-4-8` 명시 + 라이브 `winner=claude-cli/claude-opus-4-8 fallbackUsed=false`, 봇 자기보고 `claude-opus-4-8` 확인.

### Fallback 정공법 (2026-05-26)

모든 봇 `fallbacks: []` 비움(`agents.defaults.model.fallbacks: []` 포함). 정공법은 **안 되면 안 되는 거 — 응답 막히면 모델 자체를 바꾼다**. Codex sidecar stuck / extra usage 소진 등으로 다른 path로 자동 fallback(quota inflation / 다른 path 소진 연쇄) 차단. 5.12 baseline의 `fallbacks: ["openai/gpt-5.4"]` 명시 정책 폐기.

### verboseDefault 정책 (2026-05-29, full→on 환원)

`agents.defaults.verboseDefault: "on"` 전역. 2026-05-27 `full`로 올렸다가, full은 도구 출력 자체까지 텔레그램에 stream해 응답이 과도하게 길어진다는 운영 판단으로 `on`으로 환원. `on`은 도구 호출 시점/sub-agent trace 안내는 유지하되 raw 도구 stdout 본문은 채널에 붙이지 않는다. 값 변경 후 gateway restart로 확정 적용(`config change detected; evaluating reload (agents.defaults.verboseDefault)` 로그 확인). 봇별 `/verbose full|on|off`로 session-level 토글 가능.

### Streaming 정책 (2026-05-16, 05-26 확장)

pi-shell-acp / claude-cli 라우트 봇 모두 **streaming=off 권장**. partial mode는 editMessageText 사이클이 mid-stream wrong-final 회귀 시점에 본문을 짧은 metadata(active-memory diagnostic 등)로 replace해 답변이 "보였다 사라짐"(2026-05-16 04:01 incident). off는 final 1회 flush라 plugin role/abnormal guard와 합치고 디버그도 쉽다. `channels.telegram.accounts.{default,mini}.streaming.mode: off`. gemini는 turn 검증 중이라 partial 유지.

### Tool-trace inline 해소 (2026-05-16)

`~/.pi/agent/settings.json`의 `piShellAcpProvider.showToolNotifications: true → false` 한 줄로 정착. 이전엔 pi backend가 final assistant text 안에 `[tool:start] Skill / [tool:done] ...` trace를 inline string으로 박았는데(plugin `fa3b8f7` block-type filter는 통과 — 단일 `text` block 내부 inline이라 strip 불가), pi-CLI child가 매 turn spawn 시 settings 새로 읽는 구조라 gateway restart 없이 즉시 적용. workspace-local 새 파일 불필요.

### 5.12 정공법 4종 (2026-05-15)

5.12 업그레이드에서 강제된 4가지 정공법.

**1. model ID 정규화**: `openai-codex/*` provider/model이 deprecate. 새 형식은 `openai/*` + `agentRuntime.id="codex"` marker. model ID는 OpenAI catalog로 통합, OAuth path 라우팅은 별도 marker. 호스트 `codex login` OAuth profile은 그대로 보존(`auth.profiles."openai-codex:junghanacs@gmail.com"` 키 이름 그대로). **재로그인 불필요**. 적용: `openclaw doctor --fix --force --yes --non-interactive`(in-container, 65 paths, atomic). doctor가 놓치는 곳 — per-agent `agents.list[].model` bare string(strict 검증 잡힘, 수동 object 변환), nested plugin config(`plugins.entries.active-memory.config.model`, 수동 patch).

**2. OAuth profile 암호화**: OAuth profile credential을 disk plain JSON 대신 AES 암호화. 암호화 key는 stateDir(`~/.openclaw`) 외부 — XDG `$HOME/.config/openclaw/auth-profile-secret-key`. **Docker 추가 mount 필수**: `./auth-profile-secrets:/home/node/.config/openclaw`. 누락 시 codex harness 등록 실패 → 모든 OAuth 봇 응답 불가. host key file 별도 백업 필요 — 분실 시 모든 OAuth profile 재로그인.

**3. plugins.allow 명시**: codex가 `@openclaw/codex` 별도 plugin으로 외부화. `plugins.allow` 빈 상태면 "non-bundled plugins may auto-load" WARN. 사용 plugin 전체 명시: `["telegram","perplexity","google","anthropic","openai","github-copilot","active-memory","memory-core","deepseek","codex","browser","canvas","device-pair","file-transfer","phone-control","talk-voice"]`. `["codex"]`만 박으면 명시 안 한 bundled(active-memory 등) 모두 disabled되어 봇 polling/응답 깨짐.

**4. fallback chain** (이후 2026-05-26 "Fallback 정공법"으로 폐기): 당시엔 `agents.{defaults,list[]}.model.fallbacks: ["openai/gpt-5.4"]` 명시했으나, 자동 fallback이 quota inflation을 부른다는 판단으로 `fallbacks: []`로 전환.

### 임베딩 baseline 전환 (2026-05-08, 4B → 8B 4096d)

OpenRouter `qwen/qwen3-embedding-4b`(2560d) → `qwen3-embedding-8b`(4096d). 가격 4B $0.02/M → 8B **$0.01/M(절반)**, native dim 2560 → 4096(matryoshka truncate 안 함). 절차: `memorySearch.model` 변경 + `~/openclaw/config/memory/*.sqlite{,-shm,-wal}` 삭제 + restart → schema 자동 4096d 재생성 + **reindex 필수**(4B와 8B 임베딩 공간 직교). 6 agents force reindex: 총 4982 chunks(1234 memory + 3748 sessions), 소요 ~21분, storage 621M → 975M(1.57×). OpenRouter privacy에서 8B endpoint 허용 필요(default 차단 시 "No endpoints available matching your guardrail restrictions").

5.7 baseline(2026-05-08): 6 agents → 총 4981 chunks(+187% sessions vs 5.2) — 5.7 transcript-hygiene이 delivered assistant replies를 disk에 보존, indexing이 full transcript를 봄.

### active-memory 도입·관찰 (2026-05-08 ~ 05-16)

활성화 타임라인: 5.7+8B baseline에서 gpt 단독 24h 관찰(2026-05-08 17:58 KST 시작) → 2026-05-09 12:59 main/glg/mini 추가 → 15:55 mini 제외(가벼운/빠른 turn 용도라 5–10s recall latency·비용 인플레이션 안 어울림) → **2026-05-16 bbot 추가**(Phase 1.8 β 통과 + plugin fa3b8f7 user-role echo final flip 차단 가드 적용 후 ACP path 호환성 확보). recall sub-agent는 `openai/gpt-5.4-mini` lane으로 분리해 메인 lane과 OAuth quota 격리.

24h 관찰 결과(2026-05-08 08:58 ~ 05-09 03:45 UTC, gpt 봇 14 invocation): status ok 4회(28.6%) / empty 10회(71.4%) / timeout 0회. elapsedMs min 5388 / max 13256 / 평균 ~8.3s(13.2s spike 1건은 동시 `event_loop_delay 1678ms` liveness warning과 상관, Oracle ARM 일시 부하). summaryChars(ok) 164/178/203/216 — 220 한도 내, 한국어→영어 요약 정상. 해석: Codex OAuth path는 모델 크기 무관 5–10s latency 본질, `setupGraceTimeoutMs=30000`이 매번 5s timeoutMs 덮어 timeout 0건, strict promptStyle이 false-positive 차단. 현재 운영 config는 [AGENTS.md §3 Active memory](AGENTS.md) 참조.

### Forge 레이어 가동 (2026-05-27)

`forge.junghanacs.com`(Forgejo 15.0.2 LTS, postgres 16-alpine, Caddy + Let's Encrypt) Oracle 가동 + alskdjf work forge. 봇멘트의 코드면 확장. 운영 ownership은 forge-config repo, 이 repo는 `docker/forge/` 인프라만. 검증: 30초 인증서 발급, glg-bot 응답 OK, round-trip sandbox 검증, 함정 3개(`INSTALL_LOCK=false` env / `write:user` scope / 단일 파일 bind mount inode caching) 봇로그 박제. 진행 중 후속은 [NEXT.md §0](NEXT.md).

### Forgejo 15.0.8 LTS 보안 패치 (2026-09-15)

15.0.2 → **15.0.8**로 올렸다. 9월 10일 upstream security release의 템플릿 확장 경로 RCE 및 restricted API token 권한 우회 수정이 포함된다. 배포 전 PostgreSQL dump와 `/data/gitea` archive를 mode 0700 backup directory에 남기고 checksum을 검증했다. `docker/forge/docker-compose.yml`은 floating `:15` 대신 `:15.0.8`로 pin했고, secret을 담는 generated `app.ini` 권한도 0644→0600으로 좁혔다. 배포 뒤 API version·Forge REST CLI·DB row count·Caddy 8개와 외부 2개 URL 세트가 모두 정상, startup WARN/ERROR 0.

---

## 이력 작성 원칙

1. AGENTS.md에 날짜가 박히면 이 파일로 옮길 때다. AGENTS.md는 "지금 어떤 상태인가"만 답한다.
2. NEXT.md의 ✅ 완료 항목이 쌓이면 이 파일로 흘려보낸다.
3. 활성 함정(다음 세션이 또 밟을 것)은 [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md)로, 지나간 버전 사건은 이 파일로.
4. 정보 손실 금지 — 옮기는 것이지 버리는 것이 아니다.
