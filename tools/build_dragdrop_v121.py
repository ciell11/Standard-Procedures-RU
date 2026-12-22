import json
import os
import shutil
import sys
import zipfile

sys.path.insert(0, r"c:\vaibcode\russinficatorigti\tools")
from pck_lib import GodotPck
from build_ru_mod_v1 import build_translation_assets, make_po, patch_fontdata

GAME_DIR = r"C:\games\Standard Procedures"
ORIG_PCK = os.path.join(GAME_DIR, "Standard_Procedures.pck")
BAK_PCK = os.path.join(GAME_DIR, "Standard_Procedures.pck.bak")
FONT_DIR = r"c:\vaibcode\russinficatorigti\work\cyr_fonts"
EMBLEM_DIR = r"c:\vaibcode\russinficatorigti\work\emblems"
TOOLS_DIR = r"c:\vaibcode\russinficatorigti\tools"

PKG_ROOT = r"c:\vaibcode\russinficatorigti\release_v121"
MOD_SUBDIR = os.path.join(PKG_ROOT, "rus_ciell11")
EMBLEM_SUBDIR = os.path.join(MOD_SUBDIR, "emblems")
ZIP_PATH = r"c:\vaibcode\russinficatorigti\Standard_Procedures_RU_v1.2.1_Stable_by_ciell11.zip"

EXPECTED_EMBLEMS = [
    "neutral_author.png",
    "neutral_player.png",
    "smog_author.png",
    "smog_player.png",
    "zm_author.png",
    "zm_player.png",
]


