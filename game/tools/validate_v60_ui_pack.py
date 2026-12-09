#!/usr/bin/env python3
"""Validate the V60 UI image pack before importing it into Godot.

Uses only Python's standard library. The validator is read-only: it does not
extract, rewrite, resize, convert, or otherwise modify the supplied archive.
"""
from __future__ import annotations

import argparse
import re
import struct
import sys
import zipfile
import zlib
from pathlib import PurePosixPath
from typing import NamedTuple

ACHIEVEMENT_PREFIX = "achievement_icons/achievement_"
SLOT_NAMES = ("amulet", "armor", "ring", "rune", "weapon")
DECOR_NAMES = (
    "bracket_set.png",
    "corner_gold_tl.png",
    "corner_gold_tr.png",
    "corner_violet_tl.png",
    "corner_violet_tr.png",
    "divider_gold_short.png",
    "divider_silver_center.png",
    "divider_violet_center.png",
    "gem_medallions.png",
    "rune_gems_small.png",
    "vertical_ornament_left.png",
    "vertical_ornament_right.png",
)
README_NAME = "README_RU.md"


class ImageInfo(NamedTuple):
    width: int
    height: int
    has_alpha: bool
    format: str


class ValidationError(Exception):
    pass


def expected_achievement_slugs(catalog_path: str) -> set[str]:
    try:
        with open(catalog_path, "r", encoding="utf-8") as catalog_file:
            text = catalog_file.read()
    except OSError as exc:
        raise ValidationError(f"cannot read game catalog {catalog_path}: {exc}") from exc

    match = re.search(
        r"const\s+ACHIEVEMENTS\s*:=\s*\{(.*?)^\}",
        text,
        flags=re.MULTILINE | re.DOTALL,
    )
    if match is None:
        raise ValidationError("could not find const ACHIEVEMENTS dictionary in game catalog")

    ids = re.findall(r'^\s*"([^"\n]+)"\s*:', match.group(1), flags=re.MULTILINE)
    if not ids:
        raise ValidationError("ACHIEVEMENTS dictionary is empty or could not be parsed")
    if len(ids) != len(set(ids)):
        raise ValidationError("ACHIEVEMENTS contains duplicate IDs")

    # The art brief intentionally provides one shared 'friend' emblem for both
    # the 'friend' and 'companion_1' achievement IDs.
    if "companion_1" not in ids or "friend" not in ids:
        raise ValidationError("expected shared mapping companion_1 -> friend is missing")
    slugs = set(ids)
    slugs.discard("companion_1")
    if len(ids) != 44 or len(slugs) != 43:
        raise ValidationError(
            f"expected 44 achievement IDs and 43 unique image slugs; "
            f"got {len(ids)} IDs and {len(slugs)} slugs"
        )
    return slugs


