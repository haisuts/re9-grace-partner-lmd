# AI Partner: Grace & Leon — Campaign & Leon Must Die (RE9)

[![Release](https://img.shields.io/github/v/release/haisuts/re9-grace-partner-lmd?style=flat-square&color=crimson)](https://github.com/haisuts/re9-grace-partner-lmd/releases)
[![Game](https://img.shields.io/badge/Game-Resident%20Evil%20Requiem%20(RE9)-8b0000?style=flat-square)](https://github.com/haisuts/re9-grace-partner-lmd)
[![Loader](https://img.shields.io/badge/Loader-REFramework%20Lua-2f6f9f?style=flat-square)](https://github.com/praydog/REFramework)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)

> **[English](#english)** | **[Русский](#русский)**

Standalone **REFramework** Lua mod for **Resident Evil Requiem (RE9)** that adds an autonomous **AI Combat Partner** across both the **Main Story Campaign** and **Leon Must Die (`OneSideL`)**: **Grace Ashcroft (`ch0200`)** fights alongside Leon, and **Leon S. Kennedy (`ch0100`)** fights alongside Grace — complete with ranged handgun bursts, **close-range knife/hatchet melee & stagger finishers**, toggleable HP, stealth awareness, and cutscene auto-hide.

---

<a id="english"></a>
## English

### Highlights (v3.0.0)
- **Full Main Campaign + Leon Must Die Support (`Auto` Partner Switching):**
  - **Leon Chapters & LMD:** Spawns **AI Grace Ashcroft (`ch0200`)** with handgun (`arm0400`), combat knife (`arm0303`), and native 2-layer `ch0200.motbank` animations.
  - **Grace Campaign Chapters:** Spawns **AI Leon S. Kennedy (`ch0100`)** (12 modular body/hair parts with `GpuStrandsDynamics` hair simulation) wielding his handgun (`arm0007`), tactical hatchet (`arm0300`), and native `ch0100.motbank` animations.
  - Switch `Active Modes` (`Campaign + Leon Must Die`, `Only Leon Must Die`, `Only Main Campaign`) or force `Always Grace` / `Always Leon` anytime in the menu.
  - Automatically hides the AI partner during cutscenes (`TimelineEventMediator:get_IsPlayingCutScene()`) and cleanly restores them when gameplay resumes.
- **Close-Range Melee Attacks & Stagger Finishers:**
  - When enemies close in (`< 1.85 m`) or get **staggered** (`ReactionHPRatio <= 0.15` within `4.5 m`), your partner rushes in, swaps to their **combat knife** (`ch0200_Knife00H`: slash `1000` / pierce finisher `1103`) or **tactical hatchet** (`ch0100_Axe00H`: slash `1010` / finish `1040` / spin attack `1400`), or shoves them back (`Body_Push_L` `170`).
  - Stagger finishers deal **1.35× melee damage** (`340` base default, tunable `50–1500`) and automatically re-equip the handgun afterward.
- **Campaign Stealth Awareness (`Stealth respect`):**
  - In Main Campaign stealth sections, your partner holds fire and shadows you until enemies become alerted (`isFinding()`), take aggro, or get too close.
- **One-Click Leon Must Die (LMD) Launcher:**
  - Pick any LMD stage (`Chap1_10`–`Chap5_03`) in the REFramework menu and press **`Launch Leon Must Die (LMD)`** from the Title screen or mid-game.
- **Toggleable Invincibility & Real HP System:**
  - Plays **Invincible** by default, or click **`Disable Invincibility (Show HP)`** for a real HP pool (`200–3000`, default `1000`), an overhead **3D tag + colored 2D HP bar**, knockdown at `0 HP`, and **`Revive / Heal Partner`**.
- **Human-NPC Style Tactical AI (`cp_C600`) & Solid Collision:**
  - Scouts ahead inside a configurable leash radius (`12.0 m` default), flanks when LOS is blocked, fires 2–4 round bursts, draws zombie aggro (`TargetBlackboardUnit`), breaks free from zombie grabs (`Grappring_Cancell_F`), and snaps safely to floors/stairs without clipping through walls or locking onto overhangs.

### Requirements
- **Resident Evil Requiem (RE9)** (PC / Steam)
- **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll` installed in your RE9 game directory)

### Installation (Ready-to-Play Package)
1. Download **`Grace_Partner_v3.0.0.zip`** from the [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) page (or copy the `reframework/` folder directly from this repository).
2. Extract the archive into your **Resident Evil Requiem** root folder (where `re9.exe` is located), so the script ends up at:
   ```text
   <GameFolder>/reframework/autorun/grace_partner_lmd.lua
   ```
3. Launch the game and press **`Insert`** → **`Script Generated UI`** → **`AI Partner: Grace & Leon (Campaign + LMD)`**.
4. Play any **Main Story Campaign** chapter as Leon or Grace, enter **Leon Must Die**, or click **`Launch Leon Must Die (LMD)`** right inside the mod menu.

### Mod Menu Options
| Setting / Button | Description |
|---|---|
| `LMD Stage` + `Launch Leon Must Die (LMD)` | Select LMD stage and launch straight into Leon Must Die mode |
| `Disable Invincibility (Show HP)` / `Enable Invincibility` | Switch between immortal partner and mortal partner with overhead HP bar |
| `Revive / Heal Partner` | Revive partner from `DOWN - 0 HP` or heal back to `Max HP` |
| `Active Modes` / `Partner Character` | Restrict to LMD/Campaign or force Auto / Always Grace / Always Leon |
| `Combat (aim, shoot & melee)` | Master combat toggle for gunfire and melee |
| `Close-range melee & stagger finishers` | Enable knife/hatchet slashes, push/spin attacks & 1.35× stagger finishers |
| `Stealth respect in Campaign` | Partner holds fire in Campaign stealth until enemies alert |
| `Zombies target Partner` / `Zombies can grab Partner` | Allow zombies to chase and grab your partner |
| `Native RE9 2-layer animations` | Enable full 2-layer Handgun, Knife/Hatchet & Damage animations |
| `Partner costume` | Choose partner variant (`Default (00)`, `Alt (01)`, `Alt (02)`) |
| `Melee / finisher damage` / `Shot damage` | Tune melee/finisher damage (`50–1500`) and pistol damage (`25–1000`) |

### Uninstall & Troubleshooting
- **Uninstall:** Delete `<GameFolder>/reframework/autorun/grace_partner_lmd.lua` and optional saved config `<GameFolder>/reframework/data/grace_partner_lmd.json`.
- **Logs:** Check `<GameFolder>/re2_framework_log.txt` (look for `[GracePartner]`).
- **Save safety:** Does not modify save files; mod config is stored strictly in `reframework/data/grace_partner_lmd.json`.

---

<a id="русский"></a>
## Русский

Автономный Lua-мод на базе **REFramework** для **Resident Evil Requiem (RE9)**, добавляющий умного **ИИ-напарника** сразу для всей **Сюжетной кампании** и режима **Leon Must Die (`OneSideL`)**: **Грейс Эшкрофт (`ch0200`)** сражается рядом с Леоном, а **Леон С. Кеннеди (`ch0100`)** прикрывает Грейс в её сюжетных главах — с очередями из пистолета, **атаками ближнего боя (нож / топор) и добиваниями оглушённых врагов**, системой HP, стелсом и авто-скрытием в катсценах.

### Основные возможности (v3.0.0)
- **Поддержка всей Сюжетной кампании и Leon Must Die (`Auto`):**
  - **Главы Леона и режим LMD:** Появляется **ИИ Грейс (`ch0200`)** с пистолетом (`arm0400`), боевым ножом (`arm0303`) и нативными 2-слойными анимациями `ch0200.motbank`.
  - **Сюжетные главы Грейс:** Появляется **ИИ Леон (`ch0100`)** (полная 12-частная модель с симуляцией волос `GpuStrandsDynamics`), вооружённый пистолетом (`arm0007`), тактическим топориком (`arm0300`) и 2-слойными анимациями `ch0100.motbank`.
  - Можно ограничить режим через `Active Modes` или принудительно выбрать `Always Grace` / `Always Leon`.
  - Во время сюжетных катсцен напарник автоматически скрывается (`TimelineEventMediator:get_IsPlayingCutScene()`) и плавно возвращается после ролика.
- **Ближний бой и добивания оглушённых врагов:**
  - Если враг подходит вплотную (`< 1.85 м`) или получает **оглушение / стаггер** (`ReactionHPRatio <= 0.15` в радиусе `4.5 м`), напарник устремляется вперёд, переключает оружие в `R_Wep` на **боевой нож** (`ch0200_Knife00H`: удар `1000` / пробитие `1103`) или **тактический топор** (`ch0100_Axe00H`: удар `1010` / добивание `1040` / круговой удар `1400`), либо отталкивает врага (`Body_Push_L` `170`).
  - Добивания по стаггеру наносят повышенный урон (**1.35×**, базово `340`, настраивается `50–1500`), после чего в руки автоматически возвращается пистолет.
- **Уважение стелса в Кампании (`Stealth respect`):**
  - В сюжетных главах напарник не открывает огонь первым, пока враги не обнаружат игрока (`isFinding()`), не атакуют или не подойдут слишком близко.
- **Запуск Leon Must Die в один клик:**
  - Выберите этап (`Chap1_10`–`Chap5_03`) и нажмите **`Launch Leon Must Die (LMD)`** прямо с главного экрана или из игры.
- **Отключаемое бессмертие и система HP:**
  - Кнопка **`Disable Invincibility (Show HP)`** включает реальное здоровье (`200–3000`, по умолчанию `1000`), полоску HP и текст над головой, нокдаун при `0 HP` и кнопку **`Revive / Heal Partner`**.
- **Тактический ИИ уровня `cp_C600` и надёжная физика:**
  - Выходит вперёд в пределах радиуса от игрока (`12.0 м`), обходит укрытия с фланга, стреляет очередями по 2–4 патрона, отвлекает зомби на себя, отбивается от захватов и корректно держится уровня пола без прилипания к потолкам/навесам и прохода сквозь стены.

### Требования
- **Resident Evil Requiem (RE9)** (PC / Steam)
- **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll` в корневой папке игры)

### Установка (готовый мод)
1. Скачайте готовый архив **`Grace_Partner_v3.0.0.zip`** со страницы [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) (или скопируйте папку `reframework/` из исходников репозитория).
2. Распакуйте содержимое в корневую папку **Resident Evil Requiem** (где лежит `re9.exe`), чтобы получился путь:
   ```text
   <Папка игры>/reframework/autorun/grace_partner_lmd.lua
   ```
3. Запустите игру и откройте меню REFramework клавишей **`Insert`** → **`Script Generated UI`** → **`AI Partner: Grace & Leon (Campaign + LMD)`**.
4. Загрузите любую главу **Сюжетной кампании** (за Леона или Грейс), зайдите в **Leon Must Die** или нажмите **`Launch Leon Must Die (LMD)`** прямо в меню.

### Настройки в меню
| Пункт меню | Назначение |
|---|---|
| `LMD Stage` + `Launch Leon Must Die (LMD)` | Выбор главы и быстрый запуск режима Leon Must Die |
| `Disable Invincibility (Show HP)` / `Enable Invincibility` | Переключение между бессмертием и реальным HP с полоской здоровья |
| `Revive / Heal Partner` | Возродить напарника при `0 HP` или полностью вылечить |
| `Active Modes` / `Partner Character` | Выбор режимов (Кампания / LMD) и напарника (Авто / Грейс / Леон) |
| `Combat (aim, shoot & melee)` | Общее переключение стрельбы и ближнего боя |
| `Close-range melee & stagger finishers` | Удары ножом/топором, отталкивание и добивания по стаггеру |
| `Stealth respect in Campaign` | Удержание огня в стелсе Кампании до тревоги врагов |
| `Zombies target Partner` / `Zombies can grab Partner` | Разрешить зомби атаковать и хватать напарника |
| `Native RE9 2-layer animations` | Нативные 2-слойные анимации пистолета, ближнего боя и урона |
| `Partner costume` | Смена костюма (`Default (00)`, `Alt (01)`, `Alt (02)`) |
| `Melee / finisher damage` / `Shot damage` | Настройка урона в ближнем бою (`50–1500`) и от выстрелов (`25–1000`) |

### Удаление и диагностика
- **Удаление:** удалите `<Папка игры>/reframework/autorun/grace_partner_lmd.lua` и при необходимости `<Папка игры>/reframework/data/grace_partner_lmd.json`.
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
- **AI Tooling Disclosure:** Reverse engineering, motion bank research, and Lua implementation assisted by AI coding agents (Antigravity / Gemini) based on RE9 engine research from [re9-coop-online](https://github.com/haisuts/re9-coop-online).
