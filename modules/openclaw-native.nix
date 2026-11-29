# OpenClaw Gateway as a native systemd service — nixos-config#18 (R2 draft).
#
# Off by default. Importing this module changes nothing until
# `services.openclawNative.enable = true` lands in a GLG-approved cutover.
#
# Identity rule: the unit reproduces the compose container's filesystem view 1:1
# (HOME=/home/node, app at /app, same bind destinations). State DB keys, bot
# workspace files and the three state symlinks into /app stay byte-identical, so
# the preserved container can be started again without any path rewrite.
#
# Same app bytes as the image (2026.11.10 + cron-parent hotfix v6). A version change
# is a separate step after native stability (#18 D9).
{ config, lib, pkgs, ... }:

let
	cfg = config.services.openclawNative;

	hostHome = "/home/junghan";
	nodeHome = "/home/node";
	ocRepo = "${hostHome}/repos/gh/openclaw-config";
	stateSrc = "${ocRepo}/config";
	docker = "${config.virtualisation.docker.package}/bin/docker";

	# Runs as root outside the sandbox ("+" prefix): the docker socket is
	# deliberately inaccessible inside the service. Fail-closed throughout.
	preflight = pkgs.writeShellScript "openclaw-native-preflight" ''
		set -u
		refuse() { echo "openclaw-native: refusing to start: $*" >&2; exit 1; }

		# ~/.claude/skills must be a real directory. As a symlink, the claude-skills
		# bind follows it and lands on the agent-config/skills mirror, whose entries
		# then point at themselves (ELOOP for every PATH lookup through them).
		# ORACLE.md "~/.claude/skills footgun"; measured 2026-11-29.
		[ -L ${hostHome}/.claude/skills ] && refuse "${hostHome}/.claude/skills is a symlink (ORACLE.md footgun)"
		[ -f ${cfg.appDir}/openclaw.mjs ] || refuse "app not found at ${cfg.appDir}"

		# Single writer: the container must be absent, or stopped with restart
		# policy "no". An unreachable daemon cannot prove that, so it refuses too.
		out=$(${docker} container ls --all --filter 'name=^/${cfg.containerName}$' --format '{{.State}} {{.ID}}') \
			|| refuse "docker daemon unreachable; cannot prove ${cfg.containerName} is stopped"
		[ -z "$out" ] && exit 0
		set -- $out
		[ "$1" = running ] && refuse "container ${cfg.containerName} is running"
		[ "$1" = restarting ] && refuse "container ${cfg.containerName} is restarting"
		policy=$(${docker} inspect --format '{{.HostConfig.RestartPolicy.Name}}' "$2") \
			|| refuse "cannot read restart policy of ${cfg.containerName}"
		[ "$policy" = no ] || refuse "container ${cfg.containerName} restart policy is '$policy', must be 'no'"
		exit 0
	'';

	# Stand-ins for what the image put in /usr/local/bin.
	compatBin = pkgs.runCommand "openclaw-native-compat-bin" { } ''
		mkdir -p $out/bin
		ln -s /app/openclaw.mjs $out/bin/openclaw
		ln -s ${cfg.nodePackage}/bin/node $out/bin/nodejs
		ln -s ${pkgs.fd}/bin/fd $out/bin/fdfind
		install -m 0755 ${summarizeBot} $out/bin/summarize-bot
		ln -s summarize-bot $out/bin/summarize
		ln -s summarize-bot $out/bin/summarizer
	'';

	# Same policy as the image's summarize-bot (extract only, no nested agent or
	# paid model); only the upstream location differs.
	summarizeBot = pkgs.writeShellScript "summarize-bot" ''
		set -euo pipefail
		upstream=${compatBinUpstream}/bin
		markdown_args=()
		for arg in "$@"; do
			case "$arg" in
				--version|-V|--help|-h)
					exec "$upstream/summarize" "$arg"
					;;
			esac
			case "''${arg,,}" in
				--|--json|--json=*|--model|--model=*|--cli|--cli=*|--config|--config=*|--diarize*|--transcriber*|--identify-speakers*|--speaker-profile*|--remember-speakers*|--video-mode*|--markdown-mode*|--slides*|--fast|--service-tier*|transcriber|slides|serve|daemon|refresh-free|status)
					printf '%s\n' 'OpenClaw summarize is extract-only. Model/CLI/transcription/setup overrides and JSON output are disabled; summarize the extracted source in the current turn.' >&2
					exit 2
					;;
				http://*|https://*) markdown_args=(--markdown-mode readability) ;;
			esac
		done
		wrapper=${hostHome}/repos/gh/agent-config/skills/summarize/scripts/summarize
		if [[ ! -x "$wrapper" ]]; then
			printf '%s\n' 'Subscription-safe summarize wrapper unavailable; refusing extraction.' >&2
			exit 2
		fi
		printf '%s\n' 'OpenClaw summarize: source extraction only (up to 20000 characters); summarize it in the current turn. If truncated, use a browser or a narrower source instead of repeating this command.' >&2
		exec env PATH="$upstream:$PATH" \
			"$wrapper" "$@" --extract "''${markdown_args[@]}" --firecrawl off --max-extract-characters 20000
	'';
	# An exec wrapper, not a symlink: the pnpm shim resolves its package relative
	# to its own directory.
	compatBinUpstream = pkgs.writeShellScriptBin "summarize" ''
		exec ${hostHome}/.local/share/pnpm/bin/summarize "$@"
	'';

	skillBins = map (s: "${hostHome}/.pi/agent/claude-plugin/skills/${s}") [
		"bibcli" "denotecli" "dictcli" "gitcli" "gogcli" "lifetract" "semantic-memory"
	];