def _read_png(data: bytes, label: str) -> ImageInfo:
    signature = b"\x89PNG\r\n\x1a\n"
    if not data.startswith(signature):
        raise ValidationError(f"{label}: PNG signature is invalid")

    offset = len(signature)
    ihdr: tuple[int, int, int, int, int, int, int] | None = None
    palette_seen = False
    transparency_seen = False
    idat_parts: list[bytes] = []
    idat_started = False
    idat_ended = False
    iend_seen = False

    while offset < len(data):
        if offset + 12 > len(data):
            raise ValidationError(f"{label}: truncated PNG chunk header")
        length = struct.unpack_from(">I", data, offset)[0]
        chunk_type = data[offset + 4:offset + 8]
        start = offset + 8
        end = start + length
        crc_end = end + 4
        if crc_end > len(data):
            raise ValidationError(f"{label}: truncated {chunk_type!r} chunk")
        chunk_data = data[start:end]
        stored_crc = struct.unpack_from(">I", data, end)[0]
        actual_crc = zlib.crc32(chunk_type)
        actual_crc = zlib.crc32(chunk_data, actual_crc) & 0xFFFFFFFF
        if stored_crc != actual_crc:
            raise ValidationError(f"{label}: CRC mismatch in {chunk_type.decode('latin1')} chunk")

        if offset == len(signature) and chunk_type != b"IHDR":
            raise ValidationError(f"{label}: IHDR is not the first chunk")
        if chunk_type == b"IHDR":
            if ihdr is not None or length != 13:
                raise ValidationError(f"{label}: invalid or repeated IHDR")
            ihdr = struct.unpack(">IIBBBBB", chunk_data)
        elif chunk_type == b"PLTE":
            palette_seen = True
        elif chunk_type == b"tRNS":
            transparency_seen = True
        elif chunk_type == b"IDAT":
            if idat_ended:
                raise ValidationError(f"{label}: IDAT chunks are not consecutive")
            idat_started = True
            idat_parts.append(chunk_data)
        else:
            if idat_started and chunk_type != b"IEND":
                idat_ended = True
        if chunk_type == b"IEND":
            if length != 0:
                raise ValidationError(f"{label}: IEND must be empty")
            iend_seen = True
            offset = crc_end
            break
        offset = crc_end

    if ihdr is None or not iend_seen:
        raise ValidationError(f"{label}: missing IHDR or IEND")
    if offset != len(data):
        raise ValidationError(f"{label}: unexpected trailing bytes after IEND")

    width, height, bit_depth, color_type, compression, filtering, interlace = ihdr
    if width <= 0 or height <= 0:
        raise ValidationError(f"{label}: PNG dimensions must be positive")
    if compression != 0 or filtering != 0 or interlace not in (0, 1):
        raise ValidationError(f"{label}: unsupported PNG encoding flags")
    if color_type not in (0, 2, 3, 4, 6):
        raise ValidationError(f"{label}: unsupported PNG color type {color_type}")
    allowed_depths = {
        0: (1, 2, 4, 8, 16),
        2: (8, 16),
        3: (1, 2, 4, 8),
        4: (8, 16),
        6: (8, 16),
    }
    if bit_depth not in allowed_depths[color_type]:
        raise ValidationError(f"{label}: invalid bit depth {bit_depth} for color type {color_type}")
    if color_type == 3 and not palette_seen:
        raise ValidationError(f"{label}: indexed PNG has no PLTE palette")
    if not idat_parts:
        raise ValidationError(f"{label}: PNG has no image data")

    # Verify the compressed pixel stream too, not just its ZIP CRC and PNG chunks.
    try:
        inflater = zlib.decompressobj()
        for part in idat_parts:
            inflater.decompress(part)
        inflater.flush()
        if not inflater.eof or inflater.unused_data:
            raise ValidationError(f"{label}: PNG zlib stream is incomplete or has trailing data")
    except zlib.error as exc:
        raise ValidationError(f"{label}: invalid PNG image data ({exc})") from exc

    has_alpha = color_type in (4, 6) or transparency_seen
    return ImageInfo(width, height, has_alpha, "PNG")


def _read_jpeg(data: bytes, label: str) -> ImageInfo:
    if len(data) < 4 or data[:2] != b"\xff\xd8" or data[-2:] != b"\xff\xd9":
        raise ValidationError(f"{label}: JPEG SOI/EOI markers are missing")

    sof_markers = {
        0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7,
        0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF,
    }
    offset = 2
    dimensions = None
    saw_scan = False
    while offset < len(data) - 2:
        if data[offset] != 0xFF:
            raise ValidationError(f"{label}: malformed JPEG marker stream")
        while offset < len(data) and data[offset] == 0xFF:
            offset += 1
        if offset >= len(data):
            break
        marker = data[offset]
        offset += 1
        if marker == 0xDA:
            saw_scan = True
            break
        if marker in (0xD8, 0xD9) or 0xD0 <= marker <= 0xD7 or marker == 0x01:
            continue
        if offset + 2 > len(data):
            raise ValidationError(f"{label}: truncated JPEG segment length")
        segment_length = int.from_bytes(data[offset:offset + 2], "big")
        if segment_length < 2 or offset + segment_length > len(data):
            raise ValidationError(f"{label}: invalid JPEG segment length")
        if marker in sof_markers:
            if segment_length < 7:
                raise ValidationError(f"{label}: truncated JPEG SOF segment")
            height = int.from_bytes(data[offset + 3:offset + 5], "big")
            width = int.from_bytes(data[offset + 5:offset + 7], "big")
            dimensions = (width, height)
        offset += segment_length

    if not saw_scan or dimensions is None:
        raise ValidationError(f"{label}: JPEG dimensions or scan data are missing")
    width, height = dimensions
    if width <= 0 or height <= 0:
        raise ValidationError(f"{label}: JPEG dimensions must be positive")
    return ImageInfo(width, height, False, "JPEG")


