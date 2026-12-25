"""Build the two CurseForge downloads and smoke-test each extracted addon."""
import argparse
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "TavernSigns"
EDITION = {"Retail": 120107, "Forever": 16001}
FILES = ["TavernSigns.toc", "Bindings.xml", "Catalog.lua", "EmoteData.lua", "Journal.lua",
         "Art/AlegreyaSC-Bold.ttf", "Art/alegreyasc-OFL.txt", "Art/Lato-Bold.ttf",
         "Art/lato-OFL.txt", "Art/Binding.tga", "Art/Sign.tga", "Art/Tavern.tga", "LICENSE"]


def build(out):
    toc = (SOURCE / FILES[0]).read_text(encoding="utf-8-sig")
    version, = re.findall(r"^## Version: (\d+\.\d+\.\d+)$", toc, re.M)
    line = "## Interface: " + ", ".join(map(str, EDITION.values()))
    if (toc.splitlines()[0] != line or toc.count("## Interface:") != 1
            or "## X-Curse-Project-ID: 1814332" not in toc.splitlines()):
        raise ValueError("Check the Tavern Signs manifests and CurseForge project")
    if f"\n## {version}\n" not in (ROOT / "CHANGELOG.md").read_text(encoding="utf-8"):
        raise ValueError("Missing version notes")
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        packages = []
        for edition, interface in EDITION.items():
            dest = Path(work) / edition
            package = Path(work) / f"TavernSigns-{version}-{edition}.zip"
            with zipfile.ZipFile(package, "w") as archive:
                for name in FILES:
                    data = ((ROOT if name == "LICENSE" else SOURCE) / name).read_bytes()
                    if name.endswith(".toc"):
                        data = toc.replace(line, f"## Interface: {interface}").encode("utf-8")
                    if name.endswith((".lua", ".xml", ".txt")):
                        data = data.replace(b"\r\n", b"\n")
                    item = zipfile.ZipInfo("TavernSigns/" + name, (2026, 12, 25, 0, 0, 0))
                    item.create_system, item.external_attr = 3, 0o100644 << 16
                    archive.writestr(item, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
            with zipfile.ZipFile(package) as archive:
                if archive.testzip() or archive.namelist() != ["TavernSigns/" + f for f in FILES]:
                    raise ValueError("Archive verification failed")
                archive.extractall(dest)
            subprocess.run([sys.executable, "-B", ROOT / "tools/smoke.py", dest], check=True)
            packages.append(package)
        for package in packages:
            data = package.read_bytes()
            (out / package.name).write_bytes(data)
            print(package.name, len(data), sha256(data).hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "build")
    build(parser.parse_args().out)
