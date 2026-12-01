# AI Partner: Grace & Leon — Campaign & Leon Must Die (RE9)

[![Release](https://img.shields.io/github/v/release/haisuts/re9-grace-partner-lmd?style=flat-square&color=crimson)](https://github.com/haisuts/re9-grace-partner-lmd/releases)
[![Game](https://img.shields.io/badge/Game-Resident%20Evil%20Requiem%20(RE9)-8b0000?style=flat-square)](https://github.com/haisuts/re9-grace-partner-lmd)
[![Loader](https://img.shields.io/badge/Loader-REFramework%20Lua-2f6f9f?style=flat-square)](https://github.com/praydog/REFramework)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)

> **[English](#english)** | **[Русский](#русский)**

Standalone **REFramework** Lua mod for **Resident Evil Requiem (RE9)** that adds an intelligent **AI Combat Partner** across both the **Main Story Campaign** and **Leon Must Die (`OneSideL`)**: **Grace Ashcroft (`ch0200`)** fights alongside Leon, and **Leon S. Kennedy (`ch0100`)** fights alongside Grace — powered by native RE9 NavMesh pathfinding, bone-targeted shooting, close-range melee & stagger finishers, AI personalities, quick tactical orders, line-of-fire dodging, and toggleable HP.

---

<a id="english"></a>
## English

### Highlights (v4.1.1)
- **3-Layer Additive Shooting & Upper-Body Aim Fix (`v4.1.1`):**
  - Uses RE9's verified `JointMaskID = 4` upper-body aim mask + dedicated **Layer 2 `AddBlend` recoil overlay (`1100_Shoot`)** layered cleanly over `Hold_Loop (160)`, so both Grace and Leon aim two-handed cleanly and recoil naturally without broken arms or frozen wrists.
- **Ultra-Light Performance (~0.15–0.30 ms/frame), Wall-Solid LOS & Stair Floor Snapping:**
  - Throttled enemy/bone/barrier checks (`0.14 s` cache, top-3 threat cap), pure **Layer 1 / non-`cp_` Layer 8** wall & floor raycasting (no shooting through walls, no trigger/hitbox false positives, no falling under `45°` staircases), and zero Leon `[Missing file]` warnings (`_001.pfb`).
  - Dynamic `compute_follow_spot()`, 5-node NavMesh LOS string-pulling, steady calm idling beside the player (zero circling or back-and-forth pacing), and **80-point player trail breadcrumbs** behind walls.
- **RE9 Engine NavMesh Pathfinding (`via.navigation.NavigationSurface`):**
  - Attaches a native `via.navigation.NavigationSurface` (`PathQueryReport` / `PathInfo`) directly to your partner to navigate cleanly around rooms, furniture, doorways, and multi-floor stairs, with enemy-surface & whisker-ray fallback.
  - Records up to **80 player breadcrumb waypoints** so your partner accurately follows your route through tight corridors and doors without getting stuck.
  - Multi-hit `enableAllHits` floor snapping keeps partners locked cleanly onto walkable floors instead of climbing furniture or doorframes.
- **Line-of-Fire Awareness ("Stay Out of My Shot"):**
  - Automatically sidesteps out of your camera aim ray when you raise your weapon, and holds fire / strafes sideways if you step into your partner's firing line.
- **Skeletal Bone Aiming & Barrier Filtering:**
  - Checks actual enemy bones (`Spine_2` → `Head_0` / `Head` → `Hip`) instead of a single fixed offset, prioritizes headshots in Survivor mode, detects downed/crawling enemies, and filters targets behind closed doors, windows, or grates.
- **AI Personalities (`Bodyguard` vs `Survivor`) & Quick Command Wheel:**
  - **Bodyguard:** Aggressive vanguard cover; prioritizes enemies you are aiming at, closes distance, and finishes staggered foes.
  - **Survivor:** Cautious tactical companion; backs away while firing if standing threats approach `< 3.5 m`, conserves ammo against distant downed foes, and saves melee for downed/staggered enemies.
  - **Quick Orders:** Hold **`G`** to open the HUD Command Wheel (press **`1–4`**), or use instant hotkeys **`F5`** (`Follow`), **`F6`** (`Hold Position`), **`F7`** (`Attack Target`), **`F8`** (`Hold / Free Fire`).
- **Full Main Campaign + Leon Must Die (`Auto` Switching) + Cutscene Auto-Hide + Stealth Respect:**
  - Spawns **AI Grace (`ch0200`)** with handgun (`arm0400`) & combat knife (`arm0303`) in Leon chapters & LMD, and **AI Leon (`ch0100`, 12 parts + strand hair)** with handgun (`arm0007`) & tactical hatchet (`arm0300`) in Grace chapters.
  - Holds fire in Campaign stealth until enemies alert (`isFinding()`), hides automatically during cutscenes, and swaps cleanly in `R_Wep` for knife/hatchet slashes, pushes (`Body_Push_L`), and 1.35× stagger finishers.
- **One-Click LMD Launcher & Toggleable Invincibility / Real HP:**
  - Launch LMD stages (`Chap1_10`–`Chap5_03`) from the Title screen or mid-game, and toggle **`Disable Invincibility (Show HP)`** for configurable HP (`200–3000`), overhead 3D tag + 2D HP bar, knockdown at `0 HP`, and **`Revive / Heal Partner`**.

### Quick Controls
| Key / Menu | Action |
|---|---|
| `Insert` → `Script Generated UI` → `AI Partner: Grace & Leon (Campaign + LMD)` | Open full settings, personality, stats & LMD launcher |
| Hold `G` + `1 / 2 / 3 / 4` | Open HUD Command Wheel & pick order |
| `F5` / `F6` / `F7` / `F8` | Instant orders: `Follow` / `Hold Position` / `Attack Target` / `Hold-Free Fire` |

### Requirements & Installation
1. Install **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll`) in your RE9 root directory.
2. Download **`Grace_Partner_v4.1.1.zip`** from [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) and extract it into your **Resident Evil Requiem** folder (`<GameFolder>/reframework/autorun/grace_partner_lmd.lua`).

---

<a id="русский"></a>
## Русский

Автономный Lua-мод на базе **REFramework** для **Resident Evil Requiem (RE9)**, добавляющий умного **ИИ-напарника** сразу для всей **Сюжетной кампании** и режима **Leon Must Die (`OneSideL`)**: **Грейс Эшкрофт (`ch0200`)** сражается рядом с Леоном, а **Леон С. Кеннеди (`ch0100`)** прикрывает Грейс — с нативной навигацией по NavMesh RE9, прицелом по костям врага, ближним боем, уклонением с линии огня, личностями ИИ и колесом приказов.

### Основные возможности (v4.1.1)
- **Трёхслойная анимация стрельбы и исправленная маска рук (`v4.1.1`):**
  - Используется реальная маска верха тела RE9 (`JointMaskID = 4`) и **3-й слой `AddBlend`** для отдачи выстрела (`1100_Shoot`) поверх прицельной стойки `Hold_Loop (160)` — и Грейс, и Леон целится двумя руками и стреляют с плавной отдачей без сломанных рук.
- **Высокая производительность (~0.15–0.30 мс/кадр), честные стены, лестницы и чистое следование:**
  - Кэшированные рейкасты строго по геометрии `Layer 1` / `Layer 8` (без стрельбы сквозь стены и без провалов под лестницы ~45°), пропуск триггеров/хитбоксов `cp_*`, отсутствие `[Missing file]` для Леона (`_001.pfb`).
  - Сглаживание маршрута NavMesh (string-pulling до 5 узлов вперёд), спокойное ожидание рядом с игроком без беготни туда-сюда и кругов, плюс **80 точек пути за игроком**.
- **Навигация по NavMesh движка RE9 + «хлебные крошки» за игроком:**
  - Использует нативный компонент `via.navigation.NavigationSurface` (`PathQueryReport` / `PathInfo`) для прокладки маршрутов в обход мебели, через двери и по лестницам (с фоллбэком на веерные лучи).
  - Запоминает до **80 точек пути игрока**, чтобы напарник точно повторял ваш маршрут в узких коридорах и дверных проёмах.
  - Многослойная привязка к полу (`enableAllHits`) удерживает напарника строго на уровне пола и не даёт взбираться на дверные косяки, рояли и диваны.
- **Умный выход с линии огня («Не мешай стрелять»):**
  - Когда вы целитесь, напарник автоматически отходит шагом в сторону от луча вашего прицела; если вы сами оказались перед ним, напарник придерживает огонь и смещается вбок.
- **Прицел по костям врага (`Spine_2` → `Head_0`/`Head` → `Hip`) и проверка барьеров:**
  - Ищет видимую кость скелета, распознаёт лежачих/ползучих врагов и не стреляет в закрытые двери, окна и решётки.
- **Личности ИИ (`Bodyguard` / `Survivor`) и колесо быстрых приказов:**
  - **Bodyguard (Телохранитель):** плотно прикрывает спереди, фокусирует цель вашего прицела и активно идёт в ближний бой.
  - **Survivor (Выживший):** отступает при сближении стоячих врагов (`< 3.5 м`), целит преимущественно в голову, экономит патроны и добивает лежачих в ближнем бою.
  - **Приказы:** удерживайте **`G`** для открытия колеса приказов (**`1–4`**) или нажимайте **`F5`** (`Следовать`), **`F6`** (`Держать позицию`), **`F7`** (`Атаковать цель`), **`F8`** (`Придержать / Свободный огонь`).
- **Сюжетная кампания + LMD (`Auto`), стелс, катсцены и ближний бой:**
  - **Грейс** (пистолет `arm0400` + боевой нож `arm0303`) в главах Леона и LMD; **Леон** (12 частей + симуляция волос, пистолет `arm0007` + топор `arm0300`) в главах Грейс. Авто-скрытие в катсценах, уважение стелса и добивания по стаггеру (урон 1.35×).
- **Быстрый запуск LMD и реальное HP напарника:** запуск любого этапа LMD кнопкой в меню и отключение бессмертия с полоской HP (`200–3000`).

### Установка
1. Установите **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll`) в корневую папку игры.
2. Скачайте **`Grace_Partner_v4.1.1.zip`** со страницы [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) и распакуйте в папку с `re9.exe` (`<Папка игры>/reframework/autorun/grace_partner_lmd.lua`).

## Contributors & Credits / Авторы и благодарности
- **Author / Автор:** **[haisuts](https://github.com/haisuts)** — project owner & contributor ([Contributors · haisuts/re9-coop-online](https://github.com/haisuts/re9-coop-online/graphs/contributors))
- **Framework:** [REFramework](https://github.com/praydog/REFramework) by **praydog**
- **AI Inspirations:** Tactical AI concepts adapted natively for RE9 inspired by RE2 Co-op community research; AI tooling assisted by Antigravity / Gemini.
