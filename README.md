<p align="center">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">
    <img src="assets/ui/hero.png" width="100%" alt="Standard Procedures — Полный русификатор v1.3.0 Stable by ciell11" />
  </a>
</p>

<p align="center"><a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest"><img src="https://img.shields.io/badge/РЕЛИЗ-v1.3.0-b91c1c?style=for-the-badge&labelColor=181c24" alt="Релиз v1.3.0" /></a>&nbsp;&nbsp;<img src="https://img.shields.io/badge/ИГРА-1.0.2–1.1.0-374151?style=for-the-badge&labelColor=181c24" alt="Игра 1.0.2–1.1.0" />&nbsp;&nbsp;<a href="https://github.com/ciell11/Standard-Procedures-RU/releases"><img src="https://img.shields.io/github/downloads/ciell11/Standard-Procedures-RU/total.svg?style=for-the-badge&label=%D0%A1%D0%9A%D0%90%D0%A7%D0%98%D0%92%D0%90%D0%9D%D0%98%D0%AF&color=9a3412&labelColor=181c24&v=130p" alt="Скачивания" /></a>&nbsp;&nbsp;<img src="https://img.shields.io/badge/МУЛЬТИПЛЕЕР-БЕЗ%20МЕТКИ-15803d?style=for-the-badge&labelColor=181c24" alt="Мультиплеер без метки модов" /></p>

<p align="center">
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.3.0_Stable_by_ciell11.zip">
    <img src="assets/ui/cta_download.svg" width="440" alt="Скачать русификатор v1.3.0 · ZIP, 1,21 МБ" />
  </a>
</p>

<p align="center">
  <a href="#install">Установка</a> ·
  <a href="#screens">Перевод в игре</a> ·
  <a href="#guide">Памятка F10</a> ·
  <a href="#lobby">Значки в лобби</a> ·
  <a href="#faq">Вопросы и FPS</a> ·
  <a href="docs/CHANGELOG.md">Что нового</a> ·
  <a href="https://ciell11.github.io/Standard-Procedures-RU/">Сайт проекта</a>
</p>

**Полностью живой ручной перевод** (не машинный) всех меню, оружия, снаряжения, вкладок, подсказок и сетевых сообщений **Standard Procedures** (`v1.0.2 – v1.0.8+`, совместимо до `v1.1.0`). Оригинальный `Standard_Procedures.pck` вообще не трогается — можно свободно играть на любых серверах и с друзьями без мода. Переключайте язык по <kbd>F9</kbd> и открывайте памятку со сценариями по <kbd>F10</kbd> прямо в матче.

<a id="install"></a>
<p><img src="assets/ui/sec_01.svg" width="100%" alt="01 — Установка" /></p>

