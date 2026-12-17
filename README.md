<p align="center">
  <img src="assets/banner.png" alt="Standard Procedures — Полный русификатор v1.1.2 Stable by ciell11" width="100%">
</p>

<p align="center">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest"><img src="https://img.shields.io/badge/ВЕРСИЯ-1.1.2%20STABLE-D81C1C?style=for-the-badge" alt="Version 1.1.2 Stable"></a>
  <img src="https://img.shields.io/badge/ИГРА-v1.0.2%20(Godot%204.8)-141418?style=for-the-badge" alt="Game v1.0.2">
  <img src="https://img.shields.io/badge/МУЛЬТИПЛЕЕР-100%25%20ЧИСТЫЙ-1B8A3A?style=for-the-badge" alt="Multiplayer Safe">
  <img src="https://img.shields.io/badge/НАГРУЗКА-0.013%20МС%2FКАДР-141418?style=for-the-badge" alt="0.013 ms/frame">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest"><img src="https://img.shields.io/github/downloads/ciell11/Standard-Procedures-RU/total?style=for-the-badge&label=%D0%A1%D0%9A%D0%90%D0%A7%D0%98%D0%92%D0%90%D0%9D%D0%98%D0%99&color=D81C1C" alt="Downloads"></a>
  <a href="https://github.com/ciell11"><img src="https://img.shields.io/badge/АВТОР-ciell11-0D0D10?style=for-the-badge" alt="by ciell11"></a>
</p>

<p align="center">
  <b>Полный, оптимизированный и 100% безопасный для мультиплеера русификатор для <i>Standard Procedures</i>.</b><br>
  Не изменяет оригинальный <code>Standard_Procedures.pck</code> • Без батников • Мгновенное переключение <code>RU ↔ EN</code> по <code>F9</code>
</p>

<p align="center">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip">
    <img src="https://img.shields.io/badge/%E2%AC%87%20%D0%A1%D0%9A%D0%90%D0%A7%D0%90%D0%A2%D0%AC%20v1.1.2%20STABLE%20(ZIP%2C%201.18%20MB)-D81C1C?style=for-the-badge" alt="Скачать v1.1.2 Stable">
  </a>
</p>

---

```text
╔════════════════════════════════════════════════════════════════════════════╗
║  [ ДОСЬЕ #1996-RU ]   STANDARD PROCEDURES — ПОЛНАЯ ЛОКАЛИЗАЦИЯ v1.1.2     ║
║  СТАТУС: STABLE       •  МУЛЬТИПЛЕЕР: OK  •  МЕТКА МОДОВ: ОТСУТСТВУЕТ     ║
║  АВТОРСКАЯ СБОРКА:    by ciell11          •  ЛИЦЕНЗИЯ: MIT + SIL OFL 1.1  ║
╚════════════════════════════════════════════════════════════════════════════╝
```

## Скачать и установить (1 шаг, без батников)

