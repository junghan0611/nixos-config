#!/usr/bin/env python3
"""Read-only nixpkgs audit. Never builds, never writes locks. Stdlib only."""
import argparse
import json
import os
import re
import subprocess
import sys

SKIP = {".git", ".direnv", ".zig-cache", "node_modules", "result", "target", ".pio"}
OUTPUTS = ("bin", "dev", "lib", "man", "doc", "info", "out", "static", "env", "debug", "source", "getent")
ARTIFACTS = ("result", "build", "dist", "out", "target", "zig-out", ".zig-cache", ".pio", "public")
NIX_CMD = re.compile(r"\bnix(-build|-shell)?\s+(develop|build|flake|shell|run)\b|\bnix-(build|shell)\b")
REV = re.compile(r"[0-9a-f]{40}")


def flake_dirs(root):
    for cur, dirs, files in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP)
        if "flake.nix" in files:
            yield cur


def read_lock(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def follow(nodes, root, ref):
    """Resolve an input reference: a node name, or a follows path from root."""
    if isinstance(ref, str):
        return ref
    cur = root
    for part in ref:
        cur = follow(nodes, root, nodes[cur]["inputs"][part])
    return cur


def is_nixpkgs(node):
    for key in ("original", "locked"):
        info = node.get(key, {})
        if str(info.get("repo", "")).lower() == "nixpkgs" or info.get("id") == "nixpkgs":
            return True
        if re.search(r"/nixpkgs(\.git)?($|[/?])|/nixos-[\d.]+/", str(info.get("url", ""))):
            return True
    return False


def lock_rows(lock):
    """All nixpkgs nodes reachable from root, with every input path that reaches them."""
    nodes, root = lock["nodes"], lock["root"]
    paths, follows = {}, {}
    stack = [(root, "", (root,))]
    while stack:
        name, prefix, seen = stack.pop()
        for inp, ref in sorted(nodes[name].get("inputs", {}).items()):
            label = prefix + inp
            target = follow(nodes, root, ref)
            paths.setdefault(target, set()).add(label)
            if isinstance(ref, list):
                follows.setdefault(target, set()).add(f"{label}->{'/'.join(ref)}")
            elif target not in seen:
                stack.append((target, label + "/", seen + (target,)))
    rows = []
    for name in sorted(paths):
        node = nodes[name]
        if not is_nixpkgs(node):
            continue
        orig, locked = node.get("original", {}), node.get("locked", {})
        rows.append({
            "node": name,
            "inputs": sorted(paths[name]),
            "follows": sorted(follows.get(name, ())),
            "ref": orig.get("ref"),
            "declared_rev": orig.get("rev"),
            "locked_rev": locked.get("rev"),
            "last_modified": locked.get("lastModified"),
        })
    return rows


def relation(row, host):
    if host is None:
        return "no-host"
    if row["locked_rev"] and row["locked_rev"] == host["locked_rev"]:
        return "same-rev"
    if row["ref"] and row["ref"] == host["ref"]:
        return "same-channel-other-rev"
    if row["ref"] is None:
        return "rev-pin-or-unnamed"
    return "other-channel"


def cmd_locks(args):
    host = None
    if args.host_lock:
        try:
            lock = read_lock(args.host_lock)
            root = lock["root"]
            node = follow(lock["nodes"], root, lock["nodes"][root]["inputs"][args.host_input])
            host = next((r for r in lock_rows(lock) if r["node"] == node), None)
        except (OSError, ValueError, KeyError, TypeError, RecursionError):
            pass
        if host is None:
            print(f"unmeasured: invalid host lock or input: {args.host_input}", file=sys.stderr)
    out = []
    for root in args.roots:
        for d in flake_dirs(root):
            entry = {"repo": os.path.relpath(d, os.path.dirname(os.path.abspath(root)))}
            path = os.path.join(d, "flake.lock")
            if not os.path.isfile(path):
                entry["status"] = "unmeasured:no-lock"
            else:
                try:
                    rows = lock_rows(read_lock(path))
                    for row in rows:
                        row["host_relation"] = relation(row, host)
                    entry.update(status="ok", nixpkgs=rows)
                except (OSError, ValueError, KeyError, TypeError, RecursionError) as exc:
                    entry["status"] = f"unmeasured:bad-lock:{type(exc).__name__}"
            out.append(entry)
    return sorted(out, key=lambda e: e["repo"])


def mtime(path):
    return int(os.lstat(path).st_mtime)


def cmd_evidence(args):
    """Activity traces only. Deliberately emits no active/inactive verdict."""
    out = []
    for root in args.roots:
        for d in flake_dirs(root):
            join = lambda *p: os.path.join(d, *p)
            profiles = []
            if os.path.isdir(join(".direnv")):
                for name in sorted(os.listdir(join(".direnv"))):
                    if name.startswith("flake-profile") and not name.endswith(".rc"):
                        p = join(".direnv", name)
                        profiles.append({"name": name, "mtime": mtime(p), "target_exists": os.path.exists(p)})
            refs = []
            files = [join("run.sh"), join("Makefile"), join("justfile")]
            wf = join(".github", "workflows")
            if os.path.isdir(wf):
                files += [os.path.join(wf, n) for n in sorted(os.listdir(wf))]
            for f in files:
                if os.path.isfile(f):
                    with open(f, encoding="utf-8", errors="replace") as fh:
                        # file:line only; contents may carry private values
                        refs += [f"{os.path.relpath(f, d)}:{i}" for i, line in enumerate(fh, 1)
                                 if NIX_CMD.search(line) and not line.lstrip().startswith("#")]
            out.append({
                "repo": os.path.relpath(d, os.path.dirname(os.path.abspath(root))),
                "direnv_profiles": profiles,
                "artifacts": {a: mtime(join(a)) for a in ARTIFACTS if os.path.lexists(join(a))},
                "nix_command_refs": refs,
                "has_ci": os.path.isdir(wf),
            })
    return sorted(out, key=lambda e: e["repo"])


def cmd_consumers(args):
    """Textual `inputs.X` / `import X` sites. Leads to read, not proof of consumption."""
    pat = re.compile(r"inputs\.nixpkgs[\w-]*|import\s+(inputs\.)?[\w-]*(nixpkgs|esp-idf)[\w.-]*"
                     r"|\b(unstable|[a-zA-Z]+Pkgs)\.[\w-]+|inherit\s*\(\s*unstable\s*\)[^;]*")
    out = []
    for cur, dirs, files in os.walk(args.repo):
        dirs[:] = sorted(d for d in dirs if d not in SKIP)
        for name in sorted(files):
            if name.endswith(".nix"):
                path = os.path.join(cur, name)
                with open(path, encoding="utf-8", errors="replace") as fh:
                    for i, line in enumerate(fh, 1):
                        if not line.lstrip().startswith("#"):
                            for m in pat.finditer(line):
                                out.append({"file": os.path.relpath(path, args.repo), "line": i, "match": m.group(0)})
    return sorted(out, key=lambda e: (e["file"], e["line"], e["match"]))


def split_store(path):
    name = os.path.basename(path)[33:]
    output = ""
    head, _, tail = name.rpartition("-")
    if head and tail in OUTPUTS:
        name, output = head, tail
    m = re.match(r"(.+?)-(\d.*)$", name)
    pname, version = (m.group(1), m.group(2)) if m else (name, "")
    return (f"{pname}:{output}" if output else pname), version


def compare(system, shell):
    system, shell = set(system), set(shell)
    index = {}
    for p in system:
        key, ver = split_store(p)
        index.setdefault(key, set()).add(ver)
    res = {"shell_paths": len(shell), "same_path": len(shell & system),
           "same_version_other_path": [], "other_version": [], "unknown_version": [], "shell_only_name": []}
    for p in sorted(shell - system):
        key, ver = split_store(p)
        item = {"name": key, "version": ver, "path": os.path.basename(p)}
        if key not in index:
            res["shell_only_name"].append(item)
        elif not ver or not (index[key] - {""}):
            res["unknown_version"].append(item)
        elif ver in index[key]:
            res["same_version_other_path"].append(item)
        else:
            res["other_version"].append(dict(item, system_versions=sorted(index[key])))
    return res


def paths_of(spec):
    """A realised path (queried with nix path-info) or @file with one store path per line."""
    if spec.startswith("@"):
        with open(spec[1:], encoding="utf-8") as fh:
            return [l.strip() for l in fh if l.strip()]
    if not os.path.exists(spec):
        raise SystemExit(f"unmeasured: not realised: {spec}")
    real = os.path.realpath(spec)
    if not real.startswith("/nix/store/"):
        raise SystemExit(f"refusing non-store target: {spec}")
    cmd = ["nix", "--extra-experimental-features", "nix-command", "path-info", "--offline", "-r", real]
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout.split()


def cmd_closure(args):
    system = paths_of(args.system)
    return {"system_paths": len(set(system)),
            "shells": {s: compare(system, paths_of(s)) for s in sorted(args.shell)}}


def cmd_report(args):
    args.host_lock = os.path.join(args.repo, "flake.lock")
    skipped = [root for root in args.roots if not os.path.isdir(root)]
    args.roots = [root for root in args.roots if os.path.isdir(root)]
    evidence = cmd_evidence(args)
    locations = {}
    for root in args.roots:
        for directory in flake_dirs(root):
            label = os.path.relpath(directory, os.path.dirname(os.path.abspath(root)))
            locations.setdefault(label, set()).add(directory)
    try:
        system = set(paths_of(args.system))
        versions = {}
        for path in system:
            name, version = split_store(path)
            if version:
                versions.setdefault(name, set()).add(version)
        inventory = {"path_count": len(system), "multiple_versions_name_heuristic": {
            name: sorted(values) for name, values in versions.items() if len(values) > 1
        }}
    except (SystemExit, OSError, subprocess.CalledProcessError) as exc:
        system = None
        inventory = {"status": f"unmeasured:{type(exc).__name__}"}
    shells = {}
    for row in evidence:
        entries = shells.setdefault(row["repo"], {})
        dirs = locations.get(row["repo"], set())
        if len(dirs) != 1:
            entries["status"] = "unmeasured:ambiguous-repo-label"
            continue
        for profile in row["direnv_profiles"]:
            spec = os.path.join(next(iter(dirs)), ".direnv", profile["name"])
            if system is None or not profile["target_exists"]:
                entries[profile["name"]] = {"status": "unmeasured:no-system" if system is None else "unmeasured:missing-profile-target"}
                continue
            try:
                entries[profile["name"]] = compare(system, paths_of(spec))
            except (SystemExit, OSError, subprocess.CalledProcessError) as exc:
                entries[profile["name"]] = {"status": f"unmeasured:{type(exc).__name__}"}
        if not entries:
            entries["status"] = "unmeasured:no-direnv-profile"
    return {"scanned_roots": args.roots, "skipped_roots": skipped,
            "locks": cmd_locks(args), "activity_evidence": evidence,
            "consumer_leads": cmd_consumers(args), "system_closure": inventory, "shell_closures": shells}


EXPR = """
let
  p = import (builtins.getFlake "github:NixOS/nixpkgs/@REV@").outPath
    { system = "@SYSTEM@"; config.allowUnfree = true; overlays = [ ]; };
  one = n:
    let
      a = p.lib.attrByPath (p.lib.splitString "." n) null p;
      t = builtins.tryEval (if a == null then { status = "absent"; } else {
        status = "ok"; version = a.version or null;
        # not "outPath": --json would collapse the set to that string
        storePath = builtins.unsafeDiscardStringContext a.outPath; });
    in if t.success then t.value else { status = "eval-fail"; };
in builtins.listToAttrs (map (n: { name = n; value = one n; }) [ @NAMES@ ])
"""


def eval_command(rev, system, attrs):
    if not REV.fullmatch(rev):
        raise SystemExit(f"need a full 40-hex rev, not a moving ref: {rev}")
    if not re.fullmatch(r"[a-z0-9_]+-[a-z]+", system):
        raise SystemExit("bad system")
    for a in attrs:
        if not re.fullmatch(r"[A-Za-z0-9_.+-]+", a):
            raise SystemExit(f"bad attribute: {a}")
    expr = (EXPR.replace("@REV@", rev).replace("@SYSTEM@", system)
            .replace("@NAMES@", " ".join(f'"{a}"' for a in sorted(set(attrs)))))
    return ["nix", "--extra-experimental-features", "nix-command flakes", "eval", "--json",
            "--no-write-lock-file", "--option", "allow-import-from-derivation", "false",
            "--option", "max-jobs", "0", "--option", "builders", "",
            "--option", "flake-registry", "", "--option", "access-tokens", "", "--expr", expr]


def cmd_versions(args):
    out = {}
    for rev in args.rev:
        r = subprocess.run(eval_command(rev, args.system, args.attr),
                           capture_output=True, text=True)
        if r.returncode:
            last = (r.stderr.strip().splitlines() or ["?"])[-1]
            out[rev] = {"status": "unmeasured", "reason": last[:200]}
        else:
            out[rev] = {"status": "ok", "attrs": json.loads(r.stdout)}
    return {"system": args.system, "revs": out}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("locks"); p.add_argument("roots", nargs="+")
    p.add_argument("--host-lock"); p.add_argument("--host-input", default="nixpkgs"); p.set_defaults(fn=cmd_locks)
    p = sub.add_parser("evidence"); p.add_argument("roots", nargs="+"); p.set_defaults(fn=cmd_evidence)
    p = sub.add_parser("consumers"); p.add_argument("repo"); p.set_defaults(fn=cmd_consumers)
    p = sub.add_parser("closure"); p.add_argument("--system", default="/run/current-system")
    p.add_argument("shell", nargs="+"); p.set_defaults(fn=cmd_closure)
    p = sub.add_parser("report"); p.add_argument("roots", nargs="+")
    p.add_argument("--repo", required=True); p.add_argument("--host-input", default="nixpkgs")
    p.add_argument("--system", default="/run/current-system"); p.set_defaults(fn=cmd_report)
    p = sub.add_parser("versions"); p.add_argument("--rev", action="append", required=True)
    p.add_argument("--system", default="x86_64-linux")
    p.add_argument("attr", nargs="+"); p.set_defaults(fn=cmd_versions)
    args = ap.parse_args(argv)
    roots = [] if args.cmd == "report" else getattr(args, "roots", [])
    for d in roots + ([args.repo] if hasattr(args, "repo") else []):
        if not os.path.isdir(d):
            ap.error(f"not a directory: {d}")
    json.dump(args.fn(args), sys.stdout, indent=1, sort_keys=True, ensure_ascii=False)
    print()


if __name__ == "__main__":
    main()
