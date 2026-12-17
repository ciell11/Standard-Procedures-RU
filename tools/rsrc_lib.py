import compression.zstd as zstd
import struct
from dataclasses import dataclass, field
from typing import Any, List, Optional, Tuple


# Binary resource Variant type constants (Godot 4 resource_format_binary.cpp)
VARIANT_NIL = 1
VARIANT_BOOL = 2
VARIANT_INT = 3
VARIANT_FLOAT = 4
VARIANT_STRING = 5
VARIANT_VECTOR2 = 10
VARIANT_RECT2 = 11
VARIANT_VECTOR3 = 12
VARIANT_PLANE = 13
VARIANT_QUATERNION = 14
VARIANT_AABB = 15
VARIANT_BASIS = 16
VARIANT_TRANSFORM3D = 17
VARIANT_TRANSFORM2D = 18
VARIANT_COLOR = 20
VARIANT_NODE_PATH = 22
VARIANT_RID = 23
VARIANT_OBJECT = 24
VARIANT_INPUT_EVENT = 25
VARIANT_DICTIONARY = 26
VARIANT_ARRAY = 30
VARIANT_PACKED_BYTE_ARRAY = 31
VARIANT_PACKED_INT32_ARRAY = 32
VARIANT_PACKED_FLOAT32_ARRAY = 33
VARIANT_PACKED_STRING_ARRAY = 34
VARIANT_PACKED_VECTOR3_ARRAY = 35
VARIANT_PACKED_COLOR_ARRAY = 36
VARIANT_PACKED_VECTOR2_ARRAY = 37
VARIANT_INT64 = 40
VARIANT_DOUBLE = 41
VARIANT_CALLABLE = 42
VARIANT_SIGNAL = 43
VARIANT_STRING_NAME = 44
VARIANT_VECTOR2I = 45
VARIANT_RECT2I = 46
VARIANT_VECTOR3I = 47
VARIANT_PACKED_INT64_ARRAY = 48
VARIANT_PACKED_FLOAT64_ARRAY = 49
VARIANT_VECTOR4 = 50
VARIANT_VECTOR4I = 51
VARIANT_PROJECTION = 52
VARIANT_PACKED_VECTOR4_ARRAY = 53

OBJECT_EMPTY = 0
OBJECT_EXTERNAL_RESOURCE = 1
OBJECT_INTERNAL_RESOURCE = 2
OBJECT_EXTERNAL_RESOURCE_INDEX = 3

FORMAT_FLAG_NAMED_SCENE_IDS = 1
FORMAT_FLAG_UIDS = 2
FORMAT_FLAG_REAL_T_IS_DOUBLE = 4
FORMAT_FLAG_HAS_SCRIPT_CLASS = 8


@dataclass
class GVariant:
    vtype: int
    value: Any


@dataclass
class ExtResource:
    rtype: str
    path: str
    uid: Optional[int] = None


@dataclass
class IntResource:
    path: str
    offset: int
    rtype: str = ""
    properties: List[Tuple[int, GVariant]] = field(default_factory=list)


