# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Regression tests for the SBOM license-waiver checker (stdlib only)."""

import contextlib
import importlib.util
import io
import json
import tempfile
import unittest
from pathlib import Path


CHECKER_PATH = Path(__file__).resolve().parents[2] / "tools/check_license_waivers.py"
REPO_WAIVERS_PATH = Path(__file__).resolve().parents[2] / ".license-waivers.json"
spec = importlib.util.spec_from_file_location(
    "check_license_waivers_test", CHECKER_PATH
)
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)

TODAY = "2026-12-06"
FFMPEG_PURL = "pkg:pub/ffmpeg_kit_extended_flutter@0.6.2"


def trivy_report(*licenses):
    """Build a minimal Trivy JSON report from (purl, license, severity) rows."""
    entries = []
    for purl, license_id, severity in licenses:
        name = purl.rsplit("/", 1)[-1].split("@", 1)[0] if purl else ""
        entries.append(
            {
                "PkgName": name,
                "License": license_id,
                "Severity": severity,
                "Category": "Reciprocal",
                "PkgIdentifier": {"PURL": purl},
            }
        )
    return {"SchemaVersion": 2, "Results": [{"Target": "sbom.cdx.json", "Licenses": entries}]}


def waiver(purl=None, path=None, license_id="GPL-3.0", expires="2027-06-06"):
    """Build one waiver entry."""
    entry = {
        "license": license_id,
        "justification": "test waiver",
        "reviewer": "test",
        "expires": expires,
    }
    if purl is not None:
        entry["purl"] = purl
    if path is not None:
        entry["path"] = path
    return entry


