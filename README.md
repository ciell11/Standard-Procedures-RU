<div align="center">

<a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
  <img src="assets/banner.png" alt="Русификатор Standard Procedures v1.2.0 Stable by ciell11" width="100%" />
</a>

<br/><br/>

<p>
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
    <img src="https://img.shields.io/badge/РЕЛИЗ-v1.2.0%20STABLE-DC1C22?style=for-the-badge&labelColor=0D0E12" alt="Version 1.2.0 Stable" />
  </a>
  <img src="https://img.shields.io/badge/ИГРА-v1.0.2%20–%20v1.0.6-1A1D26?style=for-the-badge&labelColor=0D0E12" alt="Game v1.0.2 - v1.0.6" />
  <img src="https://img.shields.io/badge/МУЛЬТИПЛЕЕР-100%25%20ЧИСТЫЙ-16A34A?style=for-the-badge&labelColor=0D0E12" alt="Multiplayer Safe" />
  <img src="https://img.shields.io/badge/НАГРУЗКА-0.012%20МС%2FКАДР-0284C7?style=for-the-badge&labelColor=0D0E12" alt="0.012 ms/frame" />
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
  <a href="#эксклюзивы"><b>Эксклюзивы v1.2</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#сравнение"><b>Сравнение</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#скриншоты"><b>Скриншоты</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#возможности"><b>Возможности</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#производительность"><b>FPS-тест</b></a>
  &nbsp;&nbsp;•&nbsp;&nbsp;
  <a href="#исходники"><b>Исходники</b></a>
</p>

<h1>Русификатор Standard Procedures — полный перевод на русский язык</h1>

<p>
  Полная русская локализация для игры <b>Standard Procedures</b> (<code>v1.0.2 – v1.0.6</code>, Godot 4.8) с <b>9 адаптированными кириллическими шрифтами</b>, встроенной <b>Памяткой оперативника (<code>F10</code>)</b>, 100% чистым мультиплеером, нулевой потерей FPS (<code>0.012 мс/кадр</code>), индикатором раскладки <code>КЛАВ: RU/EN</code> и мгновенной сменой языка по <code>F9</code>.
</p>

<br/>

<a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.2.0_Stable_by_ciell11.zip">
  <img src="assets/design/download_cta.png" alt="Скачать русификатор Standard Procedures v1.2.0 Stable by ciell11 (ZIP)" width="100%" />
</a>

<sub>
  <a href="https://ciell11.github.io/Standard-Procedures-RU/">Веб-страница проекта</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">Страница релиза v1.2.0 Stable</a>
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

Если Windows спрашивает о замене `override.cfg`, нажмите **«Пропустить»** (чтобы не стереть уже установленный мод), а затем откройте ваш `override.cfg` в Блокноте и просто допишите `RuMod` в секцию `[autoload]` и секцию `[internationalization]` в конец файла:

```ini
[autoload]
AutoReloadMod="*res://AutoReloadMod/auto_reload.gd"
RuMod="*res://rus_ciell11/ru_mod.gd"

[internationalization]
locale/translations=PackedStringArray("res://rus_ciell11/ru_full.po")
```

Оба мода работают одновременно без конфликтов.

</details>

<details>
<summary><b>Как полностью удалить русификатор</b></summary>

<br/>

Удалите папку `rus_ciell11` и уберите строку `RuMod=...` из `override.cfg` (или удалите `override.cfg`, если других модов нет). Оригинальные файлы игры не изменяются.

</details>

<br/>

<a id="эксклюзивы"></a>
<img src="assets/design/sec_showcase.png" alt="02 — Эксклюзивы v1.2.0 Stable" width="100%" />

<br/>

<img src="assets/design/f10_showcase.png" alt="Эксклюзивные функции v1.2.0: Памятка F10, смена языка F9, индикатор раскладки и Быстрый запуск" width="100%" />

<br/>

<a id="сравнение"></a>
<img src="assets/design/sec_compare.png" alt="03 — Почему именно этот русификатор" width="100%" />

<br/>

<img src="assets/design/comparison_card.png" alt="Сравнение обычных русификаторов и Русификатора v1.2.0 by ciell11" width="100%" />

<br/>

<a id="скриншоты"></a>
<img src="assets/design/sec_gallery.png" alt="04 — Скриншоты из игры v1.0.6" width="100%" />

<br/>

<table>
  <tr>
    <td width="50%" align="center">
      <a href="assets/design/frame_01_main.png">
        <img src="assets/design/frame_01_main.png" alt="Главное меню Standard Procedures v1.0.6 и заставка v1.2.0" width="100%" />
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
        <img src="assets/design/frame_03_pause_ru.png" alt="Настройки и утилиты мода v1.2.0 на русском" width="100%" />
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
      <a href="assets/design/frame_04_pause_en.png">
        <img src="assets/design/frame_04_pause_en.png" alt="Мгновенное переключение на English по F9" width="100%" />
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
<img src="assets/design/sec_features.png" alt="03 — Ключевые возможности v1.2.0" width="100%" />

