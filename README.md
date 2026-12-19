<div align="center">

<a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
  <img src="assets/banner.png" alt="Standard Procedures — Полный русификатор v1.1.2 Stable by ciell11" width="100%" />
</a>

<br/><br/>

<p>
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
    <img src="https://img.shields.io/badge/РЕЛИЗ-v1.1.2%20STABLE-DC1C22?style=for-the-badge&labelColor=0D0E12" alt="Version 1.1.2 Stable" />
  </a>
  <img src="https://img.shields.io/badge/ИГРА-v1.0.2%20%2F%20v1.0.3-1A1D26?style=for-the-badge&labelColor=0D0E12" alt="Game v1.0.2 / v1.0.3" />
  <img src="https://img.shields.io/badge/МУЛЬТИПЛЕЕР-100%25%20ЧИСТЫЙ-16A34A?style=for-the-badge&labelColor=0D0E12" alt="Multiplayer Safe" />
  <img src="https://img.shields.io/badge/НАГРУЗКА-0.013%20МС%2FКАДР-0284C7?style=for-the-badge&labelColor=0D0E12" alt="0.013 ms/frame" />
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases">
    <img src="https://img.shields.io/github/downloads/ciell11/Standard-Procedures-RU/total?style=for-the-badge&label=%D0%A1%D0%9A%D0%90%D0%A7%D0%98%D0%92%D0%90%D0%9D%D0%98%D0%AF&color=DC1C22&labelColor=0D0E12" alt="Downloads" />
  </a>
  <a href="https://github.com/ciell11">
    <img src="https://img.shields.io/badge/АВТОР-ciell11-111318?style=for-the-badge&labelColor=0D0E12" alt="Author ciell11" />
  </a>
</p>

<p>
  <a href="#установка"><b>Установка</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#скриншоты"><b>Скриншоты</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#возможности"><b>Возможности</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#производительность"><b>FPS-тест</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#совместимость"><b>Другие моды</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#исходники"><b>Исходники</b></a>
</p>

<h1>Русификатор Standard Procedures — полный перевод на русский язык</h1>

<p>
  Полная русская локализация для игры <b>Standard Procedures</b> (Godot 4) с адаптированными кириллическими шрифтами, 100% безопасным мультиплеером без метки модифицированного лобби, нулевой потерей FPS и мгновенным переключением языка по <code>F9</code>.
</p>

<br/>

<a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip">
  <img src="assets/design/download_cta.png" alt="Скачать русификатор Standard Procedures v1.1.2 Stable by ciell11 (ZIP)" width="100%" />
</a>

<sub>
  <a href="https://ciell11.github.io/Standard-Procedures-RU/">Веб-страница проекта</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">Страница релиза v1.1.2 Stable</a>
  &nbsp;·&nbsp;
  <a href="docs/CHANGELOG.md">История изменений</a>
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
└── rus_ciell11/              ← из архива
```

<a id="совместимость"></a>
<details>
<summary><b>У меня уже стоят другие моды (например <code>AutoReloadMod</code>) — окно замены <code>override.cfg</code></b></summary>

<br/>

Если Windows спрашивает о замене `override.cfg`, нажмите **«Пропустить»** (чтобы не стереть уже установленный мод), а затем откройте ваш `override.cfg` в Блокноте и просто допишите строку `RuMod` в секцию `[autoload]`:

```ini
[autoload]
AutoReloadMod="*res://AutoReloadMod/auto_reload.gd"
RuMod="*res://rus_ciell11/ru_mod.gd"
```

Оба мода работают одновременно без конфликтов.

</details>

<details>
<summary><b>Как полностью удалить русификатор</b></summary>

<br/>

Удалите папку `rus_ciell11` и уберите строку `RuMod=...` из `override.cfg` (или удалите `override.cfg`, если других модов нет). Оригинальные файлы игры не изменяются.

</details>

<br/>

<a id="скриншоты"></a>
<img src="assets/design/sec_gallery.png" alt="02 — Скриншоты из игры" width="100%" />

<br/>

<table>
  <tr>
    <td width="50%" align="center">
      <a href="assets/design/frame_01_main.png">
        <img src="assets/design/frame_01_main.png" alt="Главное меню v1.0.3 и угловая заставка" width="100%" />
      </a>
    </td>
    <td width="50%" align="center">
      <a href="assets/design/frame_02_servers.png">
        <img src="assets/design/frame_02_servers.png" alt="Поиск серверов и фильтры" width="100%" />
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <a href="assets/design/frame_03_pause_ru.png">
        <img src="assets/design/frame_03_pause_ru.png" alt="Настройки в паузе (RU)" width="100%" />
      </a>
    </td>
    <td width="50%" align="center">
      <a href="assets/design/frame_04_pause_en.png">
        <img src="assets/design/frame_04_pause_en.png" alt="Переключение на English по F9" width="100%" />
      </a>
    </td>
  </tr>
</table>

<div align="center">
  <a href="assets/design/frame_05_hud.png">
    <img src="assets/design/frame_05_hud.png" alt="Матч: HUD, подсказки и инвентарь" width="84%" />
  </a>
</div>

<br/>

<a id="возможности"></a>
<img src="assets/design/sec_features.png" alt="03 — Ключевые возможности" width="100%" />

<br/>

<img src="assets/design/features_grid.png" alt="Сетка возможностей русификатора" width="100%" />

<br/>

| Элемент управления | Действие |
| :--- | :--- |
| <kbd>F9</kbd> | Мгновенное переключение **Русский / English** прямо во время игры или в меню (с сохранением в `user://ru_mod_settings.cfg`) |
| **Настройки → РУСИФИКАТОР 1.1.2** | Выбор языка, **Заставка при запуске**, **Водяной знак**, **Счётчик FPS**, **Часы на экране** (работает и в паузе) |
| **Фикс RU-раскладки** | Клавиши <kbd>R</kbd>, <kbd>F</kbd>, <kbd>Z</kbd>, <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd>, <kbd>E</kbd>, <kbd>Q</kbd> срабатывают автоматически, даже если осталась включена русская раскладка |

