import compression.zstd as zstd
import struct
from dataclasses import dataclass
from typing import Any, List, Tuple


# Standard Godot 4 Variant::Type (for encode_variant / decode_variant in GDSC)
V_NIL = 0
V_BOOL = 1
V_INT = 2
V_FLOAT = 3
V_STRING = 4
V_STRING_NAME = 21
V_NODE_PATH = 22

HEADER_DATA_FLAG_64 = 1 << 16


@dataclass
class GdcConstant:
    vtype_raw: int
    value: Any
    raw_bytes: bytes  # fallback exact bytes for lossless round-trip of non-string types


class GdcFile:
    """Lossless reader, inspector, and string-constant patcher for Godot 4 GDSC v101 bytecode."""

    def __init__(self):
        self.version = 101
        self.compressed = True
        self.identifiers: List[str] = []
        self.constants: List[GdcConstant] = []
        self.token_lines: List[Tuple[int, int]] = []
        self.token_columns: List[Tuple[int, int]] = []
        self.token_count = 0
        self.tokens_raw: bytes = b""
        self.has_columns = False
        self._tail_after_constants: bytes = b""

    @classmethod
    def from_bytes(cls, data: bytes) -> "GdcFile":
        if data[:4] != b"GDSC":
            raise ValueError(f"Not GDSC: {data[:4]!r}")
        obj = cls()
        obj.version, decomp_size = struct.unpack_from("<II", data, 4)
        if decomp_size == 0:
            obj.compressed = False
            raw = data[12:]
        else:
            obj.compressed = True
            raw = zstd.decompress(data[12:])
            if len(raw) != decomp_size:
                raise ValueError(f"Decompressed size mismatch: {len(raw)} vs {decomp_size}")

        id_cnt, const_cnt, tline_cnt, tok_cnt = struct.unpack_from("<4I", raw, 0)
        obj.token_count = tok_cnt
        pos = 16

        # Identifiers (UTF-32-LE XOR 0xb6)
        obj.identifiers = []
        for _ in range(id_cnt):
            ln = struct.unpack_from("<I", raw, pos)[0]
            pos += 4
            decoded = bytes(b ^ 0xB6 for b in raw[pos : pos + ln * 4]).decode("utf-32-le")
            pos += ln * 4
            obj.identifiers.append(decoded)

        # Constants (Godot encode_variant)
        obj.constants = []
        for _ in range(const_cnt):
            start_pos = pos
            vtype_raw = struct.unpack_from("<I", raw, pos)[0]
            pos += 4
            vtype = vtype_raw & 0xFF
            is64 = (vtype_raw & HEADER_DATA_FLAG_64) != 0

            if vtype == V_NIL:
                val = None
            elif vtype == V_BOOL:
                val = struct.unpack_from("<I", raw, pos)[0] != 0
                pos += 4
            elif vtype == V_INT:
                if is64:
                    val = struct.unpack_from("<q", raw, pos)[0]
                    pos += 8
                else:
                    val = struct.unpack_from("<i", raw, pos)[0]
                    pos += 4
            elif vtype == V_FLOAT:
                if is64:
                    val = struct.unpack_from("<d", raw, pos)[0]
                    pos += 8
                else:
                    val = struct.unpack_from("<f", raw, pos)[0]
                    pos += 4
            elif vtype == V_STRING:
                ln = struct.unpack_from("<I", raw, pos)[0]
                pos += 4
                val = raw[pos : pos + ln].decode("utf-8")
                pos += ln
                pad = (4 - (ln % 4)) % 4
                pos += pad
            elif vtype == V_STRING_NAME:
                ln = struct.unpack_from("<I", raw, pos)[0]
                pos += 4
                val = raw[pos : pos + ln].decode("utf-8")
                pos += ln
                pad = (4 - (ln % 4)) % 4
                pos += pad
            elif vtype == V_NODE_PATH:
                # encode_variant NodePath
                nc_raw = struct.unpack_from("<I", raw, pos)[0]
                pos += 4
                if nc_raw & 0x80000000:
                    # new format
                    nc = nc_raw & 0x7FFFFFFF
                    snc, flags = struct.unpack_from("<II", raw, pos)
                    pos += 8
                    parts = []
                    for _ in range(nc + snc):
                        ln = struct.unpack_from("<I", raw, pos)[0]
                        pos += 4
                        parts.append(raw[pos : pos + ln].decode("utf-8"))
                        pos += ln
                        pos += (4 - (ln % 4)) % 4
                    val = ("NodePath", flags, nc, parts)
                else:
                    raise ValueError(f"Old NodePath format in GDC at {pos}")
            else:
                raise ValueError(f"Unsupported GDC constant Variant type {vtype} (raw=0x{vtype_raw:x}) at pos {start_pos}")

            obj.constants.append(GdcConstant(vtype_raw, val, raw[start_pos:pos]))

        # Preserve exact token_lines / token_columns / tokens tail for 100% lossless round-trip!
        obj._tail_after_constants = raw[pos:]
        # Also parse token_lines and tokens for inspection/decompilation
        tpos = pos
        obj.token_lines = []
        for _ in range(tline_cnt):
            tidx, line = struct.unpack_from("<II", raw, tpos)
            tpos += 8
            obj.token_lines.append((tidx, line))
        # In v101 (Godot 4.3+), token_columns also exists (tline_cnt pairs? Wait: check!)
        obj.tokens_raw = raw[tpos:]
        return obj

    def to_bytes(self) -> bytes:
        buf = bytearray()
        # Extract original tline_cnt from _tail_after_constants? We have len(self.token_lines)
        buf.extend(struct.pack("<4I", len(self.identifiers), len(self.constants), len(self.token_lines), self.token_count))
        for ident in self.identifiers:
            u32 = ident.encode("utf-32-le")
            buf.extend(struct.pack("<I", len(ident)))
            buf.extend(bytes(b ^ 0xB6 for b in u32))
        for c in self.constants:
            vtype = c.vtype_raw & 0xFF
            if vtype in (V_STRING, V_STRING_NAME):
                raw_s = c.value.encode("utf-8")
                buf.extend(struct.pack("<II", c.vtype_raw, len(raw_s)))
                buf.extend(raw_s)
                pad = (4 - (len(raw_s) % 4)) % 4
                if pad:
                    buf.extend(b"\x00" * pad)
            else:
                buf.extend(c.raw_bytes)
        buf.extend(self._tail_after_constants)

        payload = bytes(buf)
        if not self.compressed:
            return b"GDSC" + struct.pack("<II", self.version, 0) + payload
        comp = zstd.compress(payload)
        return b"GDSC" + struct.pack("<II", self.version, len(payload)) + comp

    def iter_tokens(self):
        """Decode token stream into (token_idx, token_type, data_idx)."""
        raw = self.tokens_raw
        # Check if token_columns precedes tokens!
        # Let's determine by walking tokens from offset 0 vs after token_lines*8
        # In Godot 4.3+ (v101), token_columns has token_line_count? No, wait:
        # Let's decode starting from end of token_lines, or check v101 header.
        pos = 0
        out = []
        for idx in range(self.token_count):
            if pos >= len(raw):
                break
            b0 = raw[pos]
            if b0 & 0x80:
                val = struct.unpack_from("<I", raw, pos)[0]
                pos += 4
                tok_type = val & 0x7F
                data_idx = val >> 8
                out.append((idx, tok_type, data_idx))
            else:
                pos += 1
                out.append((idx, b0, 0))
        return out, pos, len(raw)
