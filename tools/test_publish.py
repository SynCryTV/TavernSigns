"""Offline release checks. No GitHub or CurseForge credentials required."""
import hashlib
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import zipfile

import publish

VERSIONS = [{"gameVersionTypeID": 517, "name": "12.1.7", "id": 101},
            {"gameVersionTypeID": 88568, "name": "1.60.1", "id": 202},
            {"gameVersionTypeID": 517, "name": "1.60.1", "id": 303}]
RELEASE = dict(tag_name="v1.3.0", draft=False, prerelease=False, body="Notes", id=1)


class Publishing(unittest.TestCase):
    def test_exact_flavor(self):
        for edition, expected in (("Retail", 101), ("Forever", 202)):
            meta = publish.metadata(edition, "v1.3.0", "Notes", VERSIONS)
            self.assertEqual(meta["gameVersions"], [expected])
            self.assertEqual(meta["changelog"], "Notes")
            self.assertEqual(meta["releaseType"], "release")
            with self.assertRaises(ValueError):
                publish.metadata(edition, "v1.3.0", "Notes", VERSIONS * 2)
            with self.assertRaises(ValueError):
                publish.metadata(edition, "v1.3.0", " ", VERSIONS)

    def test_reject_modified_assets(self):
        with tempfile.TemporaryDirectory() as work:
            a, b = [Path(work) / name for name in ("retail.zip", "forever.zip")]
            for p, interface in ((a, 120107), (b, 16001)):
                with zipfile.ZipFile(p, "w") as archive:
                    archive.writestr("TavernSigns/TavernSigns.toc", f"## Interface: {interface}")
            digest = "sha256:" + hashlib.sha256(a.read_bytes()).hexdigest()
            publish.verify_asset(a, digest, a)
            with self.assertRaises(ValueError):
                publish.verify_asset(a, digest, b)
            with self.assertRaises(ValueError):
                publish.verify_asset(a, "sha256:incorrect", a)

    def test_partial_retry(self):
        statuses = [dict(context="curseforge/v1.3.0/Retail", state="success", target_url="Retail")]
        with patch("builtins.print"), \
                patch.dict(os.environ, {"EXPECTED_TAG": "", "GITHUB_STEP_SUMMARY": os.devnull}), \
                patch.object(publish, "github", side_effect=[RELEASE, {"sha": "abc"}, statuses,
                                                              RELEASE, {}]) as gh, \
                patch.object(publish, "prepare_assets", return_value={"Forever": "forever.zip"}), \
                patch.object(publish, "curseforge", return_value=VERSIONS), \
                patch.object(publish, "upload", return_value=42) as upload:
            publish.sync()
            upload.assert_called_once()
            self.assertEqual(upload.call_args.args[0], "forever.zip")
            self.assertIn("context=curseforge/v1.3.0/Forever", gh.call_args.args)

    def test_preflight_before_either_upload(self):
        with patch.dict(os.environ, {"EXPECTED_TAG": ""}), \
                patch.object(publish, "github", side_effect=[RELEASE, {"sha": "abc"}, []]), \
                patch.object(publish, "prepare_assets"), \
                patch.object(publish, "curseforge", return_value=VERSIONS[:1]), \
                patch.object(publish, "upload") as upload:
            with self.assertRaises(ValueError):
                publish.sync()
            upload.assert_not_called()

    def test_skip_prerelease(self):
        with patch.object(publish, "github", return_value=dict(RELEASE, prerelease=True)), \
                patch.object(publish, "upload") as upload:
            with self.assertRaises(ValueError):
                publish.sync()
            upload.assert_not_called()