class RsrcFile:
    """Lossless reader and writer for Godot 4 RSRC / RSCC binary resources."""

    def __init__(self):
        self.compressed = False
        self.comp_mode = 2
        self.comp_block_size = 4096
        self.big_endian = 0
        self.use_real64 = 0
        self.ver_major = 4
        self.ver_minor = 8
        self.fmt_ver = 6
        self.rtype = ""
        self.import_md_offset = 0
        self.flags = 0
        self.uid = -1
        self.script_class = ""
        self.reserved = b"\x00" * 44
        self.string_table: List[str] = []
        self.ext_resources: List[ExtResource] = []
        self.int_resources: List[IntResource] = []
        self.trailing_bytes = b""

    @classmethod
    def from_bytes(cls, raw: bytes) -> "RsrcFile":
        obj = cls()
        if raw[:4] == b"RSCC":
            obj.compressed = True
            mode, block_size, read_total = struct.unpack_from("<III", raw, 4)
            obj.comp_mode = mode
            obj.comp_block_size = block_size
            num_blocks = (read_total + block_size - 1) // block_size
            block_sizes = struct.unpack_from(f"<{num_blocks}I", raw, 16)
            pos = 16 + 4 * num_blocks
            out = bytearray()
            for bs in block_sizes:
                chunk = raw[pos : pos + bs]
                pos += bs
                if mode == 2:
                    out.extend(zstd.decompress(chunk))
                else:
                    raise ValueError(f"Unsupported RSCC mode {mode}")
            data = bytes(out)
            obj._parse_rsrc(data, offset_bias=0)
            return obj
        elif raw[:4] == b"RSRC":
            data = raw
            obj._parse_rsrc(data, offset_bias=4)
            return obj
        else:
            raise ValueError(f"Not RSRC/RSCC: {raw[:4]!r}")

    def _read_u32(self, data: bytes, pos: int) -> Tuple[int, int]:
        return struct.unpack_from("<I", data, pos)[0], pos + 4

    def _read_s32(self, data: bytes, pos: int) -> Tuple[int, int]:
        return struct.unpack_from("<i", data, pos)[0], pos + 4

    def _read_u64(self, data: bytes, pos: int) -> Tuple[int, int]:
        return struct.unpack_from("<Q", data, pos)[0], pos + 8

    def _read_s64(self, data: bytes, pos: int) -> Tuple[int, int]:
        return struct.unpack_from("<q", data, pos)[0], pos + 8

    def _read_ustring(self, data: bytes, pos: int) -> Tuple[str, int]:
        ln = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        if ln == 0:
            return "", pos
        s = data[pos : pos + ln]
        if s.endswith(b"\x00"):
            s = s[:-1]
        return s.decode("utf-8"), pos + ln

    def _read_variant(self, data: bytes, pos: int) -> Tuple[GVariant, int]:
        vtype = struct.unpack_from("<I", data, pos)[0]
        pos += 4

        if vtype == VARIANT_NIL:
            return GVariant(vtype, None), pos
        elif vtype == VARIANT_BOOL:
            val = struct.unpack_from("<I", data, pos)[0] != 0
            return GVariant(vtype, val), pos + 4
        elif vtype == VARIANT_INT:
            val = struct.unpack_from("<i", data, pos)[0]
            return GVariant(vtype, val), pos + 4
        elif vtype == VARIANT_INT64:
            val = struct.unpack_from("<q", data, pos)[0]
            return GVariant(vtype, val), pos + 8
        elif vtype == VARIANT_FLOAT:
            val = struct.unpack_from("<f", data, pos)[0]
            return GVariant(vtype, val), pos + 4
        elif vtype == VARIANT_DOUBLE:
            val = struct.unpack_from("<d", data, pos)[0]
            return GVariant(vtype, val), pos + 8
        elif vtype in (VARIANT_STRING, VARIANT_STRING_NAME):
            s, pos = self._read_ustring(data, pos)
            return GVariant(vtype, s), pos
        elif vtype == VARIANT_VECTOR2:
            val = struct.unpack_from("<2f", data, pos)
            return GVariant(vtype, val), pos + 8
        elif vtype == VARIANT_VECTOR2I:
            val = struct.unpack_from("<2i", data, pos)
            return GVariant(vtype, val), pos + 8
        elif vtype == VARIANT_RECT2:
            val = struct.unpack_from("<4f", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_RECT2I:
            val = struct.unpack_from("<4i", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_VECTOR3:
            val = struct.unpack_from("<3f", data, pos)
            return GVariant(vtype, val), pos + 12
        elif vtype == VARIANT_VECTOR3I:
            val = struct.unpack_from("<3i", data, pos)
            return GVariant(vtype, val), pos + 12
        elif vtype == VARIANT_VECTOR4:
            val = struct.unpack_from("<4f", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_VECTOR4I:
            val = struct.unpack_from("<4i", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_PLANE:
            val = struct.unpack_from("<4f", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_QUATERNION:
            val = struct.unpack_from("<4f", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_AABB:
            val = struct.unpack_from("<6f", data, pos)
            return GVariant(vtype, val), pos + 24
        elif vtype == VARIANT_TRANSFORM2D:
            val = struct.unpack_from("<6f", data, pos)
            return GVariant(vtype, val), pos + 24
        elif vtype == VARIANT_BASIS:
            val = struct.unpack_from("<9f", data, pos)
            return GVariant(vtype, val), pos + 36
        elif vtype == VARIANT_TRANSFORM3D:
            val = struct.unpack_from("<12f", data, pos)
            return GVariant(vtype, val), pos + 48
        elif vtype == VARIANT_PROJECTION:
            val = struct.unpack_from("<16f", data, pos)
            return GVariant(vtype, val), pos + 64
        elif vtype == VARIANT_COLOR:
            val = struct.unpack_from("<4f", data, pos)
            return GVariant(vtype, val), pos + 16
        elif vtype == VARIANT_NODE_PATH:
            nc, snc_raw = struct.unpack_from("<HH", data, pos)
            pos += 4
            snc = snc_raw & 0x7FFF
            names = []
            subnames = []
            for _ in range(nc):
                sid, pos = self._read_u32(data, pos)
                if sid & 0x80000000:
                    ln = sid & 0x7FFFFFFF
                    s = data[pos : pos + ln].decode("utf-8")
                    pos += ln
                    names.append(("raw", s))
                else:
                    names.append(("idx", sid))
            for _ in range(snc):
                sid, pos = self._read_u32(data, pos)
                if sid & 0x80000000:
                    ln = sid & 0x7FFFFFFF
                    s = data[pos : pos + ln].decode("utf-8")
                    pos += ln
                    subnames.append(("raw", s))
                else:
                    subnames.append(("idx", sid))
            return GVariant(vtype, (snc_raw & 0x8000, names, subnames)), pos
        elif vtype == VARIANT_RID:
            val = struct.unpack_from("<I", data, pos)[0]
            return GVariant(vtype, val), pos + 4
        elif vtype == VARIANT_OBJECT:
            obj_type = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            if obj_type == OBJECT_EMPTY:
                return GVariant(vtype, (obj_type, None)), pos
            elif obj_type == OBJECT_EXTERNAL_RESOURCE:
                ex_type, pos = self._read_ustring(data, pos)
                ex_path, pos = self._read_ustring(data, pos)
                return GVariant(vtype, (obj_type, ex_type, ex_path)), pos
            elif obj_type == OBJECT_INTERNAL_RESOURCE:
                idx = struct.unpack_from("<I", data, pos)[0]
                return GVariant(vtype, (obj_type, idx)), pos + 4
            elif obj_type == OBJECT_EXTERNAL_RESOURCE_INDEX:
                idx = struct.unpack_from("<I", data, pos)[0]
                return GVariant(vtype, (obj_type, idx)), pos + 4
            else:
                raise ValueError(f"Unknown OBJECT sub-type {obj_type} at {pos}")
        elif vtype == VARIANT_DICTIONARY:
            dlen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            # High bits of dlen: bit 31 = shared, or typed?
            # In Godot 4.4+ format v6:
            # length = dlen & 0x7FFFFFFF (wait: bit 31 = shared? Let's check!)
            count = dlen & 0x7FFFFFFF
            items = []
            for _ in range(count):
                k, pos = self._read_variant(data, pos)
                v, pos = self._read_variant(data, pos)
                items.append((k, v))
            return GVariant(vtype, (dlen, items)), pos
        elif vtype == VARIANT_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            count = alen & 0x7FFFFFFF
            items = []
            for _ in range(count):
                v, pos = self._read_variant(data, pos)
                items.append(v)
            return GVariant(vtype, (alen, items)), pos
        elif vtype == VARIANT_PACKED_BYTE_ARRAY:
            blen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + blen]
            pos += blen
            pad = (4 - (blen % 4)) % 4
            pos += pad
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_INT32_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 4]
            pos += alen * 4
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_INT64_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 8]
            pos += alen * 8
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_FLOAT32_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 4]
            pos += alen * 4
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_FLOAT64_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 8]
            pos += alen * 8
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_STRING_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            arr = []
            for _ in range(alen):
                s, pos = self._read_ustring(data, pos)
                arr.append(s)
            return GVariant(vtype, arr), pos
        elif vtype == VARIANT_PACKED_VECTOR2_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 8]
            pos += alen * 8
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_VECTOR3_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 12]
            pos += alen * 12
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_COLOR_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 16]
            pos += alen * 16
            return GVariant(vtype, raw_b), pos
        elif vtype == VARIANT_PACKED_VECTOR4_ARRAY:
            alen = struct.unpack_from("<I", data, pos)[0]
            pos += 4
            raw_b = data[pos : pos + alen * 16]
            pos += alen * 16
            return GVariant(vtype, raw_b), pos
        elif vtype in (VARIANT_CALLABLE, VARIANT_SIGNAL):
            return GVariant(vtype, None), pos
        else:
            raise ValueError(f"Unknown binary variant type {vtype} (0x{vtype:x}) at pos {pos-4}")

    def _write_ustring(self, buf: bytearray, s: str):
        raw = s.encode("utf-8") + b"\x00"
        buf.extend(struct.pack("<I", len(raw)))
        buf.extend(raw)

    def _write_variant(self, buf: bytearray, gv: GVariant):
        vtype = gv.vtype
        val = gv.value
        buf.extend(struct.pack("<I", vtype))

        if vtype == VARIANT_NIL:
            pass
        elif vtype == VARIANT_BOOL:
            buf.extend(struct.pack("<I", 1 if val else 0))
        elif vtype == VARIANT_INT:
            buf.extend(struct.pack("<i", val))
        elif vtype == VARIANT_INT64:
            buf.extend(struct.pack("<q", val))
        elif vtype == VARIANT_FLOAT:
            buf.extend(struct.pack("<f", val))
        elif vtype == VARIANT_DOUBLE:
            buf.extend(struct.pack("<d", val))
        elif vtype in (VARIANT_STRING, VARIANT_STRING_NAME):
            self._write_ustring(buf, val)
        elif vtype == VARIANT_VECTOR2:
            buf.extend(struct.pack("<2f", *val))
        elif vtype == VARIANT_VECTOR2I:
            buf.extend(struct.pack("<2i", *val))
        elif vtype == VARIANT_RECT2:
            buf.extend(struct.pack("<4f", *val))
        elif vtype == VARIANT_RECT2I:
            buf.extend(struct.pack("<4i", *val))
        elif vtype == VARIANT_VECTOR3:
            buf.extend(struct.pack("<3f", *val))
        elif vtype == VARIANT_VECTOR3I:
            buf.extend(struct.pack("<3i", *val))
        elif vtype == VARIANT_VECTOR4:
            buf.extend(struct.pack("<4f", *val))
        elif vtype == VARIANT_VECTOR4I:
            buf.extend(struct.pack("<4i", *val))
        elif vtype == VARIANT_PLANE:
            buf.extend(struct.pack("<4f", *val))
        elif vtype == VARIANT_QUATERNION:
            buf.extend(struct.pack("<4f", *val))
        elif vtype == VARIANT_AABB:
            buf.extend(struct.pack("<6f", *val))
        elif vtype == VARIANT_TRANSFORM2D:
            buf.extend(struct.pack("<6f", *val))
        elif vtype == VARIANT_BASIS:
            buf.extend(struct.pack("<9f", *val))
        elif vtype == VARIANT_TRANSFORM3D:
            buf.extend(struct.pack("<12f", *val))
        elif vtype == VARIANT_PROJECTION:
            buf.extend(struct.pack("<16f", *val))
        elif vtype == VARIANT_COLOR:
            buf.extend(struct.pack("<4f", *val))
        elif vtype == VARIANT_NODE_PATH:
            abs_bit, names, subnames = val
            buf.extend(struct.pack("<HH", len(names), len(subnames) | abs_bit))
            for kind, item in names:
                if kind == "raw":
                    raw = item.encode("utf-8")
                    buf.extend(struct.pack("<I", 0x80000000 | len(raw)))
                    buf.extend(raw)
                else:
                    buf.extend(struct.pack("<I", item))
            for kind, item in subnames:
                if kind == "raw":
                    raw = item.encode("utf-8")
                    buf.extend(struct.pack("<I", 0x80000000 | len(raw)))
                    buf.extend(raw)
                else:
                    buf.extend(struct.pack("<I", item))
        elif vtype == VARIANT_RID:
            buf.extend(struct.pack("<I", val))
        elif vtype == VARIANT_OBJECT:
            obj_type = val[0]
            buf.extend(struct.pack("<I", obj_type))
            if obj_type == OBJECT_EMPTY:
                pass
            elif obj_type == OBJECT_EXTERNAL_RESOURCE:
                self._write_ustring(buf, val[1])
                self._write_ustring(buf, val[2])
            elif obj_type in (OBJECT_INTERNAL_RESOURCE, OBJECT_EXTERNAL_RESOURCE_INDEX):
                buf.extend(struct.pack("<I", val[1]))
        elif vtype == VARIANT_DICTIONARY:
            dlen, items = val
            # preserve high bit if any, update count
            new_dlen = (dlen & 0x80000000) | len(items)
            buf.extend(struct.pack("<I", new_dlen))
            for k, v in items:
                self._write_variant(buf, k)
                self._write_variant(buf, v)
        elif vtype == VARIANT_ARRAY:
            alen, items = val
            new_alen = (alen & 0x80000000) | len(items)
            buf.extend(struct.pack("<I", new_alen))
            for v in items:
                self._write_variant(buf, v)
        elif vtype == VARIANT_PACKED_BYTE_ARRAY:
            buf.extend(struct.pack("<I", len(val)))
            buf.extend(val)
            pad = (4 - (len(val) % 4)) % 4
            if pad:
                buf.extend(b"\x00" * pad)
        elif vtype in (VARIANT_PACKED_INT32_ARRAY, VARIANT_PACKED_FLOAT32_ARRAY):
            buf.extend(struct.pack("<I", len(val) // 4))
            buf.extend(val)
        elif vtype in (VARIANT_PACKED_INT64_ARRAY, VARIANT_PACKED_FLOAT64_ARRAY, VARIANT_PACKED_VECTOR2_ARRAY):
            buf.extend(struct.pack("<I", len(val) // 8))
            buf.extend(val)
        elif vtype == VARIANT_PACKED_VECTOR3_ARRAY:
            buf.extend(struct.pack("<I", len(val) // 12))
            buf.extend(val)
        elif vtype in (VARIANT_PACKED_COLOR_ARRAY, VARIANT_PACKED_VECTOR4_ARRAY):
            buf.extend(struct.pack("<I", len(val) // 16))
            buf.extend(val)
        elif vtype == VARIANT_PACKED_STRING_ARRAY:
            buf.extend(struct.pack("<I", len(val)))
            for s in val:
                self._write_ustring(buf, s)
        elif vtype in (VARIANT_CALLABLE, VARIANT_SIGNAL):
            pass
        else:
            raise ValueError(f"Unsupported write variant type {vtype}")

    def _parse_rsrc(self, data: bytes, offset_bias: int = 4):
        pos = offset_bias
        self.big_endian, self.use_real64, self.ver_major, self.ver_minor, self.fmt_ver = struct.unpack_from("<5I", data, pos)
        pos += 20
        self.rtype, pos = self._read_ustring(data, pos)
        self.import_md_offset, self.flags = struct.unpack_from("<QI", data, pos)
        pos += 12
        if self.flags & FORMAT_FLAG_UIDS:
            self.uid = struct.unpack_from("<q", data, pos)[0]
            pos += 8
        else:
            self.uid = struct.unpack_from("<q", data, pos)[0]
            pos += 8
        if self.flags & FORMAT_FLAG_HAS_SCRIPT_CLASS:
            self.script_class, pos = self._read_ustring(data, pos)
        self.reserved = data[pos : pos + 11 * 4]
        pos += 11 * 4

        str_count, pos = self._read_u32(data, pos)
        self.string_table = []
        for _ in range(str_count):
            s, pos = self._read_ustring(data, pos)
            self.string_table.append(s)

        ext_count, pos = self._read_u32(data, pos)
        self.ext_resources = []
        for _ in range(ext_count):
            et, pos = self._read_ustring(data, pos)
            ep, pos = self._read_ustring(data, pos)
            euid = None
            if self.flags & FORMAT_FLAG_UIDS:
                euid, pos = self._read_s64(data, pos)
            self.ext_resources.append(ExtResource(et, ep, euid))

        int_count, pos = self._read_u32(data, pos)
        self.int_resources = []
        for _ in range(int_count):
            ip, pos = self._read_ustring(data, pos)
            ioff, pos = self._read_u64(data, pos)
            self.int_resources.append(IntResource(ip, ioff))

        for ir in self.int_resources:
            pos = ir.offset
            ir.rtype, pos = self._read_ustring(data, pos)
            prop_count, pos = self._read_u32(data, pos)
            ir.properties = []
            for _ in range(prop_count):
                name_idx, pos = self._read_u32(data, pos)
                val, pos = self._read_variant(data, pos)
                ir.properties.append((name_idx, val))

        self.trailing_bytes = data[pos:]

    def to_bytes(self, compress: Optional[bool] = None) -> bytes:
        if compress is None:
            compress = self.compressed

        buf = bytearray()
        if not compress:
            buf.extend(b"RSRC")
        buf.extend(struct.pack("<5I", self.big_endian, self.use_real64, self.ver_major, self.ver_minor, self.fmt_ver))
        self._write_ustring(buf, self.rtype)
        buf.extend(struct.pack("<QIq", self.import_md_offset, self.flags, self.uid))
        if self.flags & FORMAT_FLAG_HAS_SCRIPT_CLASS:
            self._write_ustring(buf, self.script_class)
        buf.extend(self.reserved)

        buf.extend(struct.pack("<I", len(self.string_table)))
        for s in self.string_table:
            self._write_ustring(buf, s)

        buf.extend(struct.pack("<I", len(self.ext_resources)))
        for er in self.ext_resources:
            self._write_ustring(buf, er.rtype)
            self._write_ustring(buf, er.path)
            if self.flags & FORMAT_FLAG_UIDS:
                buf.extend(struct.pack("<q", er.uid if er.uid is not None else -1))

        buf.extend(struct.pack("<I", len(self.int_resources)))
        offset_positions = []
        for ir in self.int_resources:
            self._write_ustring(buf, ir.path)
            offset_positions.append(len(buf))
            buf.extend(struct.pack("<Q", 0))

        for idx, ir in enumerate(self.int_resources):
            ir.offset = len(buf)
            struct.pack_into("<Q", buf, offset_positions[idx], ir.offset)
            self._write_ustring(buf, ir.rtype)
            buf.extend(struct.pack("<I", len(ir.properties)))
            for name_idx, val in ir.properties:
                buf.extend(struct.pack("<I", name_idx))
                self._write_variant(buf, val)

        buf.extend(self.trailing_bytes)

        if not compress:
            return bytes(buf)

        # Compress into RSCC (buf already omits leading 'RSRC', offsets are relative to buf start)
        payload = bytes(buf)
        bs = self.comp_block_size
        blocks = []
        for i in range(0, len(payload), bs):
            chunk = payload[i : i + bs]
            blocks.append(zstd.compress(chunk))
        out = bytearray()
        out.extend(b"RSCC")
        out.extend(struct.pack("<III", self.comp_mode, bs, len(payload)))
        for b in blocks:
            out.extend(struct.pack("<I", len(b)))
        for b in blocks:
            out.extend(b)
        out.extend(b"RSCC")
        return bytes(out)

    def get_prop_name(self, idx: int) -> str:
        if idx & 0x80000000:
            raise ValueError(f"Inline prop name not supported: {idx}")
        return self.string_table[idx]