def main():
    src_pck = BAK_PCK if os.path.exists(BAK_PCK) else ORIG_PCK
    if not os.path.exists(src_pck):
        raise FileNotFoundError(f"Vanilla PCK not found: {src_pck}")

    if os.path.exists(PKG_ROOT):
        shutil.rmtree(PKG_ROOT)
    os.makedirs(EMBLEM_SUBDIR, exist_ok=True)

    pck = GodotPck(src_pck)

    # 1. Build standalone ru_fonts.pck (ONLY the 9 Cyrillic .fontdata files!)
    font_replacements = {
        "OCR-B.ttf": (os.path.join(FONT_DIR, "PTMono-Regular.ttf"), 1.0),
        "Fake Receipt.otf": (os.path.join(FONT_DIR, "PTMono-Regular.ttf"), 1.0),
        "VCR_OSD_MONO_1.001.ttf": (os.path.join(FONT_DIR, "PTMono-Regular.ttf"), 1.0),
        "vt323.regular.ttf": (os.path.join(FONT_DIR, "AnonymousPro-Regular.ttf"), 0.78),
        "alagambe.otf": (os.path.join(FONT_DIR, "MarckScript-Regular.ttf"), 0.90),
        "Mayonice.ttf": (os.path.join(FONT_DIR, "BadScript-Regular.ttf"), 0.92),
        "tallpaul.ttf": (os.path.join(FONT_DIR, "Caveat-Regular.ttf"), 0.82),
        "DOLLAR.TTF": (os.path.join(FONT_DIR, "Oswald-Bold.ttf"), 1.0),
        "PixelatedElegance.ttf": (os.path.join(FONT_DIR, "PTMono-Regular.ttf"), 1.0),
    }
    font_files = {}
    for e in pck.entries:
        if not e.path.endswith(".fontdata"):
            continue
        for fname, (new_ttf, x_scale) in font_replacements.items():
            if f"/{fname}-" in e.path:
                font_files[e.path] = patch_fontdata(pck.read_file(e.path), new_ttf, x_scale=x_scale)
                break

    assert len(font_files) == 9, f"Expected 9 fontdata overrides, got {len(font_files)}"
    fonts_pck_path = os.path.join(MOD_SUBDIR, "ru_fonts.pck")
    GodotPck.create_patch_pck(fonts_pck_path, font_files, pck)

    # 2. Generate ru_full.po, pre-classified dynamic_rules.json, copy ru_mod.gd & 6 crisp 48x48 emblems
    po_messages, dynamic_json = build_translation_assets()
    with open(os.path.join(MOD_SUBDIR, "ru_full.po"), "wb") as f:
        f.write(make_po("ru", po_messages))
    with open(os.path.join(MOD_SUBDIR, "dynamic_rules.json"), "w", encoding="utf-8") as f:
        json.dump(dynamic_json, f, ensure_ascii=False, separators=(",", ":"))
    shutil.copy2(os.path.join(TOOLS_DIR, "ru_mod.gd"), os.path.join(MOD_SUBDIR, "ru_mod.gd"))

    for ef in EXPECTED_EMBLEMS:
        src_ef = os.path.join(EMBLEM_DIR, ef)
        if not os.path.exists(src_ef):
            raise FileNotFoundError(f"Missing emblem: {src_ef}")
        shutil.copy2(src_ef, os.path.join(EMBLEM_SUBDIR, ef))

    # 3. Create override.cfg (pure native Godot drag-and-drop hook, UTF-8 without BOM)
    override_content = (
        "[autoload]\n\n"
        'RuMod="*res://rus_ciell11/ru_mod.gd"\n\n'
        "[internationalization]\n\n"
        'locale/translations=PackedStringArray("res://rus_ciell11/ru_full.po")\n'
    )
    with open(os.path.join(PKG_ROOT, "override.cfg"), "w", encoding="utf-8", newline="\n") as f:
        f.write(override_content)

    # 4. Create clean Russian README_RU.txt
    readme = """================================================================
  РУСИФИКАТОР 1.2.1 Stable ДЛЯ STANDARD PROCEDURES — by ciell11
  Полная поддержка v1.0.2 / v1.0.3 / v1.0.5 / v1.0.6 (Godot 4.8)
================================================================

УСТАНОВКА (1 ШАГ):
1. Перекиньте из архива файл «override.cfg» и папку «rus_ciell11»
   прямо в папку с игрой (рядом с Standard_Procedures.exe).
2. Запускайте игру — русификатор заработает автоматически!

ЕСЛИ У ВАС УЖЕ СТОЯТ ДРУГИЕ МОДЫ (уже есть override.cfg):
- Не заменяйте override.cfg! Скопируйте папку «rus_ciell11», а в ваш
  существующий override.cfg просто допишите:
    в секцию [autoload]:
      RuMod="*res://rus_ciell11/ru_mod.gd"
    и в конец файла:
      [internationalization]
      locale/translations=PackedStringArray("res://rus_ciell11/ru_full.po")

УДАЛЕНИЕ:
- Удалите «override.cfg» (или уберите строки RuMod) и папку «rus_ciell11».
  Оригинальный Standard_Procedures.pck вообще не изменяется!

ЧТО НОВОГО В v1.2.1 Stable:
- Фракционные значки игроков с русификатором (видны всем игрокам с v1.2.1+):
  * Лобби и наблюдатели — [РУ], ЗЕЛЕНОМАШ — круг, СМОГ — щит.
  * Синхронизация через Steam Lobby Member Data (0 сетевых RPC, без метки «Лобби с модами»).
  * Значок виден только в лобби, карточке игрока, выборе команды и итогах матча
    (не засоряет чат, голос и HUD), отключается в 1 клик в Настройках.
- Свободный курсор мыши при открытии «Памятки оперативника» [ F10 ] прямо в матче.
- Переименована опция «Плашка при запуске» для понятности.

ОСНОВНЫЕ ВОЗМОЖНОСТИ:
- Полный перевод v1.0.2–v1.0.6 (2 520+ строк, фильтры и теги лобби, шлемы,
  кнопка «Профиль», 9 кириллических шрифтов SIL OFL 1.1).
- Встроенная «Памятка оперативника» [ F10 ] — перезарядка, кошелёк, роли, клавиши.
- Индикатор раскладки [КЛАВ: RU/EN] + FPS + Часы + Быстрый запуск (без интро).
- Нулевая нагрузка на FPS (~0.012 мс/кадр, C++ TranslationServer, 0 пинг-понга).
- Мгновенная смена языка (Русский / English) в Настройках или по [ F9 ].
- Авто-фикс русской раскладки (R / F / Z / WASD работают на RU и EN раскладке).
"""
    with open(os.path.join(PKG_ROOT, "README_RU.txt"), "w", encoding="utf-8", newline="\r\n") as f:
        f.write(readme)

    # 5. Install rus_ciell11/ into local game folder while preserving any existing override.cfg!
    dest_mod = os.path.join(GAME_DIR, "rus_ciell11")
    if os.path.exists(dest_mod):
        shutil.rmtree(dest_mod)
    shutil.copytree(MOD_SUBDIR, dest_mod)
    game_cfg = os.path.join(GAME_DIR, "override.cfg")
    if not os.path.exists(game_cfg):
        shutil.copy2(os.path.join(PKG_ROOT, "override.cfg"), game_cfg)

    # 6. Build verified Standard_Procedures_RU_v1.2.1_Stable_by_ciell11.zip
    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for root, _, files in os.walk(PKG_ROOT):
            for fn in sorted(files):
                full = os.path.join(root, fn)
                arc = os.path.relpath(full, PKG_ROOT).replace("\\", "/")
                zf.write(full, arcname=arc)

    with zipfile.ZipFile(ZIP_PATH, "r") as zf:
        assert zf.testzip() is None
        print("=== DRAG-AND-DROP РУСИФИКАТОР 1.2.1 Stable READY ===")
        print(f"  Installed drag-and-drop files into: {GAME_DIR}")
        print(f"  Created ZIP: {ZIP_PATH} ({os.path.getsize(ZIP_PATH)/(1024*1024):.2f} MB)")
        print(f"  Static PO entries: {len(po_messages)}")
        for info in zf.infolist():
            print(f"    {info.filename:38s} | orig={info.file_size:9d}B | comp={info.compress_size:9d}B")


if __name__ == "__main__":
    main()