> [!IMPORTANT]
> **Скачайте готовый архив [`Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip`](https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip)** (или откройте страницу **[Releases](https://github.com/ciell11/Standard-Procedures-RU/releases/latest)**).

1. Распакуйте из архива **файл `override.cfg`** и **папку `rus_ciell11`** прямо в корневую папку с игрой (туда, где лежит `Standard_Procedures.exe`):
   ```text
   Standard Procedures/
   ├── Standard_Procedures.exe
   ├── Standard_Procedures.pck      ← остаётся на 100% оригинальным!
   ├── override.cfg                 ← [из архива]
   └── rus_ciell11/                 ← [из архива]
       ├── ru_mod.gd
       ├── ru_full.po
       ├── dynamic_rules.json
       └── ru_fonts.pck
   ```
2. **Всё!** Запускайте игру — русификатор активируется автоматически.

**Удаление:** просто удалите `override.cfg` и папку `rus_ciell11` из папки игры.

---

## Скриншоты из игры

<table>
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/01_main_menu_splash.png" alt="Главное меню и угловая заставка"><br>
      <sub><b>Главное меню + фирменная угловая заставка в стиле игры</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/04_server_browser.png" alt="Список серверов и фильтры"><br>
      <sub><b>Поиск серверов, режимы, карты и фильтры (SpinBox + лобби)</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/02_pause_settings_ru.png" alt="Настройки в паузе (RU)"><br>
      <sub><b>Настройки мода прямо во время матча (Меню паузы → Настройки)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/03_pause_settings_en.png" alt="Мгновенное переключение на EN"><br>
      <sub><b>Мгновенный возврат к оригинальному English без перезапуска (F9)</b></sub>
    </td>
  </tr>
  <tr>
    <td colspan="2" align="center">
      <img src="assets/screenshots/05_ingame_hud.png" alt="Интерфейс в матче и подсказки управления" width="88%"><br>
      <sub><b>Матч: HUD, подсказки клавиш, вес инвентаря (0.7кг / 20.0кг) — без мерцания и потери FPS</b></sub>
    </td>
  </tr>
</table>

---

## Ключевые особенности `v1.1.2 Stable`

- **Полный перевод всей игры (2 497+ статических строк + динамический движок):**
  - Главное меню, создание и поиск лобби, кастомизация (одежда, описания фракций), настройки, титры.
  - Все режимы, карты, брифинги, наборы снаряжения, описания оружия и предметов, газета, советы в паузе, системные сообщения чата и 688 славянских имён/фамилий.
  - Полная кириллизация всех 9 недостающих шрифтов игры ([подробнее о SIL OFL шрифтах](docs/OFL_FONTS.md)) с подгонкой пропорций и сохранением ретро-эстетики 1996 года.
- **100% чистый мультиплеер (Zero-Touch архитектура):**
  - Оригинальный `Standard_Procedures.pck` (все 1 798 `.scn`, 1 034 `.res`, 290 `.gdc` и `project.binary`) **вообще не модифицируется**.
  - Не вешает на лобби метку *«Лобби с модами»* (`SP_modded`), не меняет версию игры (`1.0.2`), не ломает RPC NodePath и полностью совместим с игроками без мода.
- **Нулевая нагрузка на FPS (`0.013 мс / кадр`):**
  - Все динамические строки регистрируются в нативном C++ `TranslationServer` (`Translation.add_message()`) — нулевая перезапись `.text`, ноль мерцания HUD и ноль лишних пересчётов интерфейса.
  - Движок динамического перевода работает через O(1)-словари, префикс/суффикс-таблицы, ASCII-фильтр и ограниченный кэш (`0.34 мкс / вызов`, в **43×** быстрее RegEx-перебора).
  - 99% 3D-объектов в бою (пули, гильзы, частицы, рэгдоллы) отсекаются мгновенно в O(1).
- **Фикс русской раскладки клавиатуры (`RU`):**
  - В ванильной игре `SaveSystem` привязывает клавиши только по `keycode`, из-за чего при включённой русской раскладке (например, после чата) переставали работать `R`, `F`, `Z`, `WASD`, `E`, `Q`.
  - Мод автоматически дублирует игровые привязки через `physical_keycode` — **перезарядка и всё управление работают на любой раскладке (RU и EN)**.
- **Живые настройки прямо в игре и QoL-функции:**
  - Переключение **Русский ↔ English** в Настройках (главное меню и пауза) или горячей клавишей **`F9`**.
  - Опциональные тумблеры в Настройках: **Заставка при запуске**, **Водяной знак в игре**, **Счётчик FPS**, **Часы на экране** (сохраняются отдельно в `user://ru_mod_settings.cfg`, ванильные сохранения не трогаются).

---

## Замеры производительности (Live Benchmark)

Замер на карте `Firm (Practice)` со спавном игрока (`Human`), активным HUD, инвентарём и подсказками управления (1280×720, Vulkan Forward+):

| Метрика | Ванилла (без мода) | `v1.1.1` (до оптимизации) | **`v1.1.2 Stable`** |
| :--- | :---: | :---: | :---: |
| **Нагрузка `RuMod._process()`** | `0.000 мс` | `~0.53 мс` спайки (10Hz) | **`0.013 мс` / кадр** |
| **Пинг-понг перезаписи HUD (4 сек)** | `0` | `56×` на 5 элементов | **`0` (C++ `TranslationServer`)** |
| **600 вызовов динамического перевода** | — | `8 954 мкс` (`15.0 мкс`) | **`207 мкс` (`0.34 мкс`, ×43)** |
| **Средний FPS (открытый матч)** | `150–230 FPS` | просадки на пинг-понге | **`226 FPS` (= ванилла)** |
| **Ошибки / предупреждения в консоли** | `0` | `0` | **`0`** |

---

## Подсказка по ручной перезарядке в Standard Procedures

> [!TIP]
> В *Standard Procedures* перезарядка полностью ручная (одно нажатие `R` само не меняет магазин):
> 1. Освободите вторую руку и нажмите **`R`** — вынуть пустой магазин из оружия.
> 2. Бросьте/уберите пустой магазин (**`Q`** или **`Tab`**) и нажмите **`Z`**, чтобы быстро достать свежий магазин во вторую руку.
> 3. Снова нажмите **`R`** — вставить новый магазин в оружие.
> 4. Если патронник пустой — нажмите **`F`**, чтобы передёрнуть затвор.
> *(Благодаря встроенному фиксу раскладки клавиши `R`, `F` и `Z` теперь срабатывают даже при русской раскладке `RU`.)*

---

## Структура репозитория и сборка из исходников

Репозиторий содержит **только исходный код мода, переводы и инструментарий** (без проприетарных файлов игры):

```text
├── assets/                   # Баннер и живые скриншоты из игры
├── docs/
│   ├── CHANGELOG.md          # Полная история изменений (v1.0 → v1.1.2 Stable)
│   └── OFL_FONTS.md          # Таблица 9 открытых SIL OFL шрифтов и их метрик
├── mod/                      # Исходники Drag-and-Drop мода
│   ├── override.cfg          # Нативный хук Godot 4 (autoload + .po)
│   └── rus_ciell11/
│       ├── ru_mod.gd         # Основной скрипт локализации, UI и оптимизаций (GDScript)
│       ├── ru_full.po        # 2 497 статических переводов (UTF-8 gettext)
│       └── dynamic_rules.json# O(1)-словари, префиксы, суффиксы, имена, RegEx
├── tools/                    # Открытый Python-инструментарий для Godot 4.8
│   ├── pck_lib.py            # Lossless парсер/сборщик Godot PCK v4
│   ├── rsrc_lib.py           # Lossless парсер/сборщик Godot RSRC/RSCC v6
│   ├── gdc_lib.py            # Парсер байткода GDSC v101
│   ├── ecfg_lib.py           # Парсер project.binary (ECFG)
│   ├── build_ru_mod_v1.py    # Генератор .po, dynamic_rules.json и .fontdata
│   └── build_dragdrop_v112.py# Сборщик финального Drag-and-Drop ZIP-релиза
└── translations/             # Валидированные пакеты перевода (batch1..5_ru.json)
```

### Сборка релиза локально
Требуется **Python 3.12+**, оригинальный `Standard_Procedures.pck` (копия как `Standard_Procedures.pck.bak`) и 9 шрифтов SIL OFL в `work/cyr_fonts/`:
```bash
python tools/build_dragdrop_v112.py
```
Скрипт соберёт `ru_fonts.pck`, `ru_full.po`, `dynamic_rules.json`, `override.cfg` и упакует готовый архив `Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip`.

---

## Лицензия и авторство

- **Автор русификатора:** **ciell11**
- **Лицензия кода и переводов:** [MIT License](LICENSE)
- **Шрифты:** [SIL Open Font License 1.1](docs/OFL_FONTS.md)
- *Standard Procedures* © Hipton / Autoslug Systems. Данный проект является независимой фанатской локализацией и не распространяет оригинальные файлы игры.
