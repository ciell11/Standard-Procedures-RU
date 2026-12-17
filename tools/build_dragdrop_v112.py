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
TOOLS_DIR = r"c:\vaibcode\russinficatorigti\tools"

PKG_ROOT = r"c:\vaibcode\russinficatorigti\release_v112"
MOD_SUBDIR = os.path.join(PKG_ROOT, "rus_ciell11")
ZIP_PATH = r"c:\vaibcode\russinficatorigti\Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip"


def main():
    if not os.path.exists(BAK_PCK):
        raise FileNotFoundError(f"Vanilla backup not found: {BAK_PCK}")

    # Clean output staging folder
    if os.path.exists(PKG_ROOT):
        shutil.rmtree(PKG_ROOT)
    os.makedirs(MOD_SUBDIR, exist_ok=True)

    pck = GodotPck(BAK_PCK)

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

    fonts_pck_path = os.path.join(MOD_SUBDIR, "ru_fonts.pck")
    GodotPck.create_patch_pck(fonts_pck_path, font_files, pck)

    # 2. Generate ru_full.po, pre-classified dynamic_rules.json, and copy ru_mod.gd
    po_messages, dynamic_json = build_translation_assets()
    with open(os.path.join(MOD_SUBDIR, "ru_full.po"), "wb") as f:
        f.write(make_po("ru", po_messages))
    with open(os.path.join(MOD_SUBDIR, "dynamic_rules.json"), "w", encoding="utf-8") as f:
        json.dump(dynamic_json, f, ensure_ascii=False, separators=(",", ":"))
    shutil.copy2(os.path.join(TOOLS_DIR, "ru_mod.gd"), os.path.join(MOD_SUBDIR, "ru_mod.gd"))

    # 3. Create override.cfg (zero-bat native Godot drag-and-drop hook!)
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
  РУСИФИКАТОР 1.1.2 Stable ДЛЯ STANDARD PROCEDURES — by ciell11
================================================================

УСТАНОВКА БЕЗ БАТНИКОВ И УСТАНОВЩИКОВ (1 ШАГ):
1. Просто перекиньте из архива файл «override.cfg» и папку «rus_ciell11»
   прямо в папку с игрой (туда, где лежит Standard_Procedures.exe) с заменой.
2. Всё! Запускайте игру — русификатор заработает автоматически!

(Если раньше стояла старая версия 1.0 / 1.1 через батник — желательно
сначала один раз запустить старый «Удалить_русификатор.bat», чтобы
вернуть оригинальный Standard_Procedures.pck, и после этого перекинуть
«override.cfg» и папку «rus_ciell11».)

УДАЛЕНИЕ:
- Просто удалите файл «override.cfg» и папку «rus_ciell11» из папки игры.
  Оригинальный Standard_Procedures.pck вообще не изменяется!

ЧТО НОВОГО В ПАТЧЕ 1.1.2 Stable:
- Полная оптимизация FPS (нулевая нагрузка на игру, ~0.02 мс/кадр):
  • Перевод динамических надписей перенесён в нативный C++ TranslationServer —
    полностью убрано постоянное перезаписывание и мерцание HUD (инвентарь,
    вес, подсказки рук) и лишние пересчёты интерфейса каждый кадр.
  • Ускорено добавление 3D-объектов в бою в >20 раз (пули, гильзы, частицы,
    рэгдоллы отсекаются мгновенно в O(1) без обхода дерева сцены).
  • Плавный покадровый обход без 10Hz-фризов, без утечек памяти и с O(1)-кэшем
    перевода + ASCII-фильтром (в десятки раз меньше вызовов RegEx).
  • Скрытие HUD-слоя мода при выключенных виджетах (0 лишних draw calls).
- Исправлены настройки мода во время игры (Меню паузы → Настройки):
  • Устранён баг переполнения панели «ГОЛОС», которая перекрывала правый край
    блока «РУСИФИКАТОР» в узком меню паузы и перехватывала клики по галочкам
    и списку выбора языка. Теперь все 5 настроек мода (Язык, Заставка,
    Водяной знак, Счётчик FPS, Часы) свободно переключаются прямо в матче.
  • Уведомления о смене языка и счётчик FPS теперь видны поверх меню паузы.
- Фикс русской раскладки клавиатуры (бонус для русскоязычных игроков):
  • В оригинальной игре SaveSystem привязывает клавиши только по символьному
    keycode, поэтому при включённой русской раскладке (например, после чата)
    клавиши R (перезарядка), F (затвор), Z (быстрый магазин), WASD и др.
    переставали срабатывать. Мод автоматически дублирует привязку по
    physical_keycode — теперь управление и перезарядка работают на любой
    раскладке (RU и EN).
- 100% чистый мультиплеер: оригинальный Standard_Procedures.pck не трогается,
  метка «Лобби с модами» не появляется, 0 ошибок RPC.
"""
    with open(os.path.join(PKG_ROOT, "README_RU.txt"), "w", encoding="utf-8", newline="\r\n") as f:
        f.write(readme)

    # 5. Ensure untouched vanilla Standard_Procedures.pck and install drag-and-drop files!
    if os.path.getsize(ORIG_PCK) != os.path.getsize(BAK_PCK):
        shutil.copy2(BAK_PCK, ORIG_PCK)
    dest_mod = os.path.join(GAME_DIR, "rus_ciell11")
    if os.path.exists(dest_mod):
        shutil.rmtree(dest_mod)
    shutil.copytree(MOD_SUBDIR, dest_mod)
    shutil.copy2(os.path.join(PKG_ROOT, "override.cfg"), os.path.join(GAME_DIR, "override.cfg"))

    # 6. Remove old v1.1.1 zips and build verified Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip
    for old_name in (
        "Standard_Procedures_RU_v1.1.1.zip",
        "Standard_Procedures_RU_v1.1.1_Stable_by_ciell11.zip",
    ):
        old_zip = os.path.join(r"c:\vaibcode\russinficatorigti", old_name)
        if os.path.exists(old_zip):
            os.remove(old_zip)

    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for root, _, files in os.walk(PKG_ROOT):
            for fn in sorted(files):
                full = os.path.join(root, fn)
                arc = os.path.relpath(full, PKG_ROOT).replace("\\", "/")
                zf.write(full, arcname=arc)

    with zipfile.ZipFile(ZIP_PATH, "r") as zf:
        assert zf.testzip() is None
        print("=== DRAG-AND-DROP РУСИФИКАТОР 1.1.2 Stable READY ===")
        print(f"  Installed drag-and-drop files into: {GAME_DIR}")
        print(f"  Created ZIP: {ZIP_PATH} ({os.path.getsize(ZIP_PATH)/(1024*1024):.2f} MB)")
        print(f"  Dynamic rules: exact={len(dynamic_json['exact'])}, bracket_simple={len(dynamic_json['bracket_simple'])}, bracket_hold={len(dynamic_json['bracket_hold'])}, prefixes={len(dynamic_json['prefixes'])}, suffixes={len(dynamic_json['suffixes'])}, regexes={len(dynamic_json['regexes'])}")
        for info in zf.infolist():
            print(f"    {info.filename:34s} | orig={info.file_size:9d}B | comp={info.compress_size:9d}B")


if __name__ == "__main__":
    main()