class CheckerTests(unittest.TestCase):
    def run_checker(self, report, waivers, sbom=None, today=TODAY):
        """Run the checker CLI against temp files; return (exit code, stdout)."""
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            trivy_path = tmp / "trivy.json"
            waivers_path = tmp / "waivers.json"
            trivy_path.write_text(json.dumps(report), encoding="utf-8")
            waivers_path.write_text(
                json.dumps({"version": 1, "waivers": waivers}), encoding="utf-8"
            )
            argv = [
                "--trivy",
                str(trivy_path),
                "--waivers",
                str(waivers_path),
                "--today",
                today,
            ]
            if sbom is not None:
                sbom_path = tmp / "sbom.json"
                sbom_path.write_text(json.dumps(sbom), encoding="utf-8")
                argv += ["--sbom", str(sbom_path)]
            stdout = io.StringIO()
            with contextlib.redirect_stdout(stdout):
                code = checker.main(argv)
            return code, stdout.getvalue()

    def test_waived_gpl_finding_passes_with_warning(self):
        code, out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [waiver(purl=FFMPEG_PURL)],
        )
        self.assertEqual(code, 0)
        self.assertIn("::warning::waived license finding", out)
        self.assertIn("license policy passed", out)

    def test_unwaived_gpl_finding_fails(self):
        code, out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [],
        )
        self.assertEqual(code, 1)
        self.assertIn("::error::unwaived license finding", out)

    def test_agpl_fails_even_with_waiver(self):
        agpl = "pkg:npm/evil-lib@1.0.0"
        code, out = self.run_checker(
            trivy_report((agpl, "AGPL-3.0", "CRITICAL")),
            [waiver(purl=agpl, license_id="AGPL-3.0")],
        )
        self.assertEqual(code, 1)
        self.assertIn("never-waivable license", out)

    def test_cc_by_nc_fails_even_with_waiver(self):
        purl = "pkg:npm/nc-lib@2.0.0"
        code, out = self.run_checker(
            trivy_report((purl, "CC-BY-NC-4.0", "HIGH")),
            [waiver(purl=purl, license_id="CC-BY-NC-4.0")],
        )
        self.assertEqual(code, 1)
        self.assertIn("never-waivable license", out)

    def test_noassertion_fails_even_with_waiver(self):
        purl = "pkg:npm/mystery@1.0.0"
        code, out = self.run_checker(
            trivy_report((purl, "NOASSERTION", "UNKNOWN")),
            [waiver(purl=purl, license_id="NOASSERTION")],
        )
        self.assertEqual(code, 1)
        self.assertIn("never-waivable license", out)

    def test_unknown_license_fails_without_waiver(self):
        purl = "pkg:npm/mystery@1.0.0"
        code, out = self.run_checker(
            trivy_report((purl, "UNKNOWN", "UNKNOWN")),
            [],
        )
        self.assertEqual(code, 1)
        self.assertIn("unwaived license finding", out)

    def test_expired_waiver_fails(self):
        code, out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [waiver(purl=FFMPEG_PURL, expires="2026-12-05")],
        )
        self.assertEqual(code, 1)
        self.assertIn("expired waiver", out)

    def test_expired_waiver_fails_with_no_finding(self):
        code, out = self.run_checker(
            trivy_report(),
            [waiver(purl=FFMPEG_PURL, expires="2026-12-05")],
        )
        self.assertEqual(code, 1)
        self.assertIn("expired waiver", out)

    def test_version_bumped_waived_dep_fails(self):
        bumped = "pkg:pub/ffmpeg_kit_extended_flutter@0.6.3"
        code, out = self.run_checker(
            trivy_report((bumped, "GPL-3.0", "HIGH")),
            [waiver(purl=FFMPEG_PURL)],
        )
        self.assertEqual(code, 1)
        self.assertIn("stale waiver", out)
        self.assertIn("unwaived license finding", out)

    def test_stale_waiver_fails_when_sbom_given(self):
        sbom = {"components": [{"purl": "pkg:npm/other@1.0.0"}]}
        code, out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [waiver(purl=FFMPEG_PURL)],
            sbom=sbom,
        )
        self.assertEqual(code, 1)
        self.assertIn("stale waiver", out)

    def test_sbom_present_waiver_passes(self):
        sbom = {"components": [{"purl": FFMPEG_PURL}]}
        code, out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [waiver(purl=FFMPEG_PURL)],
            sbom=sbom,
        )
        self.assertEqual(code, 0)

    def test_waiver_license_mismatch_fails(self):
        code, out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0-only", "HIGH")),
            [waiver(purl=FFMPEG_PURL, license_id="GPL-3.0")],
        )
        self.assertEqual(code, 1)
        self.assertIn("waiver license mismatch", out)

    def test_clean_report_passes(self):
        code, out = self.run_checker(
            trivy_report(("pkg:npm/mit-lib@1.0.0", "MIT", "LOW")),
            [waiver(purl=FFMPEG_PURL)],
        )
        self.assertEqual(code, 0)
        self.assertIn("license policy passed", out)

    def test_path_waiver_matches_pkg_path(self):
        report = {
            "SchemaVersion": 2,
            "Results": [
                {
                    "Target": "src",
                    "Licenses": [
                        {
                            "PkgName": "Id3Tagger.kt",
                            "License": "LGPL-2.1-or-later",
                            "Severity": "HIGH",
                            "PkgIdentifier": {"PURL": ""},
                            "PkgPath": "android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt",
                        }
                    ],
                }
            ],
        }
        code, out = self.run_checker(
            report,
            [
                waiver(
                    path="android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt",
                    license_id="LGPL-2.1-or-later",
                )
            ],
        )
        self.assertEqual(code, 0)
        self.assertIn("::warning::waived license finding", out)

    def test_missing_justification_is_shape_error(self):
        entry = waiver(purl=FFMPEG_PURL)
        del entry["justification"]
        code, _out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [entry],
        )
        self.assertEqual(code, 2)

    def test_whitespace_only_justification_is_shape_error(self):
        entry = waiver(purl=FFMPEG_PURL)
        entry["justification"] = "   "
        code, _out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [entry],
        )
        self.assertEqual(code, 2)

    def test_missing_reviewer_is_shape_error(self):
        entry = waiver(purl=FFMPEG_PURL)
        del entry["reviewer"]
        code, _out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [entry],
        )
        self.assertEqual(code, 2)

    def test_whitespace_only_reviewer_is_shape_error(self):
        entry = waiver(purl=FFMPEG_PURL)
        entry["reviewer"] = "\t\n"
        code, _out = self.run_checker(
            trivy_report((FFMPEG_PURL, "GPL-3.0", "HIGH")),
            [entry],
        )
        self.assertEqual(code, 2)

    def test_shipped_waivers_file_loads_and_is_live(self):
        waivers = checker.load_waivers(str(REPO_WAIVERS_PATH))
        self.assertEqual(len(waivers), 2)
        purls = {w["purl"] for w in waivers if w["purl"]}
        self.assertIn(FFMPEG_PURL, purls)
        paths = {w["path"] for w in waivers if w["path"]}
        self.assertIn(
            "android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt", paths
        )
        for w in waivers:
            self.assertGreater(w["expires"].isoformat(), TODAY)
            self.assertTrue(w["justification"])
            self.assertTrue(w["reviewer"])


if __name__ == "__main__":
    unittest.main()
