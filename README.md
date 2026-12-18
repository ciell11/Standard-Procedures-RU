<p align="center">
  <img src="assets/banner.png" alt="Standard Procedures — Полный русификатор v1.1.2 Stable by ciell11" width="100%">
</p>

<p align="center">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest"><img src="https://img.shields.io/badge/ВЕРСИЯ-1.1.2%20STABLE-D81C1C?style=for-the-badge" alt="Version 1.1.2 Stable"></a>
  <img src="https://img.shields.io/badge/ИГРА-v1.0.2%20%2F%20v1.0.3-141418?style=for-the-badge" alt="Game v1.0.2 / v1.0.3">
  <img src="https://img.shields.io/badge/МУЛЬТИПЛЕЕР-100%25%20ЧИСТЫЙ-1B8A3A?style=for-the-badge" alt="Multiplayer Safe">
  <img src="https://img.shields.io/badge/НАГРУЗКА-0.013%20МС%2FКАДР-141418?style=for-the-badge" alt="0.013 ms/frame">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest"><img src="https://img.shields.io/github/downloads/ciell11/Standard-Procedures-RU/total?style=for-the-badge&label=%D0%A1%D0%9A%D0%90%D0%A7%D0%98%D0%92%D0%90%D0%9D%D0%98%D0%99&color=D81C1C" alt="Downloads"></a>
  <a href="https://github.com/ciell11"><img src="https://img.shields.io/badge/АВТОР-ciell11-0D0D10?style=for-the-badge" alt="by ciell11"></a>
</p>

<p align="center">
  <b>Полный, оптимизированный и 100% безопасный для мультиплеера русификатор для <i>Standard Procedures</i> (Godot 4.8).</b><br>
  Оригинальный <code>Standard_Procedures.pck</code> не изменяется • Установка за 1 шаг • Мгновенное переключение <code>RU ↔ EN</code> по <code>F9</code>
</p>

<p align="center">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip">
    <img src="https://img.shields.io/badge/%E2%AC%87%20%D0%A1%D0%9A%D0%90%D0%A7%D0%90%D0%A2%D0%AC%20v1.1.2%20STABLE%20(ZIP%2C%201.18%20MB)-D81C1C?style=for-the-badge" alt="Скачать v1.1.2 Stable">
  </a>
</p>

<p align="center">
  <a href="#установка">Установка</a> &nbsp;•&nbsp;
  <a href="#скриншоты">Скриншоты</a> &nbsp;•&nbsp;
  <a href="#возможности">Возможности</a> &nbsp;•&nbsp;
  <a href="#производительность">FPS-тест</a> &nbsp;•&nbsp;
  <a href="#совместимость-с-другими-модами">Другие моды</a> &nbsp;•&nbsp;
  <a href="#исходный-код-и-сборка">Исходники</a>
</p>

---

## Установка

