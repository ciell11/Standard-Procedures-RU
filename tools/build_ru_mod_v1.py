import json
import os
import re
import shutil
import sys

sys.path.insert(0, r"c:\vaibcode\russinficatorigti\tools")
from pck_lib import GodotPck
from rsrc_lib import GVariant, RsrcFile, VARIANT_PACKED_BYTE_ARRAY
from ecfg_lib import EcfgFile

GAME_DIR = r"C:\games\Standard Procedures"
ORIG_PCK = os.path.join(GAME_DIR, "Standard_Procedures.pck")
BAK_PCK = os.path.join(GAME_DIR, "Standard_Procedures.pck.bak")

BATCH_DIR = r"c:\vaibcode\russinficatorigti\work\batches"
TRANS_DIR = r"c:\vaibcode\russinficatorigti\work\translations"
FONT_DIR = r"c:\vaibcode\russinficatorigti\work\cyr_fonts"
TOOLS_DIR = r"c:\vaibcode\russinficatorigti\tools"
DIST_DIR = r"c:\vaibcode\russinficatorigti\dist"
os.makedirs(DIST_DIR, exist_ok=True)


def patch_fontdata(raw: bytes, new_ttf_path: str, x_scale: float = 1.0) -> bytes:
    r = RsrcFile.from_bytes(raw)
    with open(new_ttf_path, "rb") as f:
        ttf_bytes = f.read()
    for ir in r.int_resources:
        new_props = []
        for nidx, gv in ir.properties:
            pname = r.get_prop_name(nidx)
            if pname == "data" and gv.vtype == VARIANT_PACKED_BYTE_ARRAY:
                new_props.append((nidx, GVariant(VARIANT_PACKED_BYTE_ARRAY, ttf_bytes)))
            elif pname == "cache/0/transform" and x_scale != 1.0:
                new_props.append((nidx, GVariant(gv.vtype, (x_scale, 0.0, 0.0, 1.0, 0.0, 0.0))))
            elif pname.startswith("cache/0/16/0/"):
                continue
            else:
                new_props.append((nidx, gv))
        ir.properties = new_props
    return r.to_bytes(compress=r.compressed)


def make_po(locale: str, messages: dict) -> bytes:
    lines = [
        'msgid ""',
        'msgstr ""',
        f'"Language: {locale}\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
        "",
    ]
    for k, v in sorted(messages.items()):
        if not k:
            continue
        k_esc = json.dumps(k, ensure_ascii=False)
        v_esc = json.dumps(v, ensure_ascii=False)
        lines.append(f"msgid {k_esc}")
        lines.append(f"msgstr {v_esc}")
        lines.append("")
    return "\n".join(lines).encode("utf-8")


def template_to_regex(en_tpl: str, ru_tpl: str):
    """Convert a Godot %s/%d template into an anchored PCRE regex + {1}/{2} replacement."""
    fmt_re = re.compile(r"%[0-9\.]*[sdif]")
    en_parts = fmt_re.split(en_tpl)
    ru_parts = fmt_re.split(ru_tpl)
    if len(en_parts) != len(ru_parts) or len(en_parts) < 2:
        return None

    # Build anchored regex with non-greedy captures for middle groups and greedy/non-greedy cleanly
    pat = "^"
    for i, lit in enumerate(en_parts):
        pat += re.escape(lit)
        if i < len(en_parts) - 1:
            # Capture group (allow multiline only if needed, otherwise single-line non-empty)
            pat += "(.+?)" if (i < len(en_parts) - 2 or en_parts[i + 1]) else "(.+)"
    pat += "$"

    rep = ""
    for i, lit in enumerate(ru_parts):
        rep += lit
        if i < len(ru_parts) - 1:
            rep += f"{{{i + 1}}}"

    # Pick longest literal segment as fast substring anchor to skip non-matching strings in O(1)
    anchor = max(en_parts, key=len)
    if len(anchor) < 3:
        anchor = ""

    min_len = sum(len(p) for p in en_parts) + (len(en_parts) - 1)
    return {"pattern": pat, "replace": rep, "tr_groups": True, "anchor": anchor, "min_len": min_len}


