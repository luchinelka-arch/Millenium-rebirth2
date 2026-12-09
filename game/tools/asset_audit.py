#!/usr/bin/env python3
"""Read-only asset inventory and size audit for Millennium Rebirth.

This tool never changes source assets. It reports byte sizes, image dimensions,
alpha presence where detectable, SHA-256 hashes, and exact duplicate groups.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import struct
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path


IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".svg", ".gif"}
AUDIO_EXTENSIONS = {".mp3", ".wav", ".ogg", ".flac", ".m4a"}


def image_info(path: Path) -> tuple[int | None, int | None, bool | None]:
    suffix = path.suffix.lower()
    try:
        data = path.read_bytes()
    except OSError:
        return None, None, None

    if suffix == ".png" and data[:8] == b"\x89PNG\r\n\x1a\n" and len(data) >= 26:
        width, height = struct.unpack(">II", data[16:24])
        color_type = data[25]
        has_alpha = color_type in (4, 6)
        offset = 8
        while offset + 8 <= len(data):
            size = int.from_bytes(data[offset:offset + 4], "big")
            chunk_type = data[offset + 4:offset + 8]
            if chunk_type == b"tRNS":
                has_alpha = True
                break
            offset += 12 + size
            if chunk_type == b"IEND":
                break
        return width, height, has_alpha

    if suffix in (".jpg", ".jpeg") and data[:2] == b"\xff\xd8":
        offset = 2
        sof_markers = {0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF}
        while offset + 4 < len(data):
            if data[offset] != 0xFF:
                offset += 1
                continue
            while offset < len(data) and data[offset] == 0xFF:
                offset += 1
            if offset >= len(data):
                break
            marker = data[offset]
            offset += 1
            if marker in (0xD8, 0xD9) or 0xD0 <= marker <= 0xD7:
                continue
            if offset + 2 > len(data):
                break
            length = int.from_bytes(data[offset:offset + 2], "big")
            if length < 2 or offset + length > len(data):
                break
            if marker in sof_markers and length >= 7:
                height = int.from_bytes(data[offset + 3:offset + 5], "big")
                width = int.from_bytes(data[offset + 5:offset + 7], "big")
                return width, height, False
            offset += length
        return None, None, False

    if suffix == ".webp" and data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        offset = 12
        while offset + 8 <= len(data):
            chunk = data[offset:offset + 4]
            length = int.from_bytes(data[offset + 4:offset + 8], "little")
            payload = data[offset + 8:offset + 8 + length]
            if chunk == b"VP8X" and len(payload) >= 10:
                alpha = bool(payload[0] & 0x10)
                width = 1 + int.from_bytes(payload[4:7], "little")
                height = 1 + int.from_bytes(payload[7:10], "little")
                return width, height, alpha
            offset += 8 + length + (length & 1)

    if suffix == ".svg":
        try:
            root = ET.fromstring(data)
            width_text = root.attrib.get("width", "").replace("px", "")
            height_text = root.attrib.get("height", "").replace("px", "")
            width = int(float(width_text)) if width_text else None
            height = int(float(height_text)) if height_text else None
            if (width is None or height is None) and "viewBox" in root.attrib:
                parts = root.attrib["viewBox"].replace(",", " ").split()
                if len(parts) == 4:
                    width = width or int(float(parts[2]))
                    height = height or int(float(parts[3]))
            return width, height, True
        except (ET.ParseError, ValueError, OSError):
            pass

    if suffix == ".gif" and data[:6] in (b"GIF87a", b"GIF89a") and len(data) >= 10:
        width, height = struct.unpack("<HH", data[6:10])
        return width, height, True

    return None, None, None


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def human_size(value: int) -> str:
    units = ("B", "KB", "MB", "GB")
    number = float(value)
    for unit in units:
        if number < 1024 or unit == units[-1]:
            return f"{number:.2f} {unit}"
        number /= 1024
    return f"{number:.2f} GB"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1] / "assets")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    root = args.root.resolve()
    output = args.output.resolve()
    if not root.is_dir():
        parser.error(f"asset root does not exist: {root}")

    files = sorted(path for path in root.rglob("*") if path.is_file() and not path.is_symlink())
    records = []
    by_ext: dict[str, int] = defaultdict(int)
    by_hash: dict[str, list[str]] = defaultdict(list)

    for path in files:
        relative = path.relative_to(root).as_posix()
        size = path.stat().st_size
        ext = path.suffix.lower() or "[no extension]"
        width, height, alpha = image_info(path) if ext in IMAGE_EXTENSIONS else (None, None, None)
        digest = sha256_file(path)
        by_ext[ext] += size
        by_hash[digest].append(relative)
        records.append({
            "path": relative,
            "extension": ext,
            "size_bytes": size,
            "width": width if width is not None else "",
            "height": height if height is not None else "",
            "has_alpha": alpha if alpha is not None else "",
            "sha256": digest,
        })

    output.mkdir(parents=True, exist_ok=True)
    csv_path = output / "asset_inventory.csv"
    with csv_path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(records[0].keys()) if records else
                                ["path", "extension", "size_bytes", "width", "height", "has_alpha", "sha256"])
        writer.writeheader()
        writer.writerows(records)

    total_bytes = sum(item["size_bytes"] for item in records)
    image_bytes = sum(by_ext.get(ext, 0) for ext in IMAGE_EXTENSIONS)
    audio_bytes = sum(by_ext.get(ext, 0) for ext in AUDIO_EXTENSIONS)
    largest = sorted(records, key=lambda item: int(item["size_bytes"]), reverse=True)[:30]
    duplicate_groups = [paths for paths in by_hash.values() if len(paths) > 1]

    lines = [
        "# Millennium Rebirth — read-only asset audit",
        "",
        f"- Asset root: `{root}`",
        f"- Files scanned: **{len(records)}**",
        f"- Total: **{human_size(total_bytes)}**",
        f"- Image assets: **{human_size(image_bytes)}**",
        f"- Audio assets: **{human_size(audio_bytes)}**",
        f"- Exact duplicate groups: **{len(duplicate_groups)}**",
        "",
        "## Size by extension",
        "",
        "| Extension | Bytes | Size |",
        "|---|---:|---:|",
    ]
    for ext, size in sorted(by_ext.items(), key=lambda pair: pair[1], reverse=True):
        lines.append(f"| `{ext}` | {size} | {human_size(size)} |")
    lines += ["", "## Largest assets", "", "| File | Bytes | Size | Dimensions | Alpha |", "|---|---:|---:|---:|---|"]
    for item in largest:
        dimensions = f"{item['width']}×{item['height']}" if item["width"] and item["height"] else "—"
        alpha = str(item["has_alpha"]) if item["has_alpha"] != "" else "—"
        lines.append(f"| `{item['path']}` | {item['size_bytes']} | {human_size(item['size_bytes'])} | {dimensions} | {alpha} |")
    lines += ["", "## Exact duplicate candidates", ""]
    if duplicate_groups:
        for group in duplicate_groups:
            lines.append("- " + ", ".join(f"`{name}`" for name in group))
    else:
        lines.append("No byte-identical duplicates found.")
    lines += [
        "",
        "This report is read-only. It does not convert, resize, delete, or overwrite any asset.",
        "A duplicate group is a review candidate only; references must be checked before removal.",
        "",
    ]
    (output / "asset_audit.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"ASSET_AUDIT_SUMMARY files={len(records)} total_bytes={total_bytes} "
          f"image_bytes={image_bytes} audio_bytes={audio_bytes} exact_duplicate_groups={len(duplicate_groups)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