def image_info(data: bytes, label: str) -> ImageInfo:
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return _read_png(data, label)
    if data.startswith(b"\xff\xd8"):
        return _read_jpeg(data, label)
    raise ValidationError(f"{label}: file is not a supported PNG/JPEG image")


def validate_archive(archive_path: str, catalog_path: str) -> tuple[int, int]:
    slugs = expected_achievement_slugs(catalog_path)
    expected_paths = {f"{ACHIEVEMENT_PREFIX}{slug}.png" for slug in slugs}
    expected_paths.update(f"inventory_v60/empty_{slot}.png" for slot in SLOT_NAMES)
    expected_paths.update({
        "inventory_v60/inventory_background.png",
        "inventory_v60/runi_inventory.png",
    })
    expected_paths.update(f"decor_v60/{name}" for name in DECOR_NAMES)
    expected_paths.add(README_NAME)

    try:
        archive = zipfile.ZipFile(archive_path, "r")
    except (OSError, zipfile.BadZipFile) as exc:
        raise ValidationError(f"cannot open ZIP archive: {exc}") from exc

    with archive:
        bad_member = archive.testzip()
        if bad_member is not None:
            raise ValidationError(f"ZIP CRC validation failed for {bad_member}")

        infos = [entry for entry in archive.infolist() if not entry.is_dir()]
        names = [entry.filename for entry in infos]
        if len(names) != len(set(names)):
            raise ValidationError("ZIP contains duplicate member paths")
        for name in names:
            path = PurePosixPath(name)
            if path.is_absolute() or ".." in path.parts or "\\" in name:
                raise ValidationError(f"unsafe archive member path: {name}")

        actual_paths = set(names)
        missing = sorted(expected_paths - actual_paths)
        unexpected = sorted(actual_paths - expected_paths)
        if missing or unexpected:
            parts = []
            if missing:
                parts.append("missing: " + ", ".join(missing))
            if unexpected:
                parts.append("unexpected: " + ", ".join(unexpected))
            raise ValidationError("archive manifest mismatch; " + "; ".join(parts))

        def check_png(path: str, size: tuple[int, int], require_alpha: bool) -> None:
            info = image_info(archive.read(path), path)
            if info.format != "PNG":
                raise ValidationError(f"{path}: expected PNG, got {info.format}")
            if (info.width, info.height) != size:
                raise ValidationError(
                    f"{path}: expected {size[0]}x{size[1]}, got {info.width}x{info.height}"
                )
            if require_alpha and not info.has_alpha:
                raise ValidationError(f"{path}: transparency channel is required")

        for slug in sorted(slugs):
            check_png(f"{ACHIEVEMENT_PREFIX}{slug}.png", (128, 128), True)

        for slot in SLOT_NAMES:
            check_png(f"inventory_v60/empty_{slot}.png", (64, 64), True)

        check_png("inventory_v60/runi_inventory.png", (360, 630), True)
        background = image_info(
            archive.read("inventory_v60/inventory_background.jpg"),
            "inventory_v60/inventory_background.jpg",
        )
        if background != ImageInfo(1920, 1080, False, "PNG"):
            raise ValidationError(
                "inventory_v60/inventory_background.jpg: expected opaque PNG 1920x1080"
            )

        for name in DECOR_NAMES:
            path = f"decor_v60/{name}"
            info = image_info(archive.read(path), path)
            if info.format != "PNG" or not info.has_alpha:
                raise ValidationError(f"{path}: transparent PNG is required")

        readme = archive.read(README_NAME).decode("utf-8-sig", errors="strict")
        if "companion_1" not in readme or "friend" not in readme:
            raise ValidationError("README_RU.md must document the companion_1 -> friend alias")

    return len(slugs), len(expected_paths)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", required=True, help="Path to v60_ui_pack.zip")
    parser.add_argument(
        "--catalog",
        default="game/scripts/data/game_catalog.gd",
        help="Path to the project's game_catalog.gd",
    )
    args = parser.parse_args()

    try:
        icon_count, file_count = validate_archive(args.archive, args.catalog)
    except (ValidationError, UnicodeError, OSError, zipfile.BadZipFile) as exc:
        print(f"V60_UI_PACK_VALIDATION_FAILED: {exc}", file=sys.stderr)
        return 1

    print(
        f"V60_UI_PACK_VALIDATION_SUMMARY passed=1 failed=0 "
        f"achievement_icons={icon_count} files={file_count} companion_1_alias=friend"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