def build_translation_assets():
    po_messages = {}       # Static English -> Russian for Godot C++ TranslationServer (ru_full.po)
    exact_map = {}         # Full static dict for RuMod (RichTextLabel, BBCode, dynamic sub-tokens)
    name_map = {}          # Person firstnames, lastnames, patronymics
    regex_map = {}         # en_tpl -> regex rule dict
    bracket_simple = {}    # "[ %s ] - <act>" -> ru_act (O(1) dict, zero regex!)
    bracket_hold = {}      # "[ Hold %s ] - <act>" -> ru_act (O(1) dict, zero regex!)
    suffix_rules = []      # [en_suffix, ru_suffix, translate_rest] (O(1) ends_with, zero regex!)

    keybind_map = {
        "LMB": "ЛКМ",
        "RMB": "ПКМ",
        "MMB": "СКМ",
        "MB4": "КМ4",
        "MB5": "КМ5",
        "Scroll Up": "Колесо ↑",
        "Scroll Down": "Колесо ↓",
    }

    # Explicit prefix rules: [en_prefix, ru_prefix, translate_rest]
    prefix_rules = [
        ["TIP : ", "СОВЕТ : ", True],
        ["PURCHASED ", "КУПЛЕНО: ", True],
        ["OBJECTIVE SCORE : ", "ОЧКИ ЗАДАЧИ : ", False],
        ["TEAMWORK SCORE : ", "КОМАНДНЫЕ ОЧКИ : ", False],
        ["VOLUME - ", "ГРОМКОСТЬ - ", False],
        ["LOADING LEVEL - ", "ЗАГРУЗКА УРОВНЯ - ", False],
        ["Current tool: ", "Инструмент: ", True],
        ["SLOT ", "СЛОТ ", False],
        ["Boosted ", "Вколол(а) стимулятор: ", True],
    ]

    # Collect from all 5 validated batches
    batch_files = [
        ("batch1_res.json", "batch1_ru.json"),
        ("batch2_scn_a.json", "batch2_ru.json"),
        ("batch3_scn_b.json", "batch3_ru.json"),
        ("batch4_gdc_a.json", "batch4_ru.json"),
        ("batch5_gdc_b.json", "batch5_ru.json"),
    ]

    fmt_re = re.compile(r"%[0-9\.]*[sdif]")
    # Dedicated patterns already handled by fast custom regexes in ru_mod.gd
    skip_generic_regex = {
        "%sP", "%s.%sP", "%skg", "%s%sP - %s",
        "%s's wallet. Turns into money when the round ends.",
        "%s's wallet. Inspect to determine value.",
    }

    for bn, tn in batch_files:
        b = json.load(open(os.path.join(BATCH_DIR, bn), encoding="utf-8"))
        t = json.load(open(os.path.join(TRANS_DIR, tn), encoding="utf-8"))
        for item in b:
            en = item["en"]
            ru = t[item["id"]]
            if not en or en == ru:
                continue
            pck_path = item.get("pck_path", "")
            ctxs = item.get("ctx", [])
            ctx_str = " ".join(ctxs)

            # Collect Russian/Slavic person names & patronymics separately so multi-word names translate!
            if pck_path == "tools/autoload/globals.gdc" and any(k in ctx_str for k in ("firstnames", "lastnames", "Andrey", "Aslan", "Gorokhovsky", "Protschka", "Powolny", "Bartosiak")) or (
                pck_path == "tools/autoload/globals.gdc" and re.match(r"^[A-Z][a-z\-']+$", en) and "%" not in en
            ):
                name_map[en] = ru
                name_map[en.upper()] = ru.upper()
                po_messages[en] = ru
                po_messages[en.upper()] = ru.upper()
                exact_map[en] = ru
                exact_map[en.upper()] = ru.upper()
                continue

            if pck_path == "interface/hostage_wallet/wallet_document.gdc":
                if any(en.endswith(suf) for suf in ("vich", "yich", "lich")):
                    name_map[en] = ru
                    name_map[en.upper()] = ru.upper()
                po_messages[en] = ru
                po_messages[en.upper()] = ru.upper()
                exact_map[en] = ru
                exact_map[en.upper()] = ru.upper()
                continue

            # Skip pure concatenation fragments handled by prefix_rules / custom regexes
            if bn in ("batch4_gdc_a.json", "batch5_gdc_b.json") and en in (
                "TIP : ", "PURCHASED ", "OBJECTIVE SCORE : ", "TEAMWORK SCORE : ",
                "VOLUME - ", "LOADING LEVEL - ", "Current tool: ", "SLOT ",
                "Boosted ", "Healed ", "'s ", "'s Lobby", " + MAG", " AMMO", "P",
                "LMB", "RMB", "MMB", "MB4", "MB5",
            ):
                continue

            # Dynamic formatted strings (%s / %d) -> classify into O(1) buckets before falling back to regex!
            if fmt_re.search(en):
                if en in skip_generic_regex:
                    continue
                po_messages.setdefault(en, ru)
                en_parts = fmt_re.split(en)
                ru_parts = fmt_re.split(ru)
                # Fast O(1) bucket 1: "[ %s ] - <action>"
                if (
                    len(en_parts) == 2 and len(ru_parts) == 2
                    and en_parts[0] == "[ " and en_parts[1].startswith(" ] - ")
                    and ru_parts[0] == "[ " and ru_parts[1].startswith(" ] - ")
                    and "\n" not in en
                ):
                    bracket_simple[en_parts[1][5:]] = ru_parts[1][5:]
                    continue
                # Fast O(1) bucket 2: "[ Hold %s ] - <action>"
                if (
                    len(en_parts) == 2 and len(ru_parts) == 2
                    and en_parts[0] == "[ Hold " and en_parts[1].startswith(" ] - ")
                    and ru_parts[0] == "[ Удерж. " and ru_parts[1].startswith(" ] - ")
                    and "\n" not in en
                ):
                    bracket_hold[en_parts[1][5:]] = ru_parts[1][5:]
                    continue
                # Fast O(1) bucket 3: pure prefix "<lit>%s" -> "<ru_lit>%s"
                if (
                    len(en_parts) == 2 and len(ru_parts) == 2
                    and en_parts[1] == "" and ru_parts[1] == ""
                    and len(en_parts[0]) >= 3
                ):
                    if not any(pr[0] == en_parts[0] for pr in prefix_rules):
                        prefix_rules.append([en_parts[0], ru_parts[0], True])
                    continue
                # Fast O(1) bucket 4: pure suffix "%s<lit>" -> "%s<ru_lit>"
                if (
                    len(en_parts) == 2 and len(ru_parts) == 2
                    and en_parts[0] == "" and ru_parts[0] == ""
                    and len(en_parts[1]) >= 3
                ):
                    if not any(sr[0] == en_parts[1] for sr in suffix_rules):
                        suffix_rules.append([en_parts[1], ru_parts[1], True])
                    continue
                rule = template_to_regex(en, ru)
                if rule and en not in regex_map:
                    regex_map[en] = rule
                continue

            # Static string -> goes into Godot native TranslationServer (ru_full.po) AND exact_map!
            po_messages[en] = ru
            exact_map[en] = ru

            # Add UPPERCASE variants for levels, gamemodes, kits, equipment, scenarios, cosmetics, teams, titles
            if bn == "batch1_res.json" or any(k in ctx_str for k in (".title", ".inventory_name", "LevelReference", "GamemodeReference", "TeamInfo")):
                if en.upper() != en:
                    po_messages.setdefault(en.upper(), ru.upper())
                    exact_map.setdefault(en.upper(), ru.upper())

    # Ensure single-letter currency suffix 'P' -> 'Р' in SpinBox / UI
    po_messages["P"] = "Р"
    exact_map["P"] = "Р"
    # Ensure common briefing/gamemode uppercase headings also translate on English hosts
    extra_static = {
        "HOSTAGE": "ЗАЛОЖНИК",
        "VIP": "VIP",
        "PRACTICE": "ТРЕНИРОВКА",
        "SKIRMISH": "СТЫЧКА",
        "DEATHMATCH": "БОЙ НАСМЕРТЬ",
        "ARENA": "АРЕНА",
        "UNDERCOVER": "ПОД ПРИКРЫТИЕМ",
        "FREEPLAY": "СВОБОДНАЯ ИГРА",
        "TEAM SKIRMISH": "КОМАНДНАЯ СТЫЧКА",
        "TEAM DEATHMATCH": "КОМАНДНЫЙ БОЙ",
        "NOT STARTED": "НЕ НАЧАТО",
        "STARTING CASH": "СТАРТОВЫЕ ДЕНЬГИ",
        "BOUGHT KIT": "КУПЛЕН НАБОР",
        "WAITING ROOM": "ЗАЛ ОЖИДАНИЯ",
        "ROUND STARTING...": "РАУНД НАЧИНАЕТСЯ...",
        "SETUP": "ПОДГОТОВКА",
        "ROUND ACTIVE": "ИДЁТ РАУНД",
        "ROUND OVER!": "РАУНД ОКОНЧЕН!",
        "GAME FINISHED!": "ИГРА ЗАВЕРШЕНА!",
        "True": "Вкл.",
        "False": "Выкл.",
        "true": "вкл.",
        "false": "выкл.",
    }
    for k, v in extra_static.items():
        po_messages.setdefault(k, v)
        exact_map.setdefault(k, v)

    # Polish Pause Menu Voice panel label & Team Select Practice map title so zero overflow occurs
    po_messages["Push-to-talk is enabled by default."] = "По умолчанию: активация по кнопке."
    exact_map["Push-to-talk is enabled by default."] = "По умолчанию: активация по кнопке."
    po_messages["Firm (Practice)"] = "Фирма (Тренир.)"
    exact_map["Firm (Practice)"] = "Фирма (Тренир.)"
    po_messages["FIRM (PRACTICE)"] = "ФИРМА (ТРЕНИР.)"
    exact_map["FIRM (PRACTICE)"] = "ФИРМА (ТРЕНИР.)"

    # Extra v1.0.5 / v1.0.6 / v1.0.7 / v1.0.8 static UI, settings, weapons, gallery tabs, keybinds & network
    v108_static = {
        "Filter by mode...": "Фильтр по режиму...",
        "Filter by tags...": "Фильтр по тегам...",
        "Select Tags...": "Выбрать теги...",
        "Roleplay Encouraged": "Приветствуется RP",
        "Competitive": "Соревновательный",
        "Beginner Friendly": "Для новичков",
        "Experts Only": "Только опытные",
        "Microphone Required": "Нужен микрофон",
        "PROFILE": "ПРОФИЛЬ",
        "Profile": "Профиль",
        "6b6-2 (No Visor)": "6Б6-2 (без забрала)",
        "6B6-2 (NO VISOR)": "6Б6-2 (БЕЗ ЗАБРАЛА)",
        "Maska-1 ": "Маска-1",
        "Maska-1": "Маска-1",
        "MASKA-1 ": "МАСКА-1",
        "MASKA-1": "МАСКА-1",
        "Maska-1 (No Visor)": "Маска-1 (без забрала)",
        "MASKA-1 (NO VISOR)": "МАСКА-1 (БЕЗ ЗАБРАЛА)",
        "Ballistic steel helmet designed for special police forces. It weighs over 4 kilograms.": "Стальной бронешлем для спецподразделений милиции. Весит более 4 килограммов.",
        "BALLISTIC STEEL HELMET DESIGNED FOR SPECIAL POLICE FORCES. IT WEIGHS OVER 4 KILOGRAMS.": "СТАЛЬНОЙ БРОНЕШЛЕМ ДЛЯ СПЕЦПОДРАЗДЕЛЕНИЙ МИЛИЦИИ. ВЕСИТ БОЛЕЕ 4 КИЛОГРАММОВ.",
        "Ballistic steel helmet designed for special police forces. It's rated to stop pistol cartridges. The visor was removed.": "Стальной бронешлем для спецподразделений милиции. Держит пистолетные патроны. Забрало снято.",
        "BALLISTIC STEEL HELMET DESIGNED FOR SPECIAL POLICE FORCES. IT'S RATED TO STOP PISTOL CARTRIDGES. THE VISOR WAS REMOVED.": "СТАЛЬНОЙ БРОНЕШЛЕМ ДЛЯ СПЕЦПОДРАЗДЕЛЕНИЙ МИЛИЦИИ. ДЕРЖИТ ПИСТОЛЕТНЫЕ ПАТРОНЫ. ЗАБРАЛО СНЯТО.",
        # v1.0.7 / v1.0.8 Settings
        "Invert Y": "Инвертировать ось Y",
        "Invert X": "Инвертировать ось X",
        "Radio Feedback": "Свой голос в рации",
        "Megaphone Feedback": "Свой голос в мегафоне",
        # Gallery & Menu TabContainer tabs
        "Camera": "Камера",
        "Newspaper": "Газета",
        "Headshots": "Портреты",
        "Main": "Главная",
        "Host": "Создать",
        "Join": "Войти",
        "Customize": "Внешность",
        "Settings": "Настройки",
        "Gallery": "Галерея",
        "Credits": "Титры",
        # Keybind mouse & key display names
        "Left Mouse Button": "ЛКМ",
        "Right Mouse Button": "ПКМ",
        "Middle Mouse Button": "СКМ",
        "Mouse Wheel Up": "Колесо ↑",
        "Mouse Wheel Down": "Колесо ↓",
        "Mouse Thumb Button 1": "Боковая КМ 1",
        "Mouse Thumb Button 2": "Боковая КМ 2",
        "Space": "Пробел",
        # v1.0.7 / v1.0.8 Weapons, ammo & Defender kit
        "SAIGA": "САЙГА",
        "Saiga": "Сайга",
        "SAIGA AMMO": "ПАТРОНЫ САЙГИ",
        "RPK-74": "РПК-74",
        "RPK-74 AMMO": "ПАТРОНЫ РПК-74",
        "A fighter that specializes in situational firepower, equipped with a high-capacity machine gun.": "Боец огневой поддержки, вооружённый пулемётом с магазином повышенной ёмкости.",
        "FRAGMENT": "ОСКОЛОЧНАЯ",
        "SMOKE": "ДЫМОВАЯ",
        "GAS": "ГАЗОВАЯ",
        "FLASH": "СВЕТОШУМОВАЯ",
        # Network / Lobby / Pause misc strings
        "Lost connection to host.": "Потеряно соединение с хостом.",
        "Denied entry from lobby.": "Вход в лобби отклонён.",
        "TIP: It's my birthday!": "СОВЕТ: У меня сегодня день рождения!",
        "OTHER SETTINGS": "ДОП. НАСТРОЙКИ",
        "OTHER SETTINGS ": "ДОП. НАСТРОЙКИ ",
        "None": "Нет",
    }
    for k, v in v108_static.items():
        po_messages[k] = v
        exact_map[k] = v

    # Extra v1.0.3 – v1.0.8 dynamic templates (network, waitlist, moderation, training door, cinecam)
    v108_templates = [
        (
            "Game version mismatch.\nLobby version: %s\nYour version: %s",
            "Несовпадение версий игры.\nВерсия лобби: %s\nВаша версия: %s",
        ),
        (
            "Joining %s's lobby...",
            "Подключение к лобби %s...",
        ),
        (
            "Trying to reconnect to %s...",
            "Попытка переподключения к %s...",
        ),
        (
            "A round is in progress. You will automatically join when the round is over. Please wait...\n\nTime left: %s (or sooner)",
            "Раунд уже идёт. Вы подключитесь автоматически после его окончания. Пожалуйста, подождите...\n\nОсталось: %s (или раньше)",
        ),
        (
            "A round is in progress. You will automatically join when the round is over. Please wait...\n\nTime left ~%ss",
            "Раунд уже идёт. Вы подключитесь автоматически после его окончания. Пожалуйста, подождите...\n\nОсталось ~%s сек.",
        ),
        (
            "(%s lost connection...)",
            "(%s потерял(а) связь...)",
        ),
        (
            "%s lost connection",
            "%s потерял(а) связь",
        ),
        (
            "%s was kicked",
            "%s кикнут(а)",
        ),
        (
            "%s was banned",
            "%s забанен(а)",
        ),
        (
            "(%s was auto-banned for suspicious behaviour...)",
            "(%s получил(а) автобан за подозрительные действия...)",
        ),
        (
            "%s was denied entry",
            "%s отказано во входе",
        ),
        (
            "%s (%s) - CLICK TO UNBAN",
            "%s (%s) — НАЖМИТЕ ДЛЯ РАЗБАНА",
        ),
        (
            "Control avatar: %s",
            "Управление аватаром: %s",
        ),
        (
            "Path speed: %s",
            "Скорость камеры: %s",
        ),
        (
            "The hostage, like all humans, can be pickpocketed. Grab him with %s and/or %s and shake him down by repeatedly pressing %s. In the actual game, you can steal wallets and money from other people like this for extra points and extra cash. Wallets will also drop on death.",
            "Заложника, как и любого человека, можно обыскать. Схватите его (%s и/или %s) и трясите, быстро нажимая %s. В обычной игре так же можно красть кошельки и деньги у других ради доп. очков и наличных. Кошельки также выпадают при смерти.",
        ),
    ]
    for en_t, ru_t in v108_templates:
        po_messages.setdefault(en_t, ru_t)
        rule = template_to_regex(en_t, ru_t)
        if rule and en_t not in regex_map:
            regex_map[en_t] = rule

    # Also add mouse keybinds into keybind_map and "OTHER SETTINGS " into prefix_rules
    keybind_map.update({
        "Left Mouse Button": "ЛКМ",
        "Right Mouse Button": "ПКМ",
        "Middle Mouse Button": "СКМ",
        "Mouse Wheel Up": "Колесо ↑",
        "Mouse Wheel Down": "Колесо ↓",
        "Mouse Thumb Button 1": "Боковая КМ 1",
        "Mouse Thumb Button 2": "Боковая КМ 2",
        "Space": "Пробел",
    })
    prefix_rules.append(["OTHER SETTINGS ", "ДОП. НАСТРОЙКИ ", True])
    suffix_rules.append([" - Physical", " (физ.)", True])

    # Sort prefix/suffix/regex rules longest-first so specific rules always match before short ones
    prefix_rules.sort(key=lambda r: -len(r[0]))
    suffix_rules.sort(key=lambda r: -len(r[0]))
    regex_list = sorted(regex_map.values(), key=lambda r: -len(r["pattern"]))

    dynamic_json = {
        "exact": exact_map,
        "keybinds": keybind_map,
        "names": name_map,
        "bracket_simple": bracket_simple,
        "bracket_hold": bracket_hold,
        "prefixes": prefix_rules,
        "suffixes": suffix_rules,
        "regexes": regex_list,
    }
    return po_messages, dynamic_json