> [!IMPORTANT]
> **Скачайте архив [`Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip`](https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip)** со страницы **[Releases](https://github.com/ciell11/Standard-Procedures-RU/releases/latest)**.

1. Распакуйте файл **`override.cfg`** и папку **`rus_ciell11`** прямо в корневую папку с игрой (рядом с `Standard_Procedures.exe`):

```text
Standard Procedures/
├── Standard_Procedures.exe
├── Standard_Procedures.pck      ← остаётся на 100% оригинальным
├── override.cfg                 ← [из архива]
└── rus_ciell11/                 ← [из архива]
    ├── ru_mod.gd
    ├── ru_full.po
    ├── dynamic_rules.json
    └── ru_fonts.pck
```

2. Запустите игру — русификатор подключится автоматически (поддерживаются **`v1.0.2`** и **`v1.0.3`**).

> **Удаление:** просто удалите `override.cfg` и папку `rus_ciell11` — игра мгновенно вернётся в исходное состояние.

<a id="совместимость-с-другими-модами"></a>
<details>
<summary><b>У вас уже стоят другие моды (в папке уже есть <code>override.cfg</code>)? Нажмите сюда</b></summary>
<br>

Если при копировании Windows пишет, что `override.cfg` уже существует (например, у вас установлен `AutoReloadMod` или другой drag-and-drop мод):

1. Нажмите **«Пропустить этот файл»** (папка `rus_ciell11` скопируется отдельно).
2. Откройте ваш `override.cfg` в Блокноте и просто **допишите** строки русификатора, не удаляя чужой мод:

```ini
[autoload]

AutoReloadMod="*res://auto_reload_mod/auto_reload_mod.gd"
RuMod="*res://rus_ciell11/ru_mod.gd"

[internationalization]

locale/translations=PackedStringArray("res://rus_ciell11/ru_full.po")
```

Оба мода будут работать одновременно без конфликтов.

</details>

---

## Скриншоты

<table>
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/01_main_menu_splash.png" alt="Главное меню v1.0.3 и угловая заставка"><br>
      <sub><b>Главное меню (v1.0.3) + фирменная угловая заставка в стиле игры</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/04_server_browser.png" alt="Поиск серверов и фильтры"><br>
      <sub><b>Поиск серверов, режимы, карты и фильтры (SpinBox + лобби)</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/02_pause_settings_ru.png" alt="Настройки в меню паузы (RU)"><br>
      <sub><b>Настройки мода прямо в матче (Меню паузы → Настройки)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/03_pause_settings_en.png" alt="Мгновенное переключение на EN"><br>
      <sub><b>Мгновенный возврат на оригинальный English по F9 или из Настроек</b></sub>
    </td>
  </tr>
  <tr>
    <td colspan="2" align="center">
      <img src="assets/screenshots/05_ingame_hud.png" alt="Интерфейс в матче и инвентарь" width="90%"><br>
      <sub><b>В матче: HUD, подсказки клавиш, вес инвентаря (0.7кг / 20.0кг) — без мерцания и просадок FPS</b></sub>
    </td>
  </tr>
</table>

---

## Возможности

<table>
  <tr>
    <td width="50%" valign="top">
      <b>Полная локализация (2 500+ строк)</b><br><br>
      Переведены все меню, лобби, кастомизация, режимы, карты, оружие, снаряжение, брифинги, газета, советы, системные сообщения, попапы <code>v1.0.3</code> и 688 славянских имён/фамилий. Все 9 недостающих шрифтов заменены на <a href="docs/OFL_FONTS.md">SIL OFL-аналоги</a> с точной подгонкой пропорций.
    </td>
    <td width="50%" valign="top">
      <b>100% чистый мультиплеер (Zero-Touch)</b><br><br>
      Оригинальный <code>Standard_Procedures.pck</code> (все 1 798 сцен, 1 034 ресурса и 291 скрипт) остаётся полностью нетронутым. Не появляется метка <i>«Лобби с модами»</i>, <code>0</code> ошибок RPC, полная совместимость с игроками без мода.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <b>Нулевая нагрузка на FPS (0.013 мс/кадр)</b><br><br>
      Динамический перевод работает через нативный C++ <code>TranslationServer</code> — никакого мерцания HUD и лишних пересчётов layout. O(1)-словари, ASCII-фильтр и кэш ускоряют перевод в <b>43 раза</b>, а 3D-объекты в бою отсекаются мгновенно.
    </td>
    <td width="50%" valign="top">
      <b>Фикс русской раскладки (RU) + QoL</b><br><br>
      Автоматическое дублирование клавиш через <code>physical_keycode</code> — управление (<code>WASD</code>, <code>R</code>, <code>F</code>, <code>Z</code>, <code>E</code>, <code>Q</code>) работает даже при активной русской раскладке. В Настройках доступны: смена языка (<b>F9</b>), Заставка, Водяной знак, Счётчик FPS и Часы.
    </td>
  </tr>
</table>

---

## Производительность

Живой замер на карте `Firm (Practice)` со спавном игрока (`Human`), активным HUD, инвентарём и подсказками управления (`1280×720`, `Vulkan Forward+`):

| Метрика | Ванилла (без мода) | `v1.1.1` (до оптимизации) | **`v1.1.2 Stable`** |
| :--- | :---: | :---: | :---: |
| **Нагрузка `RuMod._process()`** | `0.000 мс` | `~0.53 мс` спайки (10Hz) | **`0.013 мс` / кадр** |
| **Пинг-понг перезаписи HUD (4 сек)** | `0` | `56×` на 5 элементов | **`0` (C++ `TranslationServer`)** |
| **600 вызовов динамического перевода** | — | `8 954 мкс` (`15.0 мкс`) | **`207 мкс` (`0.34 мкс`, ×43)** |
| **Средний FPS в матче** | `150–230 FPS` | просадки на пинг-понге | **`226 FPS` (= ванилла)** |
| **Ошибки / предупреждения в логе** | `0` | `0` | **`0`** |

---

## Исходный код и сборка

<details>
<summary><b>Структура репозитория и локальная сборка (для разработчиков)</b></summary>
<br>

Репозиторий содержит **только оригинальный код мода, переводы и инструментарий** (без файлов игры):

```text
├── assets/                   # Баннер и живые скриншоты (v1.0.3)
├── docs/
│   ├── CHANGELOG.md          # Полная история версий (v1.0 → v1.1.2 Stable)
│   └── OFL_FONTS.md          # Таблица 9 шрифтов SIL OFL 1.1 и их метрик
├── mod/                      # Исходники Drag-and-Drop мода
│   ├── override.cfg          # Хук Godot 4 (autoload + .po)
│   └── rus_ciell11/
│       ├── ru_mod.gd         # Движок локализации, UI, фикс RU-раскладки (GDScript)
│       ├── ru_full.po        # 2 500+ статических переводов (UTF-8 gettext)
│       └── dynamic_rules.json# O(1)-словари, префиксы, суффиксы, имена, RegEx
├── tools/                    # Python-инструментарий для бинарников Godot 4.8
│   ├── pck_lib.py            # Lossless парсер/сборщик Godot PCK v4
│   ├── rsrc_lib.py           # Lossless парсер/сборщик Godot RSRC/RSCC v6
│   ├── gdc_lib.py            # Парсер байткода GDSC v101
│   ├── ecfg_lib.py           # Парсер project.binary (ECFG)
│   ├── build_ru_mod_v1.py    # Генератор .po, dynamic_rules.json и .fontdata
│   └── build_dragdrop_v112.py# Сборщик финального ZIP-релиза
└── translations/             # Валидированные пакеты перевода (batch1..5_ru.json)
```

**Сборка из исходников** (требуется Python 3.12+, оригинальный `Standard_Procedures.pck` и 9 шрифтов SIL OFL в `work/cyr_fonts/`):

```bash
python tools/build_dragdrop_v112.py
```

</details>

- **История изменений:** [docs/CHANGELOG.md](docs/CHANGELOG.md)
- **Шрифты и лицензии:** [docs/OFL_FONTS.md](docs/OFL_FONTS.md) • [MIT License](LICENSE)

---

<p align="center">
  <sub><b>STANDARD PROCEDURES — РУСИФИКАТОР v1.1.2 STABLE</b> &nbsp;•&nbsp; Created by <a href="https://github.com/ciell11"><b>ciell11</b></a> &nbsp;•&nbsp; Желтогород, 1996</sub><br>
  <sub><i>Standard Procedures © Hipton / Autoslug Systems. Независимая фанатская локализация; оригинальные файлы игры не распространяются.</i></sub>
</p>
