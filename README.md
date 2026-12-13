# nixos-config

**A maintained home for people and AI siblings — NixOS machines, Docker homes, and the OpenClaw agents who live in them.**

This repository declares and tends the machines in which GLG and AI siblings work. NixOS and home-manager form the foundation of a larger operating home. A desktop, a cloud host, a container, and a resident agent runtime need somewhere to stand, ways to reach the person's work, and a way to recover when something changes.

We treat **OpenClaw as an inhabited machine**. Its residents have workspaces, records, tools, scheduled awakenings, and continuity between human turns. This repository maintains the Oracle host beneath that home; the native runtime has its own operating repository.

The premise is larger than putting an agent in a disposable virtual machine. The home sits inside the same recorded working environment as the person: projects, editor, agenda, documents, and other siblings. This is a personal, actively used system, not a distribution or a turnkey agent platform. A reader can borrow its patterns without copying its machines unchanged.

## What this repository owns

- **Human and agent machines:** six NixOS host profiles spanning personal workstations, a home server, and a cloud VM, with shared foundations and explicit hardware differences.
- **Oracle host continuity:** shared Node/npm and PATH, SSH and networking, host-side service recovery, and the preservation boundary for the former Docker OpenClaw deployment.
- **User environment:** home-manager modules for i3wm, shells, terminals, Doom Emacs integration, fonts, and language tooling.
- **Package policy:** Nix first; one explicit list for tools that must live outside Nix; per-repository devShells for project-specific versions.
- **Shared housekeeping:** the `run.sh` operator entrypoint, resource budgets, data/repository retirement, service continuity, and coordination with the projects sharing the machine.
- **Public operating knowledge:** declarations, Docker references, procedures, and reviewed lessons, with private lives and credentials kept out of the public tree.

## Host, runtime, and shared tools

