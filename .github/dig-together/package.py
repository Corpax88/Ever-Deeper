"""Rebuild the Dig Together shortcut from the verified DEV15.75 distribution."""
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
from tempfile import TemporaryDirectory
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / ".github/five-mods"))
from pack_helpers import identity, unpack

baseline_sha = "db0c08c75d373d370e93748431a8c15b2b404c6875cc6be5f208da13794f6714"
web = (
    "index.html", "index.js", "index.wasm", "index.pck", "index.png",
    "index.icon.png", "index.apple-touch-icon.png", "index.audio.worklet.js",
    "index.audio.position.worklet.js",
)


def import_icon(replacements):
    icon = "assets/companion/dig-together.png"
    with TemporaryDirectory(prefix="ever-deeper-icon-") as directory:
        project = Path(directory)
        (project / "project.godot").write_text(
            '[application]\nconfig/name="Ever-Deeper icon import"\n'
            '[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
        )
        destination = project / icon
        destination.parent.mkdir(parents=True)
        shutil.copyfile(root / icon, destination)
        shutil.copyfile(root / (icon + ".import"), project / (icon + ".import"))
        subprocess.run(
            [os.environ.get("GODOT_BIN", "godot"), "--headless", "--editor",
             "--path", str(project), "--import"], check=True, timeout=90,
        )
        metadata = (project / (icon + ".import")).read_text()
        resource_path = re.search(r'^path="res://([^"]+)"$', metadata, re.MULTILINE)[1]
        replacements[icon + ".import"] = metadata.encode()
        replacements[resource_path] = (project / resource_path).read_bytes()


def main(baseline, output):
    output.mkdir(parents=True, exist_ok=True)
    original = baseline.read_bytes()
    assert hashlib.sha256(original).hexdigest() == baseline_sha, "Requires the public DEV15.75 pack"
    base, entries = unpack(original)

    def raw(name):
        offset, size, *_ = entries[name]
        return original[base + offset:base + offset + size]

    replacements = {}
    for path in (
        "scripts/ui/premium_menu.gd",
        "scripts/ui/premium_hud.gd",
        "scripts/companion/companion_interface.gd",
        "scripts/companion/companion_journal.gd",
        "scripts/companion/mole_skills.gd",
        "scripts/companion/mole_companion.gd",
    ):
        replacements[path] = (root / path).read_bytes()
        if path + ".remap" in entries:
            replacements[path + ".remap"] = f'[remap]\npath="res://{path}"\n'.encode()

    import_icon(replacements)

    data = bytearray(original[:base])
    directory = {}
    for name in sorted(set(entries) | set(replacements)):
        payload = replacements[name] if name in replacements else raw(name)
        data += b"\0" * (-len(data) % 32)
        directory[name] = (len(data) - base, len(payload), hashlib.md5(payload).digest(), 0)
        data += payload
    struct.pack_into("<Q", data, 32, len(data))
    data += struct.pack("<I", len(directory))
    for name, entry in directory.items():
        key = name.encode()
        key += b"\0" * (-len(key) % 4)
        data += struct.pack("<I", len(key)) + key + struct.pack("<QQ16sI", *entry)
    out_base, out_entries = unpack(data)
    assert set(out_entries) == set(directory)
    for name, (offset, size, *_rest) in out_entries.items():
        expected = replacements[name] if name in replacements else raw(name)
        assert data[out_base + offset:out_base + offset + size] == expected, name
    (output / "index.pck").write_bytes(data)
    for name in web:
        if name != "index.pck":
            shutil.copyfile(baseline.parent / name, output / name)
    html_path = output / "index.html"
    html = html_path.read_text()
    config = re.search(r"const GODOT_CONFIG = (\{[^\r\n]+\});", html)
    assert config
    values = json.loads(config[1])
    assert not values["args"]
    values["fileSizes"]["index.pck"] = len(data)
    html_path.write_text(html[:config.start(1)] + json.dumps(values, separators=(",", ":")) + html[config.end(1):])
    manifest = {name: identity(output / name) for name in web}
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    receipt = {
        "source": os.environ.get("GITHUB_SHA"),
        "version": "1.0.0-dev.15.76",
        "baseline_pck": identity(baseline),
        "replaced": sorted(replacements),
        "retained_payloads_verified": True,
        "files": manifest,
    }
    (output / "qa-build-receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    print("Verified DEV15.76 candidate", manifest["index.pck"])


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
