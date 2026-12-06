import contextlib
import io
import json
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HERE, "..", "scripts"))
import audit  # noqa: E402

FIX = os.path.join(HERE, "fixtures")


def run(*argv):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        audit.main(list(argv))
    return buf.getvalue()


class AuditTest(unittest.TestCase):
    def test_locks_follows_relation_and_missing_lock(self):
        argv = ("locks", f"{FIX}/tree", "--host-lock", f"{FIX}/host/flake.lock")
        first = run(*argv)
        self.assertEqual(first, run(*argv))
        alpha, beta = json.loads(first)
        rows = {r["node"]: r for r in alpha["nixpkgs"]}
        self.assertEqual(rows["nixpkgs"]["host_relation"], "same-channel-other-rev")
        self.assertEqual(rows["nixpkgs"]["inputs"], ["nixpkgs", "vendor/nixpkgs"])
        self.assertEqual(rows["nixpkgs"]["follows"], ["nixpkgs->vendor/nixpkgs"])
        self.assertEqual(rows["nixpkgs_2"]["host_relation"], "same-rev")
        self.assertEqual(beta["status"], "unmeasured:no-lock")

    def test_evidence_skips_comments_and_gives_no_verdict(self):
        beta = json.loads(run("evidence", f"{FIX}/tree"))[1]
        self.assertEqual(beta["nix_command_refs"], ["run.sh:3"])
        self.assertNotIn("active", beta)

    def test_closure_classes(self):
        res = json.loads(run("closure", "--system", f"@{FIX}/system.paths", f"@{FIX}/shell.paths"))
        shell = next(iter(res["shells"].values()))
        self.assertEqual(shell["same_path"], 1)
        self.assertEqual([x["name"] for x in shell["same_version_other_path"]], ["tool"])
        self.assertEqual([x["name"] for x in shell["other_version"]], ["py"])
        self.assertEqual([x["name"] for x in shell["shell_only_name"]], ["solo"])

    def test_output_suffix_is_separate(self):
        self.assertEqual(audit.split_store("/nix/store/" + "0" * 32 + "-py-3.1-env"), ("py:env", "3.1"))

    def test_eval_guards(self):
        cmd = audit.eval_command("a" * 40, "x86_64-linux", ["go"])
        self.assertNotIn("--impure", cmd)
        self.assertEqual(cmd[0], "nix")
        self.assertIn('github:NixOS/nixpkgs/' + 'a' * 40, cmd[-1])
        self.assertNotIn("outPath =", cmd[-1])
        self.assertIn("--no-write-lock-file", cmd)
        self.assertEqual(cmd[cmd.index("allow-import-from-derivation") + 1], "false")
        for bad in (("nixos-unstable", ["go"]), ("a" * 40, ['go"; x'])):
            with self.assertRaises(SystemExit):
                audit.eval_command(bad[0], "x86_64-linux", bad[1])


if __name__ == "__main__":
    unittest.main()