in
{
	options.services.openclawNative = {
		enable = lib.mkEnableOption "the native OpenClaw Gateway (nixos-config#18)";

		appDir = lib.mkOption {
			type = lib.types.str;
			default = "/var/lib/openclaw-native/app-2026.11.10";
			description = "Extracted image /app (2026.11.10 + hotfix v6). Bound read-only at /app.";
		};

		nodePackage = lib.mkOption {
			type = lib.types.package;
			default = pkgs.nodejs_24;
			description = "Node for the Gateway. OpenClaw 11.10 refuses SQLite below 3.51.3.";
		};

		containerName = lib.mkOption {
			type = lib.types.str;
			default = "openclaw-gateway";
			description = "The preserved compose container that must stay stopped while this unit runs.";
		};

		bind = lib.mkOption {
			type = lib.types.enum [ "loopback" "lan" ];
			default = "loopback";
			description = "Gateway listener. `lan` is only needed if Caddy keeps reaching it (#18 D6).";
		};

		execIsolation = lib.mkOption {
			type = lib.types.bool;
			default = false;
			description = ''
				Delegate=yes + DelegateSubgroup=gateway, which OpenClaw uses for agent exec
				isolation. Off at first cutover: the container never had it, and the cutover
				changes the runtime only.
			'';
		};
	};

	config = lib.mkIf cfg.enable {
		# Mount point for the app bind; systemd would otherwise create it ad hoc.
		systemd.tmpfiles.rules = [ "d /app 0755 root root -" ];

		systemd.services.openclaw-gateway = {
			description = "OpenClaw Gateway (native, nixos-config#18)";
			after = [ "network-online.target" "docker.service" ];
			wants = [ "network-online.target" ];
			wantedBy = [ "multi-user.target" ];

			# A flake switch must not restart the Gateway mid-turn. Unit changes take
			# effect at the next restart, which happens behind an idle gate.
			restartIfChanged = false;
			# A preflight refusal (container still running, footgun) must not turn
			# Restart=on-failure into an endless 10 s retry loop.
			startLimitIntervalSec = 600;
			startLimitBurst = 3;

			environment = {
				HOME = nodeHome;
				OPENCLAW_STATE_DIR = "${nodeHome}/.openclaw";
				TZ = "Asia/Seoul";
				TZDIR = "/etc/zoneinfo";
				TERM = "xterm-256color";
				NODE_COMPILE_CACHE = "/var/cache/openclaw-native/compile-cache";
				OPENCLAW_NO_RESPAWN = "1";
				OPENCLAW_ALLOW_INSECURE_PRIVATE_WS = "1";
				PI_EMACS_AGENT_SOCKET = "/run/emacs/server";
				ZOTERO_BIB_DIR = "${hostHome}/org/resources/bib";
				ZOTERO_TRANSLATION_SERVER = "http://127.0.0.1:1969";
				# Replaces the compose bind onto /etc/gitconfig.
				GIT_CONFIG_SYSTEM = "${nodeHome}/.openclaw/gitconfig-system";
				PATH = lib.mkForce (lib.concatStringsSep ":" (skillBins ++ [
					"${compatBin}/bin"
					"${cfg.nodePackage}/bin"
					"${hostHome}/.local/bin"
					"/etc/profiles/per-user/junghan/bin"
					"/run/current-system/sw/bin"
				]));
			};

			serviceConfig = {
				Type = "simple";
				User = "junghan";
				Group = "users";
				WorkingDirectory = "/app";
				# Secrets: the same compose .env the container reads (25 keys), plus a
				# private file for non-secret private values (GOG_ACCOUNT).
				# EnvironmentFile does not expand "$VAR"; compose does. Three .env keys
				# use "$OPENROUTER_API_KEY" / "$HOME" and must be literal before cutover
				# (#18, measured 2026-11-29 by per-key hash comparison).
				# The container entrypoint ran `doctor --fix` before every start; the
				# native unit does not (upstream native norm, fixed 11.10 bytes).
				EnvironmentFile = [ "${ocRepo}/.env" "${ocRepo}/native.env" ];
				ExecStartPre = "+${preflight}";
				ExecStart = "${cfg.nodePackage}/bin/node /app/openclaw.mjs gateway --bind ${cfg.bind} --port 18789";
				KillMode = "mixed";
				TimeoutStopSec = 120;
				Restart = "on-failure";
				RestartSec = 10;
				# Matches the container (docker default soft 1024 / hard 524288).
				LimitNOFILE = "1024:524288";
				CacheDirectory = "openclaw-native";

				# Filesystem view: only what the compose file mounted.
				ProtectHome = "tmpfs";
				ProtectSystem = "strict";
				PrivateTmp = true;
				NoNewPrivileges = true;
				BindPaths = [
					"${stateSrc}:${nodeHome}/.openclaw"
					"${ocRepo}/auth-profile-secrets:${nodeHome}/.config/openclaw"
					"${hostHome}/repos/gh:${nodeHome}/repos/gh"
					"${hostHome}/repos/gh"
					"${hostHome}/repos/work:${nodeHome}/repos/work"
					"${hostHome}/repos/work"
					"${hostHome}/repos/3rd:${nodeHome}/repos/3rd"
					"${hostHome}/repos/3rd"
					"${hostHome}/sync/org:${nodeHome}/org"
					"${hostHome}/sync/org:${hostHome}/org"
					"${hostHome}/docker-data/aions:${nodeHome}/docker-data/aions"
					"${hostHome}/.config/gogcli:${nodeHome}/.config/gogcli"
					"${hostHome}/.claude:${nodeHome}/.claude"
					# Resolves through the host ~/.claude/skills symlink exactly as the
					# container mount does (ORACLE.md footgun, measured identical).
					"${stateSrc}/claude-skills:${nodeHome}/.claude/skills"
					"${hostHome}/cookies.txt:${nodeHome}/cookies.txt"
					"${hostHome}/.pi/agent:${nodeHome}/.pi/agent"
					"${hostHome}/.pi/agent"
					"${hostHome}/.codex:${nodeHome}/.codex"
					"${hostHome}/.gemini:${nodeHome}/.gemini"
					# compose also binds repos/gh/self-tracking-data onto itself; it is a
					# plain directory inside repos/gh, so the parent bind already covers it.
				];
				BindReadOnlyPaths = [
					"${cfg.appDir}:/app"
					"${hostHome}/.lifetract:${nodeHome}/.lifetract"
					"${hostHome}/sync/screenshot:${nodeHome}/screenshot"
					"${hostHome}/sync/screenshot:${hostHome}/screenshot"
					"${hostHome}/.config/gh:${nodeHome}/.config/gh"
					"${hostHome}/.current-device:${nodeHome}/.current-device"
					# "-": the unit still starts when the Emacs daemon is down.
					"-/run/user/1000/emacs:/run/emacs"
					# Host tools that replace image copies (#18 D5).
					"${hostHome}/.local/bin"
					"${hostHome}/.local/share/claude"
					"${hostHome}/.local/share/pnpm"
				];
				# The operator account can reach these; the container could not.
				InaccessiblePaths = [
					"-/run/docker.sock"
					"-/var/run/docker.sock"
					"-/run/tailscale"
					"-/run/dbus/system_bus_socket"
					# compose secrets are also reachable through both repos/gh aliases.
				] ++ lib.concatMap (f: [ "-${ocRepo}/${f}" "-${nodeHome}/repos/gh/openclaw-config/${f}" ]) [
					".env"
					".env.bak-20260422T170312"
					".env.bak-andenken-20260903T0930"
				];
			} // lib.optionalAttrs cfg.execIsolation {
				Delegate = "yes";
				DelegateSubgroup = "gateway";
			};
		};
	};
}