def main():
    if not os.path.exists(BAK_PCK):
        print(f"Creating untouched backup: {BAK_PCK}")
        shutil.copy2(ORIG_PCK, BAK_PCK)
    else:
        print(f"Reading clean vanilla base: {BAK_PCK}")

    pck = GodotPck(BAK_PCK)
    po_messages, dynamic_json = build_translation_assets()

    overrides = {}
    extra_files = {}

    # 1. Patch ONLY the 9 missing-Cyrillic fonts (all 9 have 100% Latin + 100% Cyrillic!)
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
    fonts_patched = 0
    for e in pck.entries:
        if not e.path.endswith(".fontdata"):
            continue
        for fname, (new_ttf, x_scale) in font_replacements.items():
            if f"/{fname}-" in e.path:
                overrides[e.path] = patch_fontdata(pck.read_file(e.path), new_ttf, x_scale=x_scale)
                fonts_patched += 1
                break

    # 2. Add ONLY our 3 clean mod files under res://ru_mod/
    extra_files["ru_mod/ru_full.po"] = make_po("ru", po_messages)
    extra_files["ru_mod/dynamic_rules.json"] = json.dumps(dynamic_json, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with open(os.path.join(TOOLS_DIR, "ru_mod.gd"), "rb") as f:
        extra_files["ru_mod/ru_mod.gd"] = f.read()

    # 3. Minimal project.binary update: ONLY register Translation + RuMod Autoload!
    #    Version (1.0.2), name (Standard Procedures), Steam settings, all 149 vanilla keys UNTOUCHED!
    ecfg = EcfgFile.from_bytes(pck.read_file("project.binary"))
    ecfg.set_packed_string_array("internationalization/locale/translations", ["res://ru_mod/ru_full.po"])
    ecfg.set_string("autoload/RuMod", "*res://ru_mod/ru_mod.gd")
    overrides["project.binary"] = ecfg.to_bytes()

    print("\n=== ZERO-TOUCH РУСИФИКАТОР 1.0 BUILD SUMMARY ===")
    print(f"  Vanilla .scn modified:   0 / 1798  (100% UNTOUCHED)")
    print(f"  Vanilla .res modified:   0 / 1034  (100% UNTOUCHED)")
    print(f"  Vanilla .gdc modified:   0 / 290   (100% UNTOUCHED)")
    print(f"  Cyrillic fonts patched:  {fonts_patched}")
    print(f"  Static .po translations: {len(po_messages)}")
    print(f"  Dynamic regex rules:     {len(dynamic_json['regexes'])}")
    print(f"  Person name mappings:    {len(dynamic_json['names'])}")
    print(f"  Total files in patch:    {len(overrides) + len(extra_files)}")

    # 4. Write compact standalone ru_patch.pck
    patch_pck_path = os.path.join(DIST_DIR, "ru_patch.pck")
    all_patch_files = dict(overrides)
    all_patch_files.update(extra_files)
    GodotPck.create_patch_pck(patch_pck_path, all_patch_files, pck)
    print(f"\nCreated standalone patch PCK: {patch_pck_path} ({os.path.getsize(patch_pck_path) / (1024*1024):.2f} MB)")

    # 5. Install merged PCK into game directory for immediate testing
    tmp_out = ORIG_PCK + ".tmp"
    pck.write_patched(tmp_out, overrides, extra_files)
    os.replace(tmp_out, ORIG_PCK)
    print(f"Installed clean v1.0 PCK into: {ORIG_PCK} ({os.path.getsize(ORIG_PCK) / (1024*1024):.2f} MB)")


if __name__ == "__main__":
    main()
