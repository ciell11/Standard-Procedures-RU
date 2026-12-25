<div align="center">

<a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
  <img src="assets/banner.png" alt="Русификатор Standard Procedures v1.3.0 Stable by ciell11" width="100%" />
</a>

<br/><br/>

<p>
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
    <img src="https://img.shields.io/badge/РЕЛИЗ-v1.3.0%20STABLE-DC1C22?style=for-the-badge&labelColor=0D0E12" alt="Version 1.3.0 Stable" />
  </a>
  <img src="https://img.shields.io/badge/ИГРА-v1.0.2%20–%20v1.0.8%2B-1A1D26?style=for-the-badge&labelColor=0D0E12" alt="Game v1.0.2 - v1.0.8+" />
  <img src="https://img.shields.io/badge/МУЛЬТИПЛЕЕР-100%25%20ЧИСТЫЙ-16A34A?style=for-the-badge&labelColor=0D0E12" alt="Multiplayer Safe" />
  <img src="https://img.shields.io/badge/НАГРУЗКА-0.012%20МС%2FКАДР-0284C7?style=for-the-badge&labelColor=0D0E12" alt="0.012 ms/frame" />
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases">
    <img src="https://img.shields.io/github/downloads/ciell11/Standard-Procedures-RU/total.svg?style=for-the-badge&label=%D0%A1%D0%9A%D0%90%D0%A7%D0%98%D0%92%D0%90%D0%9D%D0%98%D0%AF&color=DC1C22&labelColor=0D0E12&v=130" alt="Downloads" />
  </a>
  <a href="https://github.com/ciell11">
    <img src="https://img.shields.io/badge/АВТОР-ciell11-111318?style=for-the-badge&labelColor=0D0E12" alt="Author ciell11" />
  </a>
</p>

<p>
  <a href="#установка"><b>Установка</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#значки"><b>Значки 1:1</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#утилиты"><b>Сценарии F10</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#сравнение"><b>Сравнение</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#скриншоты"><b>Скриншоты</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#производительность"><b>FPS-тест</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#исходники"><b>Исходники</b></a>
</p>

<h1>Русификатор Standard Procedures — полный перевод на русский язык</h1>

<p>
  Полный перевод <b>Standard Procedures</b> (<code>v1.0.2 – v1.0.8+</code>, совместимо вплоть до <code>v1.1.0</code>, Godot 4.8): <b>2 571 строка</b>, <b>9 кириллических шрифтов</b> в стиле игры, <b>пиксель-перфектные 1:1 фракционные значки</b> (Лобби / ЗЕЛЕНОМАШ / СМОГ), обновлённая 4-вкладочная <b>Памятка оперативника (<code>F10</code>, перебинживается!)</b> со всеми сценариями заданий, переключение языка по <code>F9</code>, авто-фикс русской раскладки и 0% потери FPS (<code>0.012 мс/кадр</code>).
</p>

<br/>

<a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.3.0_Stable_by_ciell11.zip">
  <img src="assets/design/download_cta.png" alt="Скачать русификатор Standard Procedures v1.3.0 Stable by ciell11 (ZIP)" width="100%" />
</a>

<sub>
  <a href="https://ciell11.github.io/Standard-Procedures-RU/">Сайт проекта</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">Релиз v1.3.0 Stable</a>
  &nbsp;·&nbsp;
  <a href="docs/CHANGELOG.md">История версий</a>
  &nbsp;·&nbsp;
  <a href="docs/OFL_FONTS.md">Лицензии шрифтов (SIL OFL 1.1)</a>
</sub>

</div>

<br/>

<a id="установка"></a>
<img src="assets/design/sec_install.png" alt="01 — Установка за 1 шаг" width="100%" />

<br/>

<img src="assets/design/install_flow.png" alt="Схема установки за 3 шага" width="100%" />

```text
Standard Procedures/
├── Standard_Procedures.exe
├── Standard_Procedures.pck   ← оригинал игры (остаётся 100% нетронутым)
├── override.cfg              ← из архива
└── rus_ciell11/              ← из архива (скрипт, перевод, 9 шрифтов и значки)
```

<a id="совместимость"></a>
<details>
<summary><b>Уже стоят другие моды (например <code>AutoReloadMod</code>) — окно замены <code>override.cfg</code></b></summary>

<br/>

Если Windows просит заменить `override.cfg`, нажмите **«Пропустить»**, чтобы не затереть другой мод. Затем откройте `override.cfg` в Блокноте и допишите строку `RuMod` в `[autoload]` и секцию `[internationalization]` в конец:

```ini
[autoload]
AutoReloadMod="*res://AutoReloadMod/auto_reload.gd"
RuMod="*res://rus_ciell11/ru_mod.gd"

[internationalization]
locale/translations=PackedStringArray("res://rus_ciell11/ru_full.po")
```

Моды работают вместе без конфликтов.

</details>

<details>
<summary><b>Как полностью удалить русификатор</b></summary>