1. Закройте игру и [скачайте архив v1.3.0 Stable (ZIP, 1,21 МБ)](https://github.com/ciell11/Standard-Procedures-RU/releases/latest/download/Standard_Procedures_RU_v1.3.0_Stable_by_ciell11.zip).
2. Откройте корневую папку игры (в Steam: **Standard Procedures → Управление → Просмотреть локальные файлы**, рядом с `Standard_Procedures.exe`).
3. Перекиньте `override.cfg` и папку `rus_ciell11` из архива в папку с игрой. Если `override.cfg` уже есть — **пропустите замену** и откройте инструкцию ниже.
4. Запускайте игру — русский включится автоматически, а справа внизу появится компактная плашка `[ РУСИФИКАТОР 1.3.0 ]`.

<a id="совместимость"></a>
<details>
<summary><strong>У меня уже есть <code>override.cfg</code> (стоят другие моды — <code>AutoReloadMod</code> и др.)</strong></summary>

<br/>

Не заменяйте существующий `override.cfg`. Скопируйте из архива только папку `rus_ciell11`, затем откройте свой `override.cfg` в Блокноте и допишите строку `RuMod` в секцию `[autoload]` и секцию `[internationalization]` в конец файла:

```ini
[autoload]
AutoReloadMod="*res://auto_reload_mod/auto_reload_mod.gd"
RuMod="*res://rus_ciell11/ru_mod.gd"

[internationalization]
locale/translations=PackedStringArray("res://rus_ciell11/ru_full.po")
```

Если секция `[internationalization]` уже есть — просто добавьте путь `"res://rus_ciell11/ru_full.po"` в существующий список. Все моды работают одновременно без конфликтов.

</details>

<details>
<summary><strong>Как полностью удалить русификатор</strong></summary>

<br/>

Закройте игру и удалите папку `rus_ciell11`. Если до установки у вас были другие моды — уберите из `override.cfg` только строку `RuMod` и путь к `ru_full.po`; если других модов нет — просто удалите `override.cfg`. Оригинальный `Standard_Procedures.pck` остаётся нетронутым.

</details>

<a id="screens"></a>
<p><img src="assets/ui/sec_02.svg" width="100%" alt="02 — Перевод в игре" /></p>

<table>
  <tr>
    <th width="50%">English (оригинал)</th>
    <th width="50%">Русский (v1.3.0 by ciell11)</th>
  </tr>
  <tr>
    <td><a href="assets/screenshots/03_pause_settings_en.png"><img src="assets/screenshots/03_pause_settings_en.png" width="100%" alt="Меню настроек на английском" /></a></td>
    <td><a href="assets/screenshots/02_pause_settings_ru.png"><img src="assets/screenshots/02_pause_settings_ru.png" width="100%" alt="Меню настроек на русском v1.3.0" /></a></td>
  </tr>
</table>

<p><img src="assets/ui/stats_strip.svg" width="100%" alt="2 571 строка, 9 шрифтов SIL OFL, 14 сценариев в F10, 0.012 мс на кадр" /></p>

<details>
<summary><strong>Ещё скриншоты: матч, серверы и теги, галерея, главное меню</strong></summary>

<br/>

<table>
  <tr>
    <th width="50%">Матч и HUD</th>
    <th width="50%">Список серверов и теги</th>
  </tr>
  <tr>
    <td><a href="assets/screenshots/05_ingame_hud.png"><img src="assets/screenshots/05_ingame_hud.png" width="100%" alt="Интерфейс и подсказки в матче" /></a></td>
    <td><a href="assets/screenshots/05_server_browser.png"><img src="assets/screenshots/05_server_browser.png" width="100%" alt="Фильтры и теги серверов" /></a></td>
  </tr>
  <tr>
    <th width="50%">Галерея (Камера · Газета · Портреты)</th>
    <th width="50%">Главное меню и стартовая плашка</th>
  </tr>
  <tr>
    <td><a href="assets/screenshots/12_gallery_v130.png"><img src="assets/screenshots/12_gallery_v130.png" width="100%" alt="Вкладки Галереи на русском" /></a></td>
    <td><a href="assets/screenshots/01_main_menu_splash.png"><img src="assets/screenshots/01_main_menu_splash.png" width="100%" alt="Главное меню Standard Procedures" /></a></td>
  </tr>
</table>

</details>

| Встроенные функции | Как работает |
| :--- | :--- |
| <kbd>F9</kbd> **Смена языка на лету** | Мгновенно переключает **Русский ↔ English** прямо в матче или меню без перезапуска |
| **Авто-фикс RU-раскладки** | Клавиши <kbd>R</kbd>, <kbd>F</kbd>, <kbd>Z</kbd>, <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd>, <kbd>E</kbd>, <kbd>Q</kbd> работают даже после русского чата (`physical_keycode`) |
| **Настройки → ВИДЕО** | Выбор языка, **Плашка при запуске**, **Водяной знак в игре**, **Счётчик FPS**, **Часы на экране** |
| **Настройки → ГЕЙМПЛЕЙ** | **Значок мода в лобби**, **Индикатор `КЛАВ: RU/EN`**, **Быстрый запуск (без интро)**, **Памятка** и **перебинд клавиши** |

<a id="guide"></a>
<p><img src="assets/ui/sec_03.svg" width="100%" alt="03 — Памятка оперативника F10" /></p>

Встроенная **4-вкладочная «Памятка оперативника»** открывается прямо во время матча по <kbd>F10</kbd> — курсор мыши разблокируется автоматически, а при закрытии возвращается обратно.

- **1. Задания и сценарии** — подсказки по всем **14 реальным сценариям** игры с точными множителями наград (**ЗЕЛЕНОМАШ:** *Тугой карман ×2, Чистая сделка ×2, Переговоры, Давление ×1.75, Отчаяние ×1.5, Оборона*; **СМОГ:** *Сохранить мир ×2, Зачистка улиц ×2, Без компромиссов ×1.75, Переговоры, Штурм*; **Под прикрытием:** *Под прикрытием, Миротворец, Очевидец*).
- **2. Бой и перезарядка** — пошаговая ручная перезарядка, смена руки, слепая стрельба, удар ногой, медицина и противогаз.
- **3. Кошелёк и роли** — обыск заложника, осмотр документов, репутация и все режимы игры.
- **4. Мод и клавиши** — актуальные хоткеи и статус системы.

> **Переназначение клавиши:** откройте **Настройки → Геймплей → `Кл.: F10`** и нажмите любую удобную клавишу (<kbd>Backspace</kbd> сбрасывает обратно на <kbd>F10</kbd>, <kbd>Esc</kbd> отменяет выбор).

<p>
  <a href="assets/screenshots/06_field_guide_f10.png">
    <img src="assets/screenshots/06_field_guide_f10.png" width="100%" alt="Памятка оперативника F10 — вкладка 1. Задания и сценарии" />
  </a>
</p>

<a id="lobby"></a>
<p><img src="assets/ui/sec_04.svg" width="100%" alt="04 — Значки в лобби и матче" /></p>

Чтобы в онлайне сразу видеть **«своих»** — игроков, у которых тоже стоит этот русификатор (`v1.2.1` и выше), — рядом с их ником автоматически появляется небольшой значок **`РУ`** (а у автора мода `ciell11` — именной **`11`**).

- **Видно только между игроками с модом** — у остальных ничего не меняется, лобби не помечается как модифицированное.
- **Форма значка меняется под вашу команду** (в лобби — квадрат, за ЗЕЛЕНОМАШ — круг, за СМОГ — щит) и остаётся видна даже если переключиться на английский по <kbd>F9</kbd>.
- **Не мешает игре:** значки появляются только в лобби, при выборе команды, в меню паузы и в итогах матча (в чате, HUD и над головой их нет). Отключаются в один клик в **Настройки → Геймплей → Значок мода в лобби**.

| Где вы находитесь | Обычный игрок с модом | Автор мода (`ciell11`) | Где отображается |
| :--- | :---: | :---: | :--- |
| **Лобби / наблюдатели** | <img src="mod/rus_ciell11/emblems/neutral_player.png" width="24" alt="РУ" /> &nbsp;Квадрат `РУ` | <img src="mod/rus_ciell11/emblems/neutral_author.png" width="24" alt="11" /> &nbsp;Квадрат `11` | Список игроков в лобби и наблюдателях |
| **Команда ЗЕЛЕНОМАШ** | <img src="mod/rus_ciell11/emblems/zm_player.png" width="24" alt="РУ" /> &nbsp;Круг `РУ` | <img src="mod/rus_ciell11/emblems/zm_author.png" width="24" alt="11" /> &nbsp;Круг `11` | Выбор команды, карточка в паузе, итоги |
| **Команда СМОГ (МВД)** | <img src="mod/rus_ciell11/emblems/smog_player.png" width="24" alt="РУ" /> &nbsp;Щит `РУ` | <img src="mod/rus_ciell11/emblems/smog_author.png" width="24" alt="11" /> &nbsp;Щит `11` | Выбор команды, карточка в паузе, итоги |

<table>
  <tr>
    <th width="50%">ЗЕЛЕНОМАШ (круг)</th>
    <th width="50%">СМОГ (щит + раскрытая карточка)</th>
  </tr>
  <tr>
    <td><a href="assets/screenshots/09_emblem_zm.png"><img src="assets/screenshots/09_emblem_zm.png" width="100%" alt="Значок ЗЕЛЕНОМАШ в игре" /></a></td>
    <td><a href="assets/screenshots/10_emblem_smog.png"><img src="assets/screenshots/10_emblem_smog.png" width="100%" alt="Значок СМОГ в игре" /></a></td>
  </tr>
</table>

<details>
<summary><strong>Итоги матча и как работает синхронизация</strong></summary>

<br/>

<p>
  <a href="assets/screenshots/11_emblem_accolades.png">
    <img src="assets/screenshots/11_emblem_accolades.png" width="100%" alt="Значки 20x20 в итогах матча" />
  </a>
</p>

- Синхронизация работает через `Steam.setLobbyMemberData` — **0 сетевых RPC**, без метки «Лобби с модами», игроки без мода ничего не видят и не получают ошибок.
- Версии `v1.2.1` и `v1.3.0` полностью видят значки друг друга (формат данных одинаковый, а в `v1.3.0` значки отрисовываются в чётком масштабе `1:1`).
- Выключается в любой момент: **Настройки → Геймплей → Значок мода в лобби**.

</details>

<a id="faq"></a>
<p><img src="assets/ui/sec_05.svg" width="100%" alt="05 — Вопросы, FPS и исходники" /></p>

<details>
<summary><strong>Какие версии игры поддерживаются и безопасен ли мультиплеер?</strong></summary>

<br/>

Проверено вживую на **`v1.0.2`, `v1.0.3`, `v1.0.5`, `v1.0.6`, `v1.0.7` и `v1.0.8`** (совместимо вплоть до **`v1.1.0`**, Godot 4.8). Оригинальный `Standard_Procedures.pck` вообще не изменяется, сетевые RPC не затрагиваются, метка модифицированного лобби не выставляется.

</details>

<details>
<summary><strong>Влияет ли русификатор на FPS? (Замеры на v1.0.8)</strong></summary>

<br/>

Нет. Динамический перевод регистрируется в нативном C++ `TranslationServer` без перезаписи текста каждый кадр и без мерцания HUD.

| Метрика | До оптимизации (`v1.1.1`) | Сейчас (`v1.3.0 Stable`) |
| :--- | :---: | :---: |
| Нагрузка `RuMod._process()` | `~0.1–0.3 мс/кадр` | **`0.012 мс/кадр`** (< 0.07% кадра) |
| 600 вызовов динамического перевода | `8 954 мкс` | **`242 мкс`** (×37+ быстрее) |
| Мерцание / пинг-понг HUD | `56×` за 4 сек | **`0×`** |
| Ошибки движка (`stderr` / RPC) | `0` | **`0`** |

</details>

<details>
<summary><strong>Чем отличается от обычных русификаторов?</strong></summary>

<br/>

| Параметр | Обычные русификаторы | Русификатор by ciell11 |
| :--- | :--- | :--- |
| Качество перевода | Машинный / дословный перевод | **Полностью живой ручной перевод** |
| Кириллические шрифты | Кривой системный фолбэк | **9 шрифтов SIL OFL** с точной подгонкой |
| Производительность | Скриптовый перебор и просадки | **0.012 мс/кадр** (C++ `TranslationServer`) |
| Смена языка RU / EN | Нужно удалять файлы | Мгновенно по <kbd>F9</kbd> или в Настройках |
| Русская раскладка (`R/F/Z`) | Клавиши не жмутся после чата | **Авто-фикс** + индикатор `КЛАВ: RU/EN` |
| Памятка по сценариям | Нет | **4 вкладки, 14 сценариев** + перебинд клавиши |
| Значки игроков с модом | Нет | **Пиксель-перфект 1:1** (Лобби / ЗМ / СМОГ) |
| Исходный код | Закрытый архив | **100% Open Source** на GitHub |

</details>

<details>
<summary><strong>Структура проекта и сборка ZIP из исходников</strong></summary>

<br/>

Требуется Python 3.10+. В корне репозитория выполните:

```bash
python tools/build_dragdrop_v130.py
```

Скрипт соберёт `Standard_Procedures_RU_v1.3.0_Stable_by_ciell11.zip` из исходников: [mod/](mod/) · [translations/](translations/) · [tools/](tools/) · [docs/](docs/).

</details>

---

<p align="center">
  <a href="https://github.com/ciell11"><strong>ciell11</strong></a> ·
  <a href="https://github.com/ciell11/Standard-Procedures-RU/releases/latest">Последний релиз</a> ·
  <a href="https://ciell11.github.io/Standard-Procedures-RU/">Сайт проекта</a> ·
  <a href="docs/CHANGELOG.md">История версий</a> ·
  <a href="docs/OFL_FONTS.md">Шрифты (SIL OFL)</a> ·
  <a href="LICENSE">MIT License</a>
</p>

<p align="center">
  <sub>Не пугайтесь — мы просто обновили оформление страницы. Сам русификатор, все релизы и история скачиваний на месте.</sub>
</p>
