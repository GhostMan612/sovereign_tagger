# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Enforce the Sovereign Tagger SBOM license policy with waivers.

Trivy stays the detector: the gate runs Trivy in report-only mode over the
CycloneDX SBOM (license scanner, severity HIGH,CRITICAL, JSON output) and
this script is the fail-closed policy. It loads the Trivy JSON report plus
``.license-waivers.json`` and exits 1 when any of these hold:

- a HIGH/CRITICAL or UNKNOWN/NOASSERTION license finding has no matching
  waiver (exact PURL match, or repo-path match for vendored source);
- a matching waiver's license string differs from the finding's license;
- any waiver entry is expired (checked even when no finding references it);
- a finding's license is in the never-waivable set (AGPL-*, SSPL-*,
  CC-BY-NC*, NOASSERTION), even when a waiver entry exists for it;
- a waiver's PURL/version no longer matches the SBOM: with ``--sbom`` the
  waiver PURL must appear in the SBOM components; without it, a waiver
  fails only when the same package name appears in the Trivy output under a
  different version (the severity-filtered Trivy report cannot prove
  absence, so absence alone is reported, not failed, in that mode).

A finding covered by a live waiver passes with a ``::warning::`` annotation
so the waived dependency stays visible in the run log.

Exit codes: 0 policy passes, 1 policy failure, 2 bad input (missing file,
malformed JSON, bad waiver shape, bad date). Stdlib only.
"""

import argparse
import json
import sys
from datetime import date
from pathlib import Path


NEVER_WAIVABLE_PREFIXES = ("AGPL-", "SSPL-", "CC-BY-NC")
NEVER_WAIVABLE_EXACT = {"NOASSERTION"}
GATE_SEVERITIES = {"HIGH", "CRITICAL"}
UNKNOWN_LICENSES = {"UNKNOWN", "NOASSERTION"}


def parse_purl(purl):
    """Split a PURL into (package name, version); either may be empty."""
    if not purl:
        return ("", "")
    rest = purl.split("#", 1)[0].split("?", 1)[0]
    if "@" in rest:
        base, version = rest.rsplit("@", 1)
    else:
        base, version = rest, ""
    name = base.rsplit("/", 1)[-1]
    return (name, version)


def is_never_waivable(license_id):
    """True when a license admits no waiver path under any circumstances."""
    if not license_id:
        return False
    upper = license_id.upper()
    if upper in NEVER_WAIVABLE_EXACT:
        return True
    return any(upper.startswith(prefix) for prefix in NEVER_WAIVABLE_PREFIXES)


def iter_license_entries(trivy_data):
    """Yield every license entry Trivy reported, across all results.

    A Trivy license scan reports each finding under ``Results[].Licenses[]``
    with ``License``, ``Severity``, ``Category``, ``PkgName`` and
    ``PkgIdentifier.PURL``. Entries are yielded verbatim so callers can
    separate the gated findings from the full package set.
    """
    results = trivy_data.get("Results") or []
    for result in results:
        for entry in result.get("Licenses") or []:
            identifier = entry.get("PkgIdentifier") or {}
            yield {
                "license": (entry.get("License") or "").strip(),
                "severity": (entry.get("Severity") or "").strip().upper(),
                "category": (entry.get("Category") or "").strip(),
                "pkg_name": (entry.get("PkgName") or "").strip(),
                "purl": (identifier.get("PURL") or "").strip(),
                "pkg_path": (entry.get("PkgPath") or "").strip(),
            }


def gated_findings(trivy_data):
    """Return the findings this policy gates on.

    Every HIGH/CRITICAL license finding plus every UNKNOWN/NOASSERTION
    license finding, whatever its severity field says.
    """
    findings = []
    for entry in iter_license_entries(trivy_data):
        if entry["severity"] in GATE_SEVERITIES:
            findings.append(entry)
        elif entry["license"].upper() in UNKNOWN_LICENSES:
            findings.append(entry)
        elif entry["severity"] == "UNKNOWN":
            findings.append(entry)
    return findings


def load_json(path, label):
    """Load a JSON file or raise ValueError with a human-readable cause."""
    try:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise ValueError(f"{label} file not found: {path}")
    except (OSError, UnicodeDecodeError) as exc:
        raise ValueError(f"{label} file unreadable: {path} ({exc})")
    except json.JSONDecodeError as exc:
        raise ValueError(f"{label} file is not valid JSON: {path} ({exc})")


def load_waivers(path):
    """Validate and return the waiver entries from ``.license-waivers.json``."""
    data = load_json(path, "waivers")
    if not isinstance(data, dict) or not isinstance(data.get("waivers"), list):
        raise ValueError("waivers file must be an object with a 'waivers' list")
    waivers = []
    for index, entry in enumerate(data["waivers"]):
        if not isinstance(entry, dict):
            raise ValueError(f"waiver #{index} is not an object")
        purl = (entry.get("purl") or "").strip()
        repo_path = (entry.get("path") or "").strip()
        license_id = (entry.get("license") or "").strip()
        expires = (entry.get("expires") or "").strip()
        justification = (entry.get("justification") or "").strip()
        reviewer = (entry.get("reviewer") or "").strip()
        if bool(purl) == bool(repo_path):
            raise ValueError(
                f"waiver #{index} must carry exactly one of 'purl' or 'path'"
            )
        if not license_id:
            raise ValueError(f"waiver #{index} is missing 'license'")
        if not justification:
            raise ValueError(f"waiver #{index} is missing 'justification'")
        if not reviewer:
            raise ValueError(f"waiver #{index} is missing 'reviewer'")
        if not expires:
            raise ValueError(f"waiver #{index} is missing 'expires'")
        try:
            expiry = date.fromisoformat(expires)
        except ValueError:
            raise ValueError(
                f"waiver #{index} has a non-ISO-8601 'expires': {expires!r}"
            )
        waivers.append(
            {
                "purl": purl,
                "path": repo_path,
                "license": license_id,
                "expires": expiry,
                "justification": justification,
                "reviewer": reviewer,
            }
        )
    return waivers


def sbom_purls(sbom_data):
    """Return the set of PURLs a CycloneDX SBOM declares as components."""
    purls = set()
    metadata = sbom_data.get("metadata") or {}
    root = metadata.get("component") or {}
    if root.get("purl"):
        purls.add(root["purl"])
    for component in sbom_data.get("components") or []:
        if isinstance(component, dict) and component.get("purl"):
            purls.add(component["purl"])
    return purls


def match_waiver(finding, waivers):
    """Return the waiver covering a finding, or None.

    A PURL waiver matches on exact PURL equality; a path waiver matches
    when the finding carries the same repo path (PkgPath) or package name.
    """
    for waiver in waivers:
        if waiver["purl"] and finding["purl"] and waiver["purl"] == finding["purl"]:
            return waiver
        if waiver["path"] and waiver["path"] in (
            finding["pkg_path"],
            finding["pkg_name"],
        ):
            return waiver
    return None


def describe(finding):
    """One-line human-readable identity for a finding."""
    identity = finding["purl"] or finding["pkg_path"] or finding["pkg_name"]
    return f"{identity} license {finding['license']} ({finding['severity']})"


def check_policy(trivy_data, waivers, sbom_data=None, today=None):
    """Evaluate the policy. Return (failures, warnings) as message lists."""
    today = today or date.today()
    failures = []
    warnings = []
    findings = gated_findings(trivy_data)
    seen_purls = {
        entry["purl"] for entry in iter_license_entries(trivy_data) if entry["purl"]
    }
    seen_names = {
        parse_purl(entry["purl"])[0]
        for entry in iter_license_entries(trivy_data)
        if entry["purl"]
    }
    seen_versions = {
        parse_purl(entry["purl"])
        for entry in iter_license_entries(trivy_data)
        if entry["purl"]
    }

    for waiver in waivers:
        if waiver["expires"] < today:
            failures.append(
                f"expired waiver: {waiver['purl'] or waiver['path']} "
                f"license {waiver['license']} expired {waiver['expires']}"
            )
        if sbom_data is not None and waiver["purl"]:
            if waiver["purl"] not in sbom_purls(sbom_data):
                failures.append(
                    f"stale waiver: {waiver['purl']} license "
                    f"{waiver['license']} is not in the SBOM; re-review or remove"
                )
        elif sbom_data is None and waiver["purl"]:
            name, version = parse_purl(waiver["purl"])
            if name in seen_names and (name, version) not in seen_versions:
                failures.append(
                    f"stale waiver: {waiver['purl']} license "
                    f"{waiver['license']} version no longer matches the scan; "
                    "re-review or remove"
                )

    for finding in findings:
        if is_never_waivable(finding["license"]):
            failures.append(
                f"never-waivable license: {describe(finding)} is blocked "
                "unconditionally; no waiver entry can admit it"
            )
            continue
        waiver = match_waiver(finding, waivers)
        if waiver is None:
            failures.append(
                f"unwaived license finding: {describe(finding)}; add a waiver "
                "entry to .license-waivers.json or remove the dependency"
            )
            continue
        if waiver["license"] != finding["license"]:
            failures.append(
                f"waiver license mismatch: {describe(finding)} is covered only "
                f"for {waiver['license']}; update the waiver entry"
            )
            continue
        if waiver["expires"] < today:
            continue
        warnings.append(
            f"waived license finding: {describe(finding)} covered by waiver "
            f"(reviewer {waiver['reviewer']}, expires {waiver['expires']})"
        )

    if sbom_data is None:
        warnings.append(
            "stale-waiver check ran against the Trivy report only (no --sbom); "
            "a waiver for a dependency Trivy did not report cannot be proven stale"
        )
    return failures, warnings


def main(argv=None):
    """CLI entry point."""
    parser = argparse.ArgumentParser(
        description="Enforce the Sovereign Tagger SBOM license policy."
    )
    parser.add_argument("--trivy", required=True, help="Trivy JSON report")
    parser.add_argument(
        "--waivers", required=True, help="Waiver file (.license-waivers.json)"
    )
    parser.add_argument(
        "--sbom",
        default=None,
        help="CycloneDX SBOM JSON; when given, every waiver PURL must appear in it",
    )
    parser.add_argument(
        "--today",
        default=None,
        help="Override the expiry reference date (YYYY-MM-DD); tests only",
    )
    args = parser.parse_args(argv)

    try:
        if args.today is not None:
            today = date.fromisoformat(args.today)
        else:
            today = date.today()
    except ValueError:
        print(f"error: --today is not an ISO-8601 date: {args.today!r}", file=sys.stderr)
        return 2

    try:
        trivy_data = load_json(args.trivy, "Trivy report")
        waivers = load_waivers(args.waivers)
        sbom_data = load_json(args.sbom, "SBOM") if args.sbom else None
    except ValueError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2
    if not isinstance(trivy_data, dict):
        print("error: Trivy report must be a JSON object", file=sys.stderr)
        return 2
    if sbom_data is not None and not isinstance(sbom_data, dict):
        print("error: SBOM must be a JSON object", file=sys.stderr)
        return 2

    failures, warnings = check_policy(trivy_data, waivers, sbom_data, today)
    for warning in warnings:
        print(f"::warning::{warning}")
    if failures:
        for failure in failures:
            print(f"::error::{failure}")
        print(
            f"license policy FAILED: {len(failures)} violation(s), "
            f"{len(warnings)} waived finding(s)"
        )
        return 1
    print(
        f"license policy passed: {len(warnings)} waived finding(s), "
        "no violations"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