<br/>

<img src="assets/design/features_grid.png" alt="Сетка возможностей русификатора v1.2.0" width="100%" />

<br/>

| Элемент управления | Действие |
| :--- | :--- |
| <kbd>F9</kbd> | Мгновенное переключение **Русский / English** прямо в матче или меню без перезапуска |
| <kbd>F10</kbd> | Открыть / закрыть встроенную **«Памятку оперативника»** (ручная перезарядка, кошелёк/документы, роли, клавиши) |
| **Настройки → ВИДЕО** | Выбор языка, **Заставка при запуске**, **Водяной знак в игре**, **Счётчик FPS**, **Часы на экране** |
| **Настройки → ГЕЙМПЛЕЙ** | **Индикатор раскладки `КЛАВ: RU/EN`**, **Быстрый запуск (без интро)** и кнопка открытия **Памятки** |
| **Авто-фикс RU-раскладки** | Клавиши <kbd>R</kbd>, <kbd>F</kbd>, <kbd>Z</kbd>, <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd>, <kbd>E</kbd>, <kbd>Q</kbd> срабатывают автоматически даже после русского чата |

<br/>

<a id="производительность"></a>
<img src="assets/design/sec_bench.png" alt="04 — Производительность" width="100%" />

<br/>

<img src="assets/design/benchmark_card.png" alt="Бенчмарк производительности v1.2.0 Stable на Standard Procedures v1.0.6" width="100%" />

<details>
<summary><b>Подробная таблица замеров (живой стенд Standard Procedures v1.0.6, Vulkan Forward+)</b></summary>

<br/>

| Метрика | `v1.1.1` (до оптимизации) | `v1.2.0 Stable` (`v1.0.6`) | Результат |
| :--- | :---: | :---: | :---: |
| Нагрузка `RuMod._process()` | `~0.1–0.3 мс/кадр` | **`0.012 мс/кадр`** | **< 0.07% кадра 60 FPS** |
| 600 вызовов динамического переводчика | `8 954 мкс` (`15.0 мкс/вызов`) | **`242 мкс`** (`0.40 мкс/вызов`) | **×37+ быстрее** |
| Пинг-понг / мерцание HUD | `56×` за 4 секунды | **`0×`** (нативный C++ `TranslationServer`) | **Полностью устранён** |
| FPS в игре | просадки в бою | **1 в 1 с оригиналом (`492 FPS` меню / `226 FPS` матч)** | **0% потери FPS** |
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
│   └── build_dragdrop_v120.py      # Упаковщик релизного ZIP-архива v1.2.0
├── assets/                         # Графика досье и живые скриншоты игры v1.0.6
└── docs/
    ├── index.html                  # Лендинг на GitHub Pages
    ├── CHANGELOG.md                # Полная история версий
    └── OFL_FONTS.md                # Лицензии шрифтов
```

Требуется Python 3.10+:

```bash
python tools/build_dragdrop_v120.py
```

Скрипт соберёт актуальный `Standard_Procedures_RU_v1.2.0_Stable_by_ciell11.zip` из исходников.

</details>

<details>
<summary><b>Частые вопросы (FAQ) — мультиплеер, версии игры, раскладка</b></summary>

<br/>

- **Работает ли русификатор Standard Procedures в мультиплеере?**  
  Да, на 100%. Оригинальный `Standard_Procedures.pck` вообще не изменяется, сетевые RPC не затрагиваются, лобби не помечается как модифицированное — можно свободно играть на любых серверах и с друзьями без мода.
- **Какие версии Standard Procedures поддерживаются?**  
  Полностью проверено и переведено для версий `v1.0.2`, `v1.0.3`, `v1.0.5` и `v1.0.6` (Godot 4.8), включая новые фильтры/теги лобби, кнопку «Профиль» и обновлённые шлемы.
- **Как скачать и установить русский язык в Standard Procedures?**  
  Нажмите кнопку скачивания ZIP выше и распакуйте `override.cfg` и папку `rus_ciell11` в корневую папку игры рядом с `Standard_Procedures.exe`.
- **Как открыть памятку по перезарядке или вернуть английский язык?**  
  Нажмите `F10` для встроенной «Памятки оперативника» и `F9` для мгновенного переключения **Русский / English** в любой момент.

</details>

<br/>

<div align="center">
  <a href="https://github.com/ciell11">
    <img src="assets/design/footer_banner.png" alt="Standard Procedures — Русификатор v1.2.0 Stable by ciell11" width="100%" />
  </a>
</div>
