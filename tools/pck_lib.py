import hashlib
import os
import struct
from dataclasses import dataclass
from typing import Dict, List, Optional


@dataclass
class PckEntry:
    path: str
    offset: int
    size: int
    md5: bytes
    flags: int


class GodotPck:
    """Reader and writer for Godot 4 PCK v2/v3/v4 archives."""

    def __init__(self, pck_path: str):
        self.pck_path = pck_path
        self.version = 0
        self.major = 0
        self.minor = 0
        self.patch = 0
        self.flags = 0
        self.files_base = 0
        self.dir_offset = 0
        self.reserved = b""
        self.entries: List[PckEntry] = []
        self.by_path: Dict[str, PckEntry] = {}
        self._load()

    def _load(self):
        with open(self.pck_path, "rb") as f:
            magic = f.read(4)
            if magic != b"GDPC":
                raise ValueError(f"Not a Godot PCK: {magic!r}")
            self.version, self.major, self.minor, self.patch = struct.unpack("<4I", f.read(16))
            if self.version >= 3:
                self.flags, self.files_base, self.dir_offset = struct.unpack("<IQQ", f.read(20))
                self.reserved = f.read(16 * 4)
                f.seek(self.dir_offset)
            elif self.version == 2:
                self.flags, self.files_base = struct.unpack("<IQ", f.read(12))
                self.reserved = f.read(16 * 4)
            else:
                self.reserved = f.read(16 * 4)

            file_count = struct.unpack("<I", f.read(4))[0]
            for _ in range(file_count):
                plen = struct.unpack("<I", f.read(4))[0]
                raw_path = f.read(plen)
                path = raw_path.decode("utf-8").rstrip("\x00")
                offset, size = struct.unpack("<QQ", f.read(16))
                md5 = f.read(16)
                fflags = struct.unpack("<I", f.read(4))[0] if self.version >= 2 else 0
                entry = PckEntry(path=path, offset=offset, size=size, md5=md5, flags=fflags)
                self.entries.append(entry)
                self.by_path[path] = entry

    def read_file(self, path: str) -> bytes:
        entry = self.by_path[path]
        abs_offset = (self.files_base + entry.offset) if (self.flags & 2) else entry.offset
        with open(self.pck_path, "rb") as f:
            f.seek(abs_offset)
            return f.read(entry.size)

    def write_patched(self, out_path: str, overrides: Dict[str, bytes], extra_files: Optional[Dict[str, bytes]] = None):
        """Write a valid PCK v4 with overridden and/or added files."""
        extra_files = extra_files or {}
        # Header layout for v3/v4:
        # 4 magic + 16 version + 4 flags + 8 files_base + 8 dir_offset + 64 reserved = 104 bytes
        # Wait: original files_base was 112 (aligned to 16 bytes!). Let's preserve exact files_base alignment.
        files_base = self.files_base
        header_pad = files_base - 104
        if header_pad < 0:
            raise ValueError(f"Unexpected files_base={files_base}")

        new_entries: List[PckEntry] = []

        with open(self.pck_path, "rb") as src, open(out_path, "wb") as dst:
            # Write placeholder header
            dst.write(b"\x00" * files_base)

            def align16():
                pos = dst.tell()
                rem = pos % 16
                if rem:
                    dst.write(b"\x00" * (16 - rem))

            for entry in self.entries:
                align16()
                rel_off = dst.tell() - files_base
                if entry.path in overrides:
                    data = overrides[entry.path]
                    md5 = hashlib.md5(data).digest()
                    dst.write(data)
                    new_entries.append(PckEntry(entry.path, rel_off, len(data), md5, entry.flags))
                else:
                    abs_off = (self.files_base + entry.offset) if (self.flags & 2) else entry.offset
                    src.seek(abs_off)
                    remaining = entry.size
                    while remaining > 0:
                        chunk = src.read(min(remaining, 1024 * 1024))
                        dst.write(chunk)
                        remaining -= len(chunk)
                    new_entries.append(PckEntry(entry.path, rel_off, entry.size, entry.md5, entry.flags))

            for path, data in extra_files.items():
                if path in self.by_path:
                    continue
                align16()
                rel_off = dst.tell() - files_base
                md5 = hashlib.md5(data).digest()
                dst.write(data)
                new_entries.append(PckEntry(path, rel_off, len(data), md5, 0))

            align16()
            dir_offset = dst.tell()
            dst.write(struct.pack("<I", len(new_entries)))
            for entry in new_entries:
                path_bytes = entry.path.encode("utf-8")
                # Pad path to 4-byte boundary (matching Godot's PackFile)
                pad_len = (4 - (len(path_bytes) % 4)) % 4
                if pad_len == 0:
                    # Check whether Godot pads exact multiples of 4 with 0 or 4
                    pass
                padded = path_bytes + (b"\x00" * pad_len)
                dst.write(struct.pack("<I", len(padded)))
                dst.write(padded)
                dst.write(struct.pack("<QQ", entry.offset, entry.size))
                dst.write(entry.md5)
                dst.write(struct.pack("<I", entry.flags))

            # Go back and write final header
            dst.seek(0)
            dst.write(b"GDPC")
            dst.write(struct.pack("<4I", self.version, self.major, self.minor, self.patch))
            dst.write(struct.pack("<IQQ", self.flags, files_base, dir_offset))
            dst.write(self.reserved)
            if header_pad > 0:
                dst.write(b"\x00" * header_pad)

    @staticmethod
    def create_patch_pck(out_path: str, files: Dict[str, bytes], template_pck: "GodotPck"):
        """Create a standalone small patch PCK matching the game's exact Godot PCK format."""
        files_base = template_pck.files_base
        header_pad = files_base - 104
        new_entries: List[PckEntry] = []

        with open(out_path, "wb") as dst:
            dst.write(b"\x00" * files_base)

            def align16():
                pos = dst.tell()
                rem = pos % 16
                if rem:
                    dst.write(b"\x00" * (16 - rem))

            for path, data in sorted(files.items()):
                align16()
                rel_off = dst.tell() - files_base
                md5 = hashlib.md5(data).digest()
                dst.write(data)
                new_entries.append(PckEntry(path, rel_off, len(data), md5, 0))

            align16()
            dir_offset = dst.tell()
            dst.write(struct.pack("<I", len(new_entries)))
            for entry in new_entries:
                path_bytes = entry.path.encode("utf-8")
                pad_len = (4 - (len(path_bytes) % 4)) % 4
                padded = path_bytes + (b"\x00" * pad_len)
                dst.write(struct.pack("<I", len(padded)))
                dst.write(padded)
                dst.write(struct.pack("<QQ", entry.offset, entry.size))
                dst.write(entry.md5)
                dst.write(struct.pack("<I", entry.flags))

            dst.seek(0)
            dst.write(b"GDPC")
            dst.write(struct.pack("<4I", template_pck.version, template_pck.major, template_pck.minor, template_pck.patch))
            dst.write(struct.pack("<IQQ", template_pck.flags, files_base, dir_offset))
            dst.write(template_pck.reserved)
            if header_pad > 0:
                dst.write(b"\x00" * header_pad)
