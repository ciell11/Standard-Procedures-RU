import struct
from typing import List, Tuple


class EcfgFile:
    """Lossless reader and writer for Godot 4 project.binary (ECFG)."""

    def __init__(self):
        self.entries: List[Tuple[str, bytes]] = []

    @classmethod
    def from_bytes(cls, data: bytes) -> "EcfgFile":
        if data[:4] != b"ECFG":
            raise ValueError(f"Not ECFG: {data[:4]!r}")
        obj = cls()
        count = struct.unpack_from("<I", data, 4)[0]
        pos = 8
        for _ in range(count):
            klen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            key = data[pos : pos + klen].decode("utf-8")
            pos += klen
            vlen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            val_raw = data[pos : pos + vlen]
            pos += vlen
            obj.entries.append((key, val_raw))
        if pos != len(data):
            raise ValueError(f"Trailing bytes in ECFG: {len(data) - pos}")
        return obj

    def set_string(self, key: str, value: str):
        # Variant::STRING = 4 (encode_variant: u32 type=4, u32 len, utf8 bytes, 4-byte pad)
        raw_s = value.encode("utf-8")
        pad = (4 - (len(raw_s) % 4)) % 4
        val_raw = struct.pack("<II", 4, len(raw_s)) + raw_s + (b"\x00" * pad)
        self._set_raw(key, val_raw)

    def set_packed_string_array(self, key: str, values: List[str]):
        # Variant::PACKED_STRING_ARRAY = 34 (in Godot 4 Variant::Type!)
        # Wait: let's verify exact Variant::Type ID of PackedStringArray from application/config/features!
        # Earlier we saw application/config/features had b'"\x00\x00\x00' = 0x22 = 34!
        buf = bytearray()
        buf.extend(struct.pack("<II", 34, len(values)))
        for s in values:
            raw_s = s.encode("utf-8")
            pad = (4 - (len(raw_s) % 4)) % 4
            buf.extend(struct.pack("<I", len(raw_s)))
            buf.extend(raw_s)
            buf.extend(b"\x00" * pad)
        self._set_raw(key, bytes(buf))

    def _set_raw(self, key: str, val_raw: bytes):
        for i, (k, _) in enumerate(self.entries):
            if k == key:
                self.entries[i] = (key, val_raw)
                return
        self.entries.append((key, val_raw))

    def to_bytes(self) -> bytes:
        buf = bytearray(b"ECFG")
        buf.extend(struct.pack("<I", len(self.entries)))
        for key, val_raw in self.entries:
            kb = key.encode("utf-8")
            buf.extend(struct.pack("<I", len(kb)))
            buf.extend(kb)
            buf.extend(struct.pack("<I", len(val_raw)))
            buf.extend(val_raw)
        return bytes(buf)