[agent-config](https://github.com/junghan0611/agent-config) supplies shared skills, profiles, alignment, and a proving ground for harness configuration. Supplying a resident's tools is different from operating the runtime or maintaining the machine it shares. A writable mount is not blanket approval for every action; Git can recover tracked files, not private runtime state.

The agent-server implementation belongs to [doomemacs-config](https://github.com/junghan0611/doomemacs-config). This house provisions and tends the environment and connections around it. Likewise, it can ask [andenken](https://github.com/junghan0611/andenken) to reduce its footprint when the shared machine is short of space, without taking over that project's memory architecture or data-retention decisions.

[Entwurf](https://github.com/junghan0611/entwurf) is the protocol and narrow integration core connecting sibling workshops. **A protocol still needs places for those siblings to live.** This repository maintains that ground rather than replacing the editor, memory system, skills source, or session protocol.

| Home | Responsibility |
|---|---|
| **nixos-config** | Machines, container homes, host connections, shared resources, and operational continuity |
| **`~/.openclaw` on Oracle (private)** | Native OpenClaw operation, settings, releases, and validation; agent workspaces may have their own private repositories |
| **`~/openclaw` on Oracle (private)** | Former Docker deployment, preserved separately for recovery |
| [agent-config](https://github.com/junghan0611/agent-config) | Shared skills, alignment, consumer profiles, and harness proving ground |
| [doomemacs-config](https://github.com/junghan0611/doomemacs-config) | Editor behavior, Org work, and the Emacs agent-server implementation |
| [entwurf](https://github.com/junghan0611/entwurf) | Sibling addressing, visible lifecycle, delivery, and the integrations it explicitly owns |
| [andenken](https://github.com/junghan0611/andenken) | Searchable memory and source-aware return to original records |

Runtime procedures and private records stay with their owners. For the host/runtime boundary and recovery references, see [OpenClaw below](#openclaw--a-home-maintained-across-releases) and [ORACLE.md](ORACLE.md).

## Current baseline

The flake follows **NixOS 26.11** and **Home Manager release-26.11**, pinned by `flake.lock`. Emacs **31.1** comes from the stable package set. Narrow exceptions are documented next to their declarations. The NixOS and Home Manager `stateVersion` settings are independent of the release channel.

| Flake profile | Architecture | Role |
|---|---|---|
| `oracle` | aarch64-linux | Cloud host and self-hosted service operations |
| `nuc` | x86_64-linux | Home server |
| `laptop` | x86_64-linux | Personal desktop environment |
| `thinkpad` | x86_64-linux | Mobile development environment |
| `cyborg` | x86_64-linux | NVIDIA development workstation and local CUDA Ollama |
| `tower` | x86_64-linux | Repurposed desktop and local development host |

These names are host flake selectors. `cyborg-iso` is a separate installer output, not an installed host profile. A shared module is not evidence that every host has switched to the same generation.

### Desktop and development

- **i3wm** with home-manager-managed keybindings, py3status, dunst, picom, and rofi; GNOME is an alternative specialisation.
- **Doom Emacs integration:** package selection, launchers, daemon-related configuration, and Org clock integration with the desktop. Editor behavior remains in the separate editor repository.
- **Language modules:** Python, Nix, C/C++, LaTeX, Shell, and Elisp, alongside Git and CLI tooling.
- **Local AI:** Cyborg starts CUDA Ollama on its local endpoint; ThinkPad's optional Vulkan service does not auto-start. See [CYBORG.md](CYBORG.md) and [THINKPAD.md](THINKPAD.md).
- **Embedded tools:** NUC, laptop, Cyborg, and Tower share the ST-LINK, OpenOCD, esptool, and USB access module.
- **Archives:** Xarchiver handles common archive types in the i3 profiles without taking over PDFs or comic-book archives.
- **Screenshots:** `Super+p` opens Flameshot's region picker. i3 starts the tray service at login, and systemd restarts it after a crash. The `Print` bindings still use `scrot`.
- **External displays:** Cyborg matches the ThinkVision P24q-20 by EDID and uses its native 2560×1440 mode above the laptop screen. Other HDMI displays retain the FHD fallback.
- **Herdr:** GUI users can run [`scripts/herdr-app-nixos.sh`](scripts/herdr-app-nixos.sh) without sudo to install or update the official App and Core, adapt the App for NixOS, and register its desktop launcher. Herdr is not installed by the system or Home Manager.

**Official ChatGPT Linux preview** uses OpenAI's Debian package on `cyborg`, `laptop`, `nuc`, and `thinkpad`. Home Manager takes it from the same stable nixpkgs as the host so the app's GLib can load the system's Fcitx5 GTK input module. The app keeps its bundled Codex without replacing the global CLI. NixOS is not an officially supported upstream distribution.

The app and CLI share `~/.codex` by operator choice: separate executables do not imply isolated authentication, configuration, or state. The app can update its own runtime under `~/.cache/codex-runtimes/` outside Nix. Account material and state databases stay outside this repository. Future version and plugin-cache checks are tracked in [NEXT.md](NEXT.md).

### One package policy, three layers

| Layer | Authority | Purpose |
|---|---|---|
| 1 | Nix declarations → `/nix/store` | System and home packages, including Node and pnpm |
| 2 | [`scripts/external-packages.sh`](scripts/external-packages.sh) | Explicit external tools, npm globals, and vendor-managed binaries |
| 3 | A consuming repository's flake/devShell | Project-specific versions, still supplied through Nix |

Do not install a second global pnpm or use Corepack to compete with the Nix-provided version. The shared pnpm policy and PATH live in [`users/junghan/modules/shell.nix`](users/junghan/modules/shell.nix). A project that genuinely needs a different version should isolate it in its devShell.

Use the [manual nixpkgs audit](.claude/skills/nixpkgs-audit/SKILL.md) before aligning active project flakes. It distinguishes lock differences from duplicate packages in realised closures and does not rewrite project locks.

A `broken` package marker is a reason to investigate, not automatically to bypass Nix. Any local exception must state the broken path, the permitted use, and when the exception can be removed; the Datasette overlay in `flake.nix` is one such scoped exception.

### OpenClaw — a home maintained across releases

Oracle moved to a native OpenClaw runtime in [#18](https://github.com/junghan0611/nixos-config/issues/18). Its operator starts at `~/.openclaw/AGENTS.md` for the installed version, settings, upgrades, skills, and recovery. NixOS supplies the host prerequisites and retains the boot, access, and recovery boundaries in [ORACLE.md](ORACLE.md).

The former Docker deployment is stopped and preserved, not a template for the native runtime. [Docker references and fixed operating history](docs/openclaw-legacy.md) stay available for review and recovery. The public copies neither prove current deployment nor authorize modifying the preserved private configuration, credentials, or state.

### Services around the home

Caddy, Authelia, Remark42, Umami, Home Assistant, Forgejo, and other services support the wider working environment. Files under `docker/` are definitions or references, **not an inventory proving every directory is deployed**. Their networking, storage, availability, and recovery share the same host-side responsibility; they do not make every service's application logic this repository's property.

## Start here

Review the host and hardware declarations before using them. These configurations contain personal paths and operational assumptions; do not switch an unrelated machine to a profile unchanged.

```bash
git clone https://github.com/junghan0611/nixos-config.git
cd nixos-config

# Review hosts/<profile>/ and users/junghan/ first.
# Build without activating (example profile):
sudo nixos-rebuild build --flake .#nuc

# Activate only on the intended host, after inspecting the result:
sudo nixos-rebuild switch --flake .#nuc

# Shared operator menu:
./run.sh
```

Use the existing `run.sh` paths for recurring operations instead of inventing parallel scripts. Inspect changes to `flake.lock` before rebuilding after `nix flake update`. NixOS generations provide a rollback surface, but do not roll back external databases or private container state.

### Disk cleanup starts with measurement

```bash
bash scripts/diskclean.sh deep --dry-run
# Oracle: collect a persistent, private maintenance baseline without deleting anything.
bash scripts/oracle-maintenance-preflight.sh
```

Nix GC cannot reclaim paths still rooted by repository `.direnv` or `result` links, and it does not own browser, compiler, or application caches. The cleanup script accounts for device roles, but `safe` and `deep` execute whole bundles: partial approval requires individual commands. Age-based GC does not guarantee a previous rollback generation. pnpm-store and Docker cleanup are separate opt-ins: live Node sessions and service containers make indiscriminate pruning unsafe.

### Data and repositories have a lifecycle

Cache cleanup is not a retention policy. The **[data-retirement procedure](docs/data-retirement.md)** separates Git history, original datasets, dependencies, generated output, verification sandboxes, diagnostic logs, and recovery copies. Shared/hardlinked directory sizes are not independent reclaimable bytes; a user-owned read-only tree is not necessarily a root-ownership problem. GitHub code does not restore ignored databases, session corpora, credentials, or LFS/annex content.

The operator measures the footprint and asks the owning project to fit a host storage budget, without prescribing its internal memory or indexing architecture. A project may shrink, relocate approved assets, retain a shallow local copy, or retire its checkout and leave a README recording the upstream source, revision, reason, and separate data-recovery boundary. Explicit permanent disposal is also a choice; it does not require creating another indefinite safety copy. Every actual deletion or relocation still needs its own scoped approval.

Agents own the closing of their temporary work: promote necessary evidence, then decide what can be retired rather than leaving every `.tmp-verify` and `.agent-reports` tree forever. Runtime captures, locks, active dependencies, and unique data are not disposable merely because their names look temporary. Provider cost/availability pauses must likewise survive maintenance without an automatic paid fallback or reactivation.

`git-annex` is declared in the shared Home Manager package set. That declaration does not activate a host generation, initialize an annex, or move data. A preservation/placement plan for the merged session corpus is a separate [NEXT](NEXT.md) item, with the corpus owners' reader, manifest, and incremental-copy contracts kept intact.

### Planned Oracle reboot and recovery

The repository-local **[oracle-reboot skill](.claude/skills/oracle-reboot/SKILL.md)** owns the quarterly manual procedure: agree on scope, collect evidence, review data/repository retention and provider availability, reclaim only approved paths, verify command-specific privileges and the live Gateway idle gate, then reboot once and inspect recovery. It is not an automatic cleanup, reboot, update, or model-prewarming service.

`run.sh d)` on Oracle collects system facts, user-available filesystem bytes, and a deletion-free estimate into private `.agent-reports/oracle-maintenance/` receipts. It snapshots the reboot/data-retirement procedure and the runtime/automation policy sources with hashes. **`DATA_REVIEW_PENDING` means the manual home/repository review has not been done:** record the scoped decisions, restore sources, reference coverage, and paused services in `storage-review.md`, including unchanged/deferred choices. Collection success is neither a complete home audit nor permission to delete or reboot.

Nix target evaluation remains opt-in; even offline evaluation can write input sources and caches. Oracle journal retention and known Emacs temporary paths are preserved, but these exclusions are not a general active-use detector. A timed-out uninstall or startup wait is not permission to replay the mutation: inspect its actual processes, state, and receipts first. Postboot verification preserves deliberate provider pauses and distinguishes late recovery from an unresolved startup cause, without spending a model turn to test it.

**Menu behavior:** opening `run.sh` no longer clears the GitHub SSH control socket. Choose **g** explicitly when that repair is needed. Other hosts retain their existing **d** disk-inspection path.

## Layout

```text
hosts/                    Per-device declarations
users/junghan/            home-manager and user modules
modules/                  Shared NixOS modules
lib/                      System construction helpers
docker/                   Public service definitions and references
scripts/                  Package and maintenance operations
templates/                Installation / infrastructure templates
docs/                     Guides and operational lessons
run.sh                    Shared human-and-agent entrypoint
```

## Why keep the environment in text?

A computer is not an opaque appliance; it is a workshop that can be inspected and repaired. When a person and an AI agent work together, neither should have to guess which executable, package source, or service boundary is in play.

**Reproducibility is not sameness.** A desktop and a cloud server need different services. What they can share is an explicit account of where software comes from, who owns each setting, and how to return after a failed change. Agents can help maintain that account without inheriting permission to deploy, spend, or publish.

Keeping this work public is part of the practice. The confidence comes from inspectable rules: separate public and private authorities, scoped approvals, reviewed changes, secret scanning, and explicit publication gates. The useful reference is not a promise that another person can fork the repository and inherit the same life. It is a record of how to build, connect, repair, and care for a home without publishing its residents' private state.

See the [archived blacksmith's workshop essay](docs/deprecated/20251018T184200--nixos-재현성과-대장장이의-도구철학__nixos_philosophy_reproducibility_master.md) and the [steward's narrative](https://notes.junghanacs.com/botlog/20260615T100659).

## Reading map

| Question | Source |
|---|---|
| What is the current operating baseline? | [AGENTS.md](AGENTS.md) |
| What should the next session do? | [NEXT.md](NEXT.md) |
| Why were operational choices made? | [ROADMAP.md](ROADMAP.md) |
| What changed in released snapshots? | [CHANGELOG.md](CHANGELOG.md) |
| How is the cloud host operated? | [ORACLE.md](ORACLE.md) |
| Where are native OpenClaw operations and automation documented? | Oracle `~/.openclaw/AGENTS.md` |
| How is a planned Oracle reboot performed and verified? | [oracle-reboot skill](.claude/skills/oracle-reboot/SKILL.md) |
| How are large datasets, repository checkouts, and agent leftovers retired? | [Data retirement and storage-budget procedure](docs/data-retirement.md) |
| Where is the former Docker operation documented? | [Fixed Docker history and recovery references](docs/openclaw-legacy.md) |
| How are packages added? | [Package policy](AGENTS.md) · [external package list](scripts/external-packages.sh) |
| What are the desktop keybindings? | [i3 home-manager module](users/junghan/modules/i3.nix) |

## Related and inspiration

- [openglg-config](https://github.com/junghan0611/openglg-config) — companion for portable service stacks and home-manager on non-NixOS hosts. This repository owns the NixOS host; the companion addresses environments where only a user shell is available.
- [hlissner/dotfiles](https://github.com/hlissner/dotfiles) · [ElleNajt/nixos-config](https://github.com/ElleNajt/nixos-config) — configuration and home-manager patterns.
- [Oracle Cloud NixOS guide](https://mtlynch.io/notes/nix-oracle-cloud/) — installation reference, adapted under `templates/nixos-oracle-vm/`.
- [Digital garden](https://notes.junghanacs.com) — connected notes rather than an operational runbook.

## License

MIT. Maintained by [Junghan Kim](https://github.com/junghan0611).