<br/>

Удалите папку `rus_ciell11` и уберите строку `RuMod=...` из `override.cfg` (или удалите `override.cfg`, если других модов нет). Оригинальные файлы игры не затрагиваются.

</details>

<br/>

<a id="значки"></a>
<img src="assets/design/sec_emblems.png" alt="02 — Значки мода в лобби и матче (v1.2.1)" width="100%" />

<br/>

<img src="assets/design/emblems_showcase.png" alt="Фракционные значки игроков с русификатором v1.2.1: Лобби, ЗЕЛЕНОМАШ, СМОГ и итоги матча" width="100%" />

<details>
<summary><b>Как работают значки в мультиплеере (без метки «Лобби с модами»)</b></summary>

<br/>

- Синхронизация идёт через стандартные метаданные участника Steam-лобби (`Steam.setLobbyMemberData`), без сетевых RPC и без изменения `SP_modded`.
- Игроки с `v1.2.1+` автоматически видят друг у друга значок русификатора (`[РУ]`, у автора — `[11]`), форма значка подстраивается под сторону: **скобки** в лобби и у наблюдателей, **круг** у ЗЕЛЕНОМАШ, **щит** у СМОГ.
- Игроки без мода не видят никаких значков и не получают ошибок. Значок остаётся виден даже если переключить язык игры на English (`F9`), и в любой момент отключается тумблером **«Значок мода в лобби»** в *Настройки → Геймплей*.

</details>

<br/>

<a id="утилиты"></a>
<img src="assets/design/sec_showcase.png" alt="03 — Утилиты и Памятка F10" width="100%" />

<br/>

<img src="assets/design/f10_showcase.png" alt="Памятка оперативника F10 со свободным курсором, смена языка F9, индикатор раскладки и Быстрый запуск" width="100%" />

<br/>

<a id="сравнение"></a>
<img src="assets/design/sec_compare.png" alt="04 — Почему именно этот мод" width="100%" />

<br/>

<img src="assets/design/comparison_card.png" alt="Сравнение обычных русификаторов и Русификатора v1.2.1 by ciell11" width="100%" />

<br/>

<a id="скриншоты"></a>
<img src="assets/design/sec_gallery.png" alt="05 — Галерея из игры v1.0.6" width="100%" />

<br/>

<table>
  <tr>
    <td width="50%" align="center">
      <a href="assets/design/frame_01_main.png">
        <img src="assets/design/frame_01_main.png" alt="Главное меню Standard Procedures v1.0.6 и плашка мода" width="100%" />
      </a>
    </td>
    <td width="50%" align="center">
      <a href="assets/design/frame_02_servers.png">
        <img src="assets/design/frame_02_servers.png" alt="Фильтры и теги серверов Standard Procedures v1.0.6 на русском" width="100%" />
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <a href="assets/design/frame_03_pause_ru.png">
        <img src="assets/design/frame_03_pause_ru.png" alt="Настройки и утилиты мода в меню паузы" width="100%" />
      </a>
    </td>
    <td width="50%" align="center">
      <a href="assets/design/frame_06_guide.png">
        <img src="assets/design/frame_06_guide.png" alt="Встроенная Памятка оперативника по клавише F10" width="100%" />
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <a href="assets/design/frame_07_emblems.png">
        <img src="assets/design/frame_07_emblems.png" alt="Фракционный значок СМОГ и раскрытая карточка игрока в матче" width="100%" />
      </a>
    </td>
    <td width="50%" align="center">
      <a href="assets/design/frame_05_hud.png">
        <img src="assets/design/frame_05_hud.png" alt="Матч: HUD, подсказки и инвентарь на русском" width="100%" />
      </a>
    </td>
  </tr>
</table>

<br/>

<a id="возможности"></a>
<img src="assets/design/sec_features.png" alt="06 — Ключевые возможности" width="100%" />

<br/>

<img src="assets/design/features_grid.png" alt="Сетка возможностей русификатора v1.2.1" width="100%" />

<br/>

| Элемент управления | Действие |
| :--- | :--- |
| <kbd>F9</kbd> | Мгновенное переключение **Русский / English** прямо в матче или меню без перезапуска |
| <kbd>F10</kbd> *(перебинд)* | 4-вкладочная **«Памятка оперативника»** (все 14 сценариев заданий, бой/перезарядка, кошелёк/роли, клавиши) — курсор мыши разблокируется сам |
| **Настройки → ВИДЕО** | Выбор языка, **Плашка при запуске**, **Водяной знак в игре**, **Счётчик FPS**, **Часы на экране** |
| **Настройки → ГЕЙМПЛЕЙ** | **Значок мода в лобби**, **Индикатор раскладки `КЛАВ: RU/EN`**, **Быстрый запуск (без интро)**, кнопка **Памятки** и **переназначение её клавиши (`Кл.: F10`)** |
| **Авто-фикс RU-раскладки** | Клавиши <kbd>R</kbd>, <kbd>F</kbd>, <kbd>Z</kbd>, <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd>, <kbd>E</kbd>, <kbd>Q</kbd> работают даже при включённой русской раскладке |