<br/>

<a id="производительность"></a>
<img src="assets/design/sec_bench.png" alt="04 — Производительность" width="100%" />

<br/>

<img src="assets/design/benchmark_card.png" alt="Бенчмарк производительности v1.1.1 vs v1.1.2 Stable" width="100%" />

<details>
<summary><b>Подробная таблица замеров (стенд Firm / Practice, Vulkan Forward+)</b></summary>

<br/>

| Метрика | `v1.1.1` (до патча) | `v1.1.2 Stable` | Результат |
| :--- | :---: | :---: | :---: |
| 600 вызовов динамического переводчика | `8 954 мкс` (`15.0 мкс/вызов`) | **`207 мкс`** (`0.34 мкс/вызов`) | **×43 быстрее** |
| Нагрузка `RuMod._process()` | `~0.1–0.3 мс/кадр` | **`0.013 мс/кадр`** | **< 0.08% кадра 60 FPS** |
| Пинг-понг / мерцание HUD | `56×` за 4 секунды | **`0×`** (нативный C++ `TranslationServer`) | **Полностью устранён** |
| FPS в живом матче | просадки в бою | **1 в 1 с оригиналом (`226 FPS`)** | **0% потери FPS** |
| Ошибки движка (`stderr` / RPC) | `0` | **`0`** | **Идеально чисто** |

</details>

<br/>

<a id="исходники"></a>
<img src="assets/design/sec_dev.png" alt="05 — Исходный код и сборка" width="100%" />

<br/>

<details>
<summary><b>Структура репозитория и сборка ZIP из исходников</b></summary>

<br/>

```text
Standard-Procedures-RU/
├── mod/
│   ├── override.cfg                # Конфиг автозагрузки Godot 4
│   └── rus_ciell11/                # Автозагружаемый скрипт ru_mod.gd, перевод и 9 шрифтов SIL OFL
├── translations/                   # Исходные JSON-словари локализации (batch1..batch5)
├── tools/
│   ├── build_ru_mod_v1.py          # Сборка и валидация словаря / шрифтов
│   └── build_dragdrop_v112.py      # Упаковщик релизного ZIP-архива
├── assets/                         # Графика досье и скриншоты игры
└── docs/
    ├── CHANGELOG.md                # Полная история версий
    └── OFL_FONTS.md                # Лицензии шрифтов
```

Требуется Python 3.10+:

```bash
python tools/build_dragdrop_v112.py
```

Скрипт соберёт актуальный `Standard_Procedures_RU_v1.1.2_Stable_by_ciell11.zip` из исходников `mod/`.

</details>

<details>
<summary><b>Частые вопросы (FAQ) — мультиплеер, версии игры, раскладка</b></summary>

<br/>

- **Работает ли русификатор Standard Procedures в мультиплеере?**  
  Да, на 100%. Оригинальный `Standard_Procedures.pck` вообще не изменяется, сетевые RPC не затрагиваются, лобби не помечается как модифицированное — можно свободно играть на любых серверах и с друзьями без мода.
- **Какие версии Standard Procedures поддерживаются?**  
  Проверено и стабильно работает на версиях `v1.0.2`, `v1.0.3` и `v1.0.5` (Godot 4.8).
- **Как скачать и установить русский язык в Standard Procedures?**  
  Нажмите кнопку скачивания ZIP выше и распакуйте `override.cfg` и папку `rus_ciell11` в корневую папку игры рядом с `Standard_Procedures.exe`.
- **Как переключить язык обратно на английский?**  
  Нажмите `F9` в любой момент или выберите *English* в меню **Настройки → РУСИФИКАТОР 1.1.2**.

</details>

<br/>

<div align="center">
  <a href="https://github.com/ciell11">
    <img src="assets/design/footer_banner.png" alt="Standard Procedures — Русификатор v1.1.2 Stable by ciell11" width="100%" />
  </a>
</div>
