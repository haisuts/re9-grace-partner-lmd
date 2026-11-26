# Grace AI Partner — Leon Must Die (RE9)

[![Release](https://img.shields.io/github/v/release/haisuts/re9-grace-partner-lmd?style=flat-square&color=crimson)](https://github.com/haisuts/re9-grace-partner-lmd/releases)
[![Game](https://img.shields.io/badge/Game-Resident%20Evil%20Requiem%20(RE9)-8b0000?style=flat-square)](https://github.com/haisuts/re9-grace-partner-lmd)
[![Loader](https://img.shields.io/badge/Loader-REFramework%20Lua-2f6f9f?style=flat-square)](https://github.com/praydog/REFramework)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)

> **[English](#english)** | **[Русский](#русский)**

Standalone **REFramework** Lua mod for **Resident Evil Requiem (RE9)** that spawns **Grace Ashcroft (`ch0200` / `cp_A100`)** as an autonomous AI combat partner alongside Leon (`cp_A000`) in **Leon Must Die** (`OneSideL`) mode.

---

<a id="english"></a>
## English

### Highlights
- **One-Click Leon Must Die (LMD) Launcher:** Pick any LMD stage (`Chap1_10`–`Chap5_03`) in the REFramework menu and press **`Launch Leon Must Die (LMD)`** right from the Title screen or mid-game.
- **Toggleable Invincibility & Real HP System:**
  - Plays **100% Invincible** by default (`Grace [Invincible]`).
  - Press **`Disable Invincibility (Show HP)`** (or uncheck `Invincible Grace (no death)`) to give Grace real HP (`1000` default, configurable `200–3000`), an overhead **3D world tag + colored 2D HP bar**, and an in-menu HP progress bar.
  - While mortal, Grace takes real damage from zombie grabs, heavy attacks, and armed `cp_C600` gunfire, drops into a knockdown state at `0 HP` (`DOWN - 0 HP`), and can be revived via **`Revive / Heal Grace`** or by re-enabling invincibility.
- **Human-NPC Style Tactical AI (`cp_C600` Combat Logic):**
  - Freely scouts ahead and flanks near Leon inside a configurable leash radius (`12.0 m` default) instead of trailing stiffly behind his back.
  - Smoothly turns toward active threats, maintains vigilance (`2.5 s`) around corners, flanks laterally when line-of-sight is blocked, and fires **controlled 2–4 round tactical bursts**.
  - Uses RE9 `Layer = 0` physics raycasts for floor snapping, obstacle whisker steering, and solid wall collision sliding.
- **Native 2-Layer Handgun & Damage Animations (`ch0200.motbank`):**
  - **Layer 0 (`BankType 1`, `Handgun10M`):** caution idle, combat idle, directional walk strafes (`F/B/L/R`), directional runs (`F/L/R/LB/RB`).
  - **Layer 1 (`BankType 1`, `BankID 100`, `JointMaskID 201`, `Handgun10H`):** upper-body draw (`Hold_Start_L0`), aim (`Hold_Loop`), shooting recoil (`Shoot`), tactical reload (`Reload` every 12 shots), and lowering (`Hold_End`).
  - **Zombie Aggro & Grabs (`ch0200_Damage`):** Nearby zombies notice and target Grace; when a zombie grabs her (`< 1.55 m`), Grace plays a grab struggle (`GM_Large_F`) and shoves the zombie off (`Grappring_Cancell_F` + reaction stagger).

### Requirements
- **Resident Evil Requiem (RE9)** (PC / Steam)
- **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll` installed in your RE9 game directory)

### Installation (Ready-to-Play Package)
1. Download **`Grace_Partner_LMD_v2.0.0.zip`** from the [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) page (or copy the `reframework/` folder directly from this repository).
2. Extract the archive into your **Resident Evil Requiem** root folder (where `re9.exe` is located), so the script ends up at:
   ```text
   <GameFolder>/reframework/autorun/grace_partner_lmd.lua
   ```
3. Launch the game and press **`Insert`** → **`Script Generated UI`** → **`Grace AI Partner (Leon Must Die)`**.
4. Enter **Leon Must Die** mode normally or click **`Launch Leon Must Die (LMD)`** right inside the mod menu.

### Mod Menu Options
| Setting / Button | Description |
|---|---|
| `LMD Stage` + `Launch Leon Must Die (LMD)` | Select LMD stage and launch straight into Leon Must Die mode |
| `Disable Invincibility (Show HP)` / `Enable Invincibility` | Switch between immortal partner and mortal partner with overhead HP bar |
| `Revive / Heal Grace` | Revive Grace from `DOWN (0 HP)` or heal her back to `Max HP` |
| `Grace Max HP` | Configure Grace's health pool (`200–3000`, default `1000`) |
| `Enabled` / `Only in Leon Must Die mode` | Master toggle and LMD-only restriction |
| `Combat (aim & shoot)` | Toggle Grace aiming and firing at enemies |
| `Zombies target Grace` / `Zombies can grab Grace` | Allow zombies to chase and grab Grace |
| `Native RE9 2-layer animations` | Enable full 2-layer `Handgun10M`/`Handgun10H` + `Damage` playback |
| `Grace costume` | Choose Grace's variant (`Default (00)`, `Alt (01)`, `Alt (02)`) |
| `Max roam radius` / `Scout distance ahead` | Control how far Grace scouts ahead and stays tethered to Leon |
| `Engage range` / `Fire interval` / `Shot damage` | Tune combat detection range, burst pace, and pistol damage |

### Uninstall & Troubleshooting
- **Uninstall:** Delete `<GameFolder>/reframework/autorun/grace_partner_lmd.lua` and optional saved config `<GameFolder>/reframework/data/grace_partner_lmd.json`.
- **Logs:** Check `<GameFolder>/re2_framework_log.txt` (look for `[GracePartner]`).
- **Save safety:** Grace does not modify save files directly; settings are stored strictly in `reframework/data/grace_partner_lmd.json`.

---

<a id="русский"></a>
## Русский

Автономный Lua-мод на базе **REFramework** для **Resident Evil Requiem (RE9)**, который добавляет **Грейс Эшкрофт (`ch0200` / `cp_A100`)** в качестве умного ИИ-напарника к Леону (`cp_A000`) в режиме **Leon Must Die** (`OneSideL`).

### Основные возможности
- **Запуск режима Leon Must Die в один клик:** Выберите этап (`Chap1_10`–`Chap5_03`) в меню мода и нажмите **`Launch Leon Must Die (LMD)`** — работает как с главного экрана, так и прямо из игры.
- **Отключаемое бессмертие и система HP:**
  - По умолчанию Грейс неуязвима (`Grace [Invincible]`).
  - Нажмите **`Disable Invincibility (Show HP)`** (или снимите галочку `Invincible Grace (no death)`), чтобы включить реальное HP (`1000` по умолчанию, настраивается от `200` до `3000`), цветную полоску и счётчик HP над головой в мире и шкалу здоровья в меню.
  - Без бессмертия Грейс получает урон от захватов зомби, тяжёлых врагов и выстрелов вооружённых `cp_C600`, при `0 HP` падает в нокдаун (`DOWN - 0 HP`) и поднимается кнопкой **`Revive / Heal Grace`** или обратным включением бессмертия.
- **Тактический ИИ уровня врагов-людей (`cp_C600`):**
  - Свободно идёт вперёд и патрулирует рядом с Леоном в пределах настраиваемого радиуса (`leash_radius`, `12.0 м` по умолчанию), а не плетётся жёстко за спиной.
  - Плавно разворачивается к врагам, отслеживает цель за укрытием (`vigilance`), обходит препятствия сбоку для открытия линии огня и ведёт огонь **очередями по 2–4 выстрела**.
  - Физические рейкасты по `Layer = 0` с разделением по нормали поверхности: точная привязка к полу/лестницам и твёрдое скольжение вдоль стен (Грейс не ходит сквозь текстуры).
- **Полноценные 2-слойные анимации пистолета и реакций (`ch0200.motbank`):**
  - **Layer 0 (`BankType 1`, `Handgun10M`):** осторожный/боевой idle, направленные стрейфы шагом (`F/B/L/R`) и бегом (`F/L/R/LB/RB`).
  - **Layer 1 (`BankType 1`, `BankID 100`, `JointMaskID 201`, `Handgun10H`):** вскидывание пистолета (`Hold_Start_L0`), прицеливание (`Hold_Loop`), отдача при выстреле (`Shoot`), перезарядка (`Reload` каждые 12 выстрелов) и опускание оружия (`Hold_End`).
  - **Агр и захват зомби (`ch0200_Damage`):** Ближайшие и атакованные зомби переключаются на Грейс (`TargetBlackboardUnit`), могут наброситься и схватить её (`GM_Large_F`), после чего Грейс отталкивает зомби (`Grappring_Cancell_F` + стаггер врага).

### Требования
- **Resident Evil Requiem (RE9)** (PC / Steam)
- **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll` в корневой папке игры)

### Установка (готовый мод)
1. Скачайте готовый архив **`Grace_Partner_LMD_v2.0.0.zip`** со страницы [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) (или скопируйте папку `reframework/` из исходников репозитория).
2. Распакуйте содержимое в корневую папку **Resident Evil Requiem** (где лежит `re9.exe`), чтобы получился путь:
   ```text
   <Папка игры>/reframework/autorun/grace_partner_lmd.lua
   ```
3. Запустите игру и откройте меню REFramework клавишей **`Insert`** → **`Script Generated UI`** → **`Grace AI Partner (Leon Must Die)`**.
4. Зайдите в режим **Leon Must Die** обычным способом или нажмите **`Launch Leon Must Die (LMD)`** прямо в меню мода.

### Настройки в меню
| Пункт меню | Назначение |
|---|---|
| `LMD Stage` + `Launch Leon Must Die (LMD)` | Выбор главы и быстрый запуск режима Leon Must Die |
| `Disable Invincibility (Show HP)` / `Enable Invincibility` | Переключение между бессмертием и реальным HP с полоской здоровья |
| `Revive / Heal Grace` | Возродить Грейс при `0 HP` или полностью вылечить |
| `Grace Max HP` | Максимальный запас здоровья (`200–3000`, по умолчанию `1000`) |
| `Enabled` / `Only in Leon Must Die mode` | Включение мода и ограничение только режимом LMD |
| `Combat (aim & shoot)` | Разрешить прицеливание и стрельбу по врагам |
| `Zombies target Grace` / `Zombies can grab Grace` | Переключение агра и захватов зомби на Грейс |
| `Native RE9 2-layer animations` | 2-слойные нативные анимации `Handgun10M`/`Handgun10H` + `Damage` |
| `Grace costume` | Смена костюма (`Default (00)`, `Alt (01)`, `Alt (02)`) |
| `Max roam radius` / `Scout distance ahead` | Радиус свободного отхода от Леона и дистанция разведки впереди |
| `Engage range` / `Fire interval` / `Shot damage` | Дальность атаки, темп стрельбы и урон пистолета |

### Удаление и диагностика
- **Удаление:** удалите `<Папка игры>/reframework/autorun/grace_partner_lmd.lua` и при необходимости файл настроек `<Папка игры>/reframework/data/grace_partner_lmd.json`.
- **Лог:** при проблемах проверьте `<Папка игры>/re2_framework_log.txt` (строки `[GracePartner]`).

---

## Repository Structure / Структура репозитория
```text
re9-grace-partner-lmd/
├── reframework/
│   └── autorun/
│       └── grace_partner_lmd.lua   # Full standalone source & ready-to-install script
├── README.md                       # Documentation (English & Русский)
├── CHANGELOG.md                    # Version history / История версий
└── LICENSE                         # MIT License
```

## Contributors & Credits / Авторы и благодарности
- **Author / Автор:** **[haisuts](https://github.com/haisuts)** — project owner & contributor ([Contributors · haisuts/re9-coop-online](https://github.com/haisuts/re9-coop-online/graphs/contributors))
- **Framework / Загрузчик:** [REFramework](https://github.com/praydog/REFramework) by **praydog** and contributors
- **AI Tooling Disclosure:** Reverse engineering, 2-layer motion discovery, and Lua implementation assisted by AI coding agents (Antigravity / Gemini) based on RE9 engine research from [re9-coop-online](https://github.com/haisuts/re9-coop-online).
