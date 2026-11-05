#!/usr/bin/env python
"""Telecharge la toolchain TADBIRI (Flutter, JDK, Git, Android cmdline-tools).

Reprise automatique via HTTP Range, retries, verification de taille.
Sortie : .toolchain/downloads/
"""
from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(ROOT, ".toolchain", "downloads")
UA = {"User-Agent": "TADBIRI-toolchain-setup/1.0"}

FLUTTER_VERSION = "3.47.9"
FLUTTER_URL = (
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/"
    f"flutter_windows_{FLUTTER_VERSION}-stable.zip"
)
ADOPTIUM_URL = (
    "https://api.adoptium.net/v3/binary/latest/21/ga/windows/x64/jdk/hotspot/normal/eclipse?project=jdk"
)
ANDROID_CMDLINE_URL = (
    "https://dl.google.com/android/repository/commandlinetools-win-13114758_latest.zip"
)


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def resolve_mingit_url() -> str | None:
    """Trouve l'asset MinGit 64-bit du dernier release Git for Windows."""
    try:
        req = urllib.request.Request(
            "https://api.github.com/repos/git-for-windows/git/releases/latest",
            headers=UA,
        )
        with urllib.request.urlopen(req, timeout=30) as r:
            data = json.load(r)
        for asset in data.get("assets", []):
            name = asset.get("name", "")
            if name.startswith("MinGit-") and name.endswith("-64-bit.zip"):
                return asset["browser_download_url"]
        log("AVERTISSEMENT: aucun asset MinGit trouve dans le release Git")
    except Exception as exc:  # noqa: BLE001 - on degrade proprement
        log(f"AVERTISSEMENT: resolution MinGit impossible ({exc})")
    return None


def remote_size(url: str) -> int | None:
    try:
        req = urllib.request.Request(url, headers={**UA, "Range": "bytes=0-0"})
        with urllib.request.urlopen(req, timeout=30) as r:
            cr = r.headers.get("Content-Range")  # bytes 0-0/12345
            if cr and "/" in cr:
                total = cr.rsplit("/", 1)[1]
                if total.isdigit():
                    return int(total)
    except Exception:  # noqa: BLE001
        return None
    return None


def download(url: str, filename: str, expected: int | None = None) -> bool:
    os.makedirs(DEST, exist_ok=True)
    path = os.path.join(DEST, filename)
    part = path + ".part"
    size_file = path + ".size"

    # La taille attendue est memorisee : une coupure DNS ne doit pas empecher de verifier
    # l'integrite d'un telechargement deja termine.
    if expected is None and os.path.exists(size_file):
        try:
            expected = int(open(size_file).read().strip())
        except (OSError, ValueError):
            expected = None

    if os.path.exists(path):
        size = os.path.getsize(path)
        if expected is None or size == expected:
            log(f"OK (deja present) {filename} ({size / 1048576:.1f} MB)")
            return True
        log(f"Taille incorrecte pour {filename} ({size} != {expected}), reprise")
        os.replace(path, part)

    attempt = 0
    max_attempts = 80
    while attempt < max_attempts:
        attempt += 1
        have = os.path.getsize(part) if os.path.exists(part) else 0
        if expected is not None and have >= expected:
            os.replace(part, path)
            log(f"OK {filename} ({have / 1048576:.1f} MB)")
            return True
        headers = dict(UA)
        if have:
            headers["Range"] = f"bytes={have}-"
        try:
            req = urllib.request.Request(url, headers=headers)
            with urllib.request.urlopen(req, timeout=45) as r:
                mode = "ab" if have and r.status == 206 else "wb"
                if mode == "wb":
                    have = 0
                total = expected
                cr = r.headers.get("Content-Range")
                if cr and "/" in cr and cr.rsplit("/", 1)[1].isdigit():
                    total = int(cr.rsplit("/", 1)[1])
                start = time.time()
                last = 0.0
                if total:
                    try:
                        with open(size_file, "w") as sf:
                            sf.write(str(total))
                    except OSError:
                        pass
                with open(part, mode) as f:
                    while True:
                        chunk = r.read(1024 * 256)
                        if not chunk:
                            break
                        f.write(chunk)
                        have += len(chunk)
                        now = time.time()
                        if now - last > 10:
                            last = now
                            speed = have / max(now - start, 0.001) / 1048576
                            pct = f"{have / total * 100:5.1f}%" if total else "  ?  "
                            log(f"  {filename}: {have / 1048576:7.1f} MB {pct} @ {speed:5.2f} MB/s")
            size = os.path.getsize(part)
            if total and size < total:
                log(f"  {filename}: incomplet ({size}/{total}), reprise")
                continue
            os.replace(part, path)
            log(f"OK {filename} ({size / 1048576:.1f} MB)")
            return True
        except Exception as exc:  # noqa: BLE001
            log(f"  ECHEC tentative {attempt} {filename}: {exc}")
            time.sleep(min(3 * attempt, 15))
    return False


def main() -> int:
    os.makedirs(DEST, exist_ok=True)
    jobs: list[tuple[str, str, int | None]] = []

    log(f"Flutter {FLUTTER_VERSION}")
    jobs.append((FLUTTER_URL, f"flutter_windows_{FLUTTER_VERSION}-stable.zip", remote_size(FLUTTER_URL)))

    mingit = resolve_mingit_url()
    if mingit:
        log(f"Git MinGit: {mingit.rsplit('/', 1)[-1]}")
        jobs.append((mingit, "mingit.zip", remote_size(mingit)))
    else:
        log("MinGit indisponible - Git devra etre installe manuellement")

    jobs.append((ADOPTIUM_URL, "jdk21.zip", remote_size(ADOPTIUM_URL)))
    jobs.append((ANDROID_CMDLINE_URL, "commandlinetools-win.zip", remote_size(ANDROID_CMDLINE_URL)))

    failed = []
    for url, name, size in jobs:
        log(f"--- {name} (~{(size or 0) / 1048576:.0f} MB)")
        if not download(url, name, size):
            failed.append(name)

    if failed:
        log(f"ECHECS: {', '.join(failed)}")
        return 1
    log("TOUS LES TELECHARGEMENTS SONT TERMINES")
    return 0


if __name__ == "__main__":
    sys.exit(main())
