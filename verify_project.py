#!/usr/bin/env python3
"""Offline lint and Git history checks. CI additionally verifies real Xcode results."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import zlib

ROOT = Path(__file__).resolve().parent
TARGETS = ("App", "Core", "Widget", "Tests", "UITests")
WORKFLOWS = Path(".github/workflows")
SENSITIVE = re.compile(
    r"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----|"
    r"\b(?:gh[pousr]_|github_pat_|sk-[A-Za-z])[a-zA-Z0-9_-]{18,}|"
    r"\bAKIA[A-Z0-9]{16}\b|"
    r"\b(?:[0-9]{1,3}\.){3}[0-9]{1,3}\b|"
    r"""(?i:\b(?:password|token|secret|access[_-]?key|api[_-]?key)\b\s*[:=]\s*["'](?![$])[a-z0-9_+/.\-=!@#%]{6,}["'])"""
)
FORBIDDEN = re.compile(
    r"\b(?:UIScreen\s*\.\s*main|NavigationView|foregroundColor|unsafeBitCast)\b|"
    r"\b(?:try|as)\s*!(?!=)|[\w\]\)}>\"]!(?!=)|"
    r"\b(?:fatalError|preconditionFailure)\s*\("
)
PRIVATE_NAMES = {".env", "id_rsa", "id_ed25519", "credentials.json", ".netrc"}
PRIVATE_SUFFIX = {".p12", ".p8", ".pfx", ".key", ".pem", ".cer", ".mobileprovision", ".keychain-db"}
IGNORED = {".git", ".build", "DerivedData", "Generated", "__pycache__"}


def require(condition, message):
    if not condition:
        raise SystemExit("Verification failed: " + message)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def inspect_blob(path, data):
    name = path.name.lower()
    require(path.suffix.lower() not in PRIVATE_SUFFIX and name not in PRIVATE_NAMES and
            not name.startswith(".env."), f"disallowed private file {path}")
    require(not SENSITIVE.search(str(path)), "possible sensitive value in filename")
    require(not SENSITIVE.search(data.decode("utf-8", "ignore")), f"possible sensitive value in {path}")


def history():
    require((ROOT / ".git").exists(), "no Git history available")
    shallow = subprocess.check_output(["git", "rev-parse", "--is-shallow-repository"], text=True)
    require(shallow.strip() == "false", "complete history required")
    listing = subprocess.check_output(["git", "rev-list", "--objects", "--all"], text=True)
    checked = 0
    with subprocess.Popen(["git", "cat-file", "--batch"], stdin=subprocess.PIPE,
                          stdout=subprocess.PIPE) as git:
        for line in listing.splitlines():
            obj, _, name = line.partition(" ")
            git.stdin.write((obj + "\n").encode())
            git.stdin.flush()
            _, kind, size = git.stdout.readline().split()
            data = git.stdout.read(int(size))
            require(git.stdout.read(1) == b"\n", "history read error")
            if kind == b"blob":
                inspect_blob(Path(name), data)
                checked += 1
            elif kind in (b"commit", b"tag"):
                inspect_blob(Path(obj), data)
        git.stdin.close()
        require(git.wait() == 0 and checked > 0, "incomplete history scan")
    print(f"Inspected {checked} distinct Git blobs for common credential patterns and IPv4 addresses.")


def png_metadata(path):
    with path.open("rb") as f:
        require(f.read(8) == b"\x89PNG\r\n\x1a\n", f"expected PNG {path.name}")
        header, transparent = None, False
        compressed = bytearray()
        while True:
            record = f.read(8)
            require(len(record) == 8, f"incomplete PNG {path.name}")
            length, chunk = struct.unpack(">I4s", record)
            require(length < 80_000_000, "unexpected PNG chunk length")
            payload = f.read(length)
            require(len(payload) == length and f.read(4) == struct.pack(">I", zlib.crc32(chunk + payload)),
                    f"damaged PNG {path.name}")
            if header is None:
                require(chunk == b"IHDR" and length == 13, "missing PNG header")
                header = payload
            elif chunk == b"IDAT":
                compressed.extend(payload)
            elif chunk == b"tRNS":
                transparent = True
            elif chunk == b"IEND":
                require(not f.read(1), "trailing PNG data")
                break
    size = struct.unpack(">II", header[:8])
    channels = {2: 3, 6: 4}.get(header[9])
    require(channels and header[8] in (8, 16) and header[10:] == bytes(3),
            f"unsupported PNG encoding {path.name}")
    expected = (size[0] * channels * (header[8] // 8) + 1) * size[1]
    require(0 < expected <= 140_000_000, "unexpected PNG dimensions")
    decoder = zlib.decompressobj()
    scanlines = decoder.decompress(compressed, expected + 1)
    require(decoder.eof and len(scanlines) == expected and not decoder.unused_data,
            f"truncated or malformed PNG {path.name}")
    return size, channels == 3 and not transparent, hashlib.sha256(scanlines).digest()


def source_checks():
    files = []
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in IGNORED and not d.endswith(".xcodeproj")]
        for item in dirs + names:
            require(not (Path(base) / item).is_symlink(), "source tree contains a symlink")
        for name in names:
            path = (Path(base) / name).relative_to(ROOT)
            inspect_blob(path, path.read_bytes())
            files.append(path)
    for item in ("project.yml", "ROADMAP.md", "EVOLUTION_LOG.md", "BUILD.md",
                 WORKFLOWS / "verify.yml", WORKFLOWS / "testflight.yml"):
        require(Path(item).is_file(), f"missing {item}")
    spec = Path("project.yml").read_text()
    for entry in ("SWIFT_VERSION: \"5.0\"", "SWIFT_STRICT_CONCURRENCY: complete",
                  "IPHONEOS_DEPLOYMENT_TARGET: \"17.0\"", "com.kzg.ktimeline.widget",
                  "com.apple.widgetkit-extension", "KTimelineTests:", "KTimelineUITests:"):
        require(entry in spec, f"project.yml must include {entry}")
    require("packages:" not in spec, "external Swift dependencies require review")
    for folder in TARGETS:
        require(any(Path(folder).rglob("*.swift")), f"no Swift sources in {folder}")
    declarations = set()
    for path in files:
        if path.suffix != ".swift" or path.parts[0] not in TARGETS:
            continue
        text = path.read_text()
        code = re.sub(r'//[^\n]*|/\*.*?\*/|"(?:\\.|[^"\\])*"', " ", text, flags=re.S)
        match = FORBIDDEN.search(code)
        require(not match, f"unsafe Swift or deprecated API in {path}")
        require(not re.search(r"#000000\b|0x000000\b|\bColor\.black\b", text, re.I),
                f"pure black in {path}")
        if path.parts[0] == "Tests":
            declarations.update((path, i) for i in re.findall(r"\bfunc\s+(test\w+)\s*\(\s*\)", code))
    require(len(declarations) >= 100, f"only {len(declarations)} unit test declarations")
    icon = Path("App/Assets.xcassets/AppIcon.appiconset")
    entries = json.loads((icon / "Contents.json").read_text())["images"]
    images = [r for r in entries if r.get("size") == "1024x1024" and r.get("filename")]
    require(images, "missing 1024px application icon")
    for item in images:
        png = icon / item["filename"]
        size, opaque, _ = png_metadata(png)
        require(size == (1024, 1024) and opaque,
                "the 1024px app icon must be opaque RGB")
    print(f"Offline checks passed. Found {len(declarations)} unit test declarations. Tests not run by this check.")


def test_count(path, minimum):
    data = json.loads(path.read_text())
    require(data["result"] == "Passed" and data["passedTests"] == data["totalTestCount"]
            and data["passedTests"] >= minimum
            and all(data[k] == 0 for k in ("failedTests", "skippedTests", "expectedFailures")),
            f"incomplete or unsuccessful suite {path.stem}")
    return data["passedTests"]


def validate_images(root):
    images = {}
    unique = set()
    for path in sorted(root.glob("*.png")):
        require(re.fullmatch(r"KT-[A-Za-z0-9_.-]+\.png", path.name), "bad evidence name")
        (w, h), _, scan_hash = png_metadata(path)
        require(600 <= w < h <= 4000, f"unexpected screen dimensions {path.name}")
        unique.add(scan_hash)
        images[path.name] = digest(path)
    require(len(unique) >= 20, "fewer than 20 distinct simulator screenshots")
    return images


def collect(folder):
    source = folder / "attachments"
    output = folder / "review"
    output.mkdir(exist_ok=False)
    unit = test_count(folder / "KTimelineTests.json", 100)
    ui = test_count(folder / "KTimelineUITests.json", 1)
    for test in json.loads((source / "manifest.json").read_text()):
        for item in test["attachments"]:
            name = item["suggestedHumanReadableName"]
            if not name.startswith("KT-"):
                continue
            require(not item["isAssociatedWithFailure"], "failure attachment in evidence")
            filename = item["exportedFileName"]
            require(Path(filename).name == filename, "unsafe exported file path")
            name = re.sub(r"[^A-Za-z0-9_.-]", "-", name)
            dest = output / (name if name.endswith(".png") else name + ".png")
            require(not dest.exists(), f"duplicate screenshot name {dest.name}")
            shutil.copyfile(source / filename, dest)
    images = validate_images(output)
    manifest = output / "manifest.json"
    manifest.write_text(json.dumps({
        "commit": os.environ["GITHUB_SHA"], "run": os.environ["GITHUB_RUN_ID"],
        "attempt": os.environ["GITHUB_RUN_ATTEMPT"], "units": unit, "ui": ui,
        "device": "iPhone 17 Pro simulator / iOS 26.2", "images": images,
        "xcode": subprocess.check_output(["xcodebuild", "-version"], text=True).strip(),
        "generator": subprocess.check_output(["xcodegen", "--version"], text=True).strip(),
    }, indent=2, sort_keys=True) + "\n")
    summary = (f"Passed {unit} unit and {ui} UI tests. Review all {len(images)} simulator PNGs.\n\n"
               f"Manifest SHA-256 \x60{digest(manifest)}\x60\n")
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as out:
        out.write(summary)
    print(summary)


def review(folder):
    manifest = folder / "manifest.json"
    require(digest(manifest) == os.environ["REVIEW_DIGEST"], "reviewed manifest differs")
    data = json.loads(manifest.read_text())
    require(data["commit"] == os.environ["GITHUB_SHA"] and data["run"] == os.environ["VERIFY_RUN"]
            and data["attempt"] == os.environ["VERIFY_ATTEMPT"], "wrong source revision or verification run")
    require(data["units"] >= 100 and data["ui"] >= 1, "test thresholds not met")
    require(data["images"] == validate_images(folder), "screenshots differ from approved files")
    require({p.name for p in folder.iterdir()} == set(data["images"]) | {"manifest.json"},
            "unrecognized content in evidence")
    print("All hashes match the visual review attestation.")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    modes = cli.add_mutually_exclusive_group()
    modes.add_argument("--history", action="store_true")
    modes.add_argument("--collect", type=Path, help="CI results directory")
    modes.add_argument("--review", type=Path, help="authenticated workflow artifact")
    args = cli.parse_args()
    os.chdir(ROOT)
    if args.collect:
        collect(args.collect)
    elif args.review:
        review(args.review)
    else:
        source_checks()
        if args.history:
            history()