<br/>

<a id="производительность"></a>
<img src="assets/design/sec_bench.png" alt="07 — Тест производительности" width="100%" />

<br/>

<img src="assets/design/benchmark_card.png" alt="Бенчмарк производительности v1.2.1 Stable на Standard Procedures v1.0.6" width="100%" />

<details>
<summary><b>Подробная таблица замеров (живой стенд Standard Procedures v1.0.6, Vulkan Forward+)</b></summary>

<br/>

| Метрика | `v1.1.1` (до оптимизации) | `v1.3.0 Stable` (`v1.0.8`) | Результат |
| :--- | :---: | :---: | :---: |
| Нагрузка `RuMod._process()` | `~0.1–0.3 мс/кадр` | **`0.012 мс/кадр`** | **< 0.07% кадра 60 FPS** |
| 600 вызовов динамического переводчика | `8 954 мкс` (`15.0 мкс/вызов`) | **`242 мкс`** (`0.40 мкс/вызов`) | **×37+ быстрее** |
| Пинг-понг / мерцание HUD | `56×` за 4 секунды | **`0×`** (нативный C++ `TranslationServer`) | **Полностью устранён** |
| FPS в игре | просадки в бою | **1 в 1 с оригиналом (`467 FPS` меню / `214 FPS` матч)** | **0% потери FPS** |
| Ошибки движка (`stderr` / RPC) | `0` | **`0`** | **Идеально чисто** |

</details>

<br/>

<a id="исходники"></a>
<img src="assets/design/sec_dev.png" alt="08 — Архитектура и сборка" width="100%" />

<br/>

<details>
<summary><b>Структура репозитория и сборка ZIP из исходников</b></summary>

<br/>

```text
Standard-Procedures-RU/
├── mod/
│   ├── override.cfg                # Конфиг автозагрузки Godot 4 (UTF-8 без BOM)
│   └── rus_ciell11/
│       ├── ru_mod.gd               # Основной скрипт локализации, утилит и значков
│       ├── ru_full.po              # Словарь (2 571 строка)
│       ├── dynamic_rules.json      # Правила динамического перевода
│       └── emblems/                # 12 пиксель-перфектных 1:1 эмблем (24×24 и 20×20 PNG)
├── translations/                   # Исходные JSON-словари (batch1..batch5)
├── tools/
│   ├── build_ru_mod_v1.py          # Сборка словаря и патч 9 кириллических шрифтов
│   └── build_dragdrop_v130.py      # Упаковщик релизного ZIP v1.3.0
├── assets/                         # Графика досье и живые скриншоты игры v1.0.8
└── docs/
    ├── index.html                  # Лендинг на GitHub Pages
    ├── CHANGELOG.md                # История версий
    └── OFL_FONTS.md                # Лицензии шрифтов
```

Требуется Python 3.10+:

```bash
python tools/build_dragdrop_v130.py
```

Скрипт соберёт `Standard_Procedures_RU_v1.3.0_Stable_by_ciell11.zip` из исходников.

</details>

<details>
<summary><b>Частые вопросы (FAQ) — мультиплеер, значки, версии игры</b></summary>

<br/>

- **Работает ли русификатор в мультиплеере?**  
  Да, на 100%. Оригинальный `Standard_Procedures.pck` не меняется, сетевые RPC не трогаются, лобби не помечается как модифицированное — можно играть на любых серверах и с друзьями без мода.
- **Кто видит значок русификатора возле ника?**  
  Все игроки в лобби, у которых стоит версия `v1.2.1` и выше (включая тех, кто переключил текст на English через `F9`). Игроки без мода или со старой версией ничего не увидят и не получат ошибок. При желании значок отключается в *Настройки → Геймплей → Значок мода в лобби*.
- **Какие версии Standard Procedures поддерживаются?**  
  Полностью проверено на `v1.0.2`, `v1.0.3`, `v1.0.5`, `v1.0.6`, `v1.0.7` и `v1.0.8` (совместимо вплоть до `v1.1.0`, Godot 4.8) — включая новые настройки, вкладки Галереи, фильтры/теги, кнопки мыши и новое оружие.
- **Как открыть памятку, переназначить её клавишу или вернуть английский язык?**  
  `F10` открывает 4-вкладочную «Памятку оперативника» со сценариями заданий (клавишу можно перебиндить в *Настройки → Геймплей → Кл.: F10*, а `Backspace` сбрасывает обратно на `F10`), `F9` мгновенно переключает **Русский / English**.

</details>

<br/>

<div align="center">
  <a href="https://github.com/ciell11">
    <img src="assets/design/footer_banner.png" alt="Standard Procedures — Русификатор v1.2.1 Stable by ciell11" width="100%" />
  </a>
</div>
