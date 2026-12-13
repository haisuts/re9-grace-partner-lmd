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

### Highlights (v4.3.1)
- **8-Order Command Wheel, Heal Me, Reload Me & Grab Rescue (`v4.3.1`):**
  - Expanded the Command Wheel to **8 orders** (`Follow`, `Hold`, `Attack`, `Hold/Free Fire`, **`Heal Me`**, **`Reload Me`**, **`Go There`**, **`Guard Area`**) with **30% slow-motion** while open, floor rings/labels for positional orders, right-stick controller selection, **`Heal Me`** (`F9` / `LB+RB` / auto-heal `<= 35%` HP via `HitPoint.recovery`), **`Reload Me`** (`F10` drops matching ammo), and **Grab Rescue** via `GrappleFsmController`.
- **Clean Footsteps, Fixed Aim/Crouch Detection & Downed Partner Revive (`v4.3.1`):**
  - Fixed the `"tsk"` footstep noise by triggering steps from the partner's root object based on real walked distance (`0.72 m` walk / `1.05 m` run), fixed `player.aiming` & `player.crouched` detection, added **Limited Ammo mode**, **Strong Enemy tactics** (`>= 4000 HP`), **Enemy attention** levels, **Revive downed partner** (`F`/`E`/`A` 1.2s), **Out-of-view teleports**, crash breadcrumbs (`grace_partner_crumbs.txt`), and an **Install Check** companion script (`grace_partner_check.lua`).
### Highlights (v4.3.0)
- **Stairs, Ladders, Inventory Pause & No-Orbit Polish (`v4.3.0`):**
  - Fixed `0.34 m` shin blockers so partners walk/run cleanly up & down staircases (`5150`/`5155`/`2302` stair animations), added automatic **ladder climbing/descending** (`Gimmick` bank `500`), added **Inventory / Pause Menu freeze** (`Motion.set_Speed(0)`), reduced sliding, and kept partners from revolving behind your back when turning to look at them (**`Stay calm nearby`**).
- **Weapon Selector, Requiem Fix, Distinct `ch0250` Outfits & Hair Strands (`v4.3.0`):**
  - Copied prefab `PartsEnable` masks to fix Requiem (`arm0400`) hammer geometry, added **Grace Weapon** & **Leon Weapon** dropdown selectors (Requiem, handguns, shotguns, SMGs), added **`ch0250` (`FBI / Flashback`)** outfits, fixed `GpuCloth` sag clipping through jackets (`45_*`), and added **`Enable Hair Strands across Grace outfits`**.
- **Clean Reload Audio, Softer Muzzle Flash, Order Responses, Contextual Melee & Controller Orders (`v4.3.0`):**
  - Eliminated looping background reload clicks (`SND_RELOAD_CLICK`), added adjustable **Muzzle flash brightness** (default `0.12`), added **order & kill subtitle responses** with facial lip sync, added contextual **Shove / Kick** animations (`Attack` bank `6`) alongside knife melee, and added **RE5/RE6-style Controller Orders** (`LB + D-Pad`, `L3 + D-Pad`, Hold/Tap `D-Pad`).
- **Full Combat Audio & Facial Animations (`v4.2.0`):**
  - Real `soundlib.SoundContainer` + `soundlib.SoundMotionSequence` integration on both partner and weapon prefabs (`arm0400`/`arm0007`/`arm0303`/`arm0300`): positional pistol gunshots, aim/reload clicks, melee slashes, stride-synced footsteps, and facial animations (`Emotion`, mouth tension, periodic blinking).
- **Working Alt Costumes, Solid Body Collision & Platform/Stair Grounding (`v4.2.0`):**
  - Loads genuine outfits directly from RE9's `MontageManager.Catalog` (`Default (000)`, `Outfit #001`–`#100` for Grace & Leon) with true materials and hair strands.
  - Native `via.physics.CharacterController` + doorway-safe actor separation gives solid collision between player, partner, and enemies; fixed raised stage/stair floor snapping (`ref_y` anchor, `0.34 m` shin checks, edge grounding) to stop sinking, floating, sliding, and sudden micro-teleports.
- **3-Layer Additive Shooting (`JointMaskID = 4` + `AddBlend`) & Ultra-Light Performance (~0.15–0.30 ms/frame):**
  - Genuine RE9 two-handed aiming + `1100_Shoot` recoil overlay, pure Layer 1 / non-`cp_` Layer 8 wall LOS, 5-node NavMesh LOS string-pulling, and **80-point player trail breadcrumbs**.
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
| Key / Button / Menu | Action |
|---|---|
| `Insert` → `Script Generated UI` → `AI Partner: Grace & Leon (Campaign + LMD)` | Open full settings, weapon/costume selectors, stats & LMD launcher |
| Hold `G` + `1`–`8`, or hold `LB` + point the right stick and let go (Controller) | 8-order Command Wheel (time slows while it's open): `1` Follow, `2` Hold, `3` Attack, `4` Hold/Free Fire, `5` Heal Me, `6` Reload Me, `7` Go There, `8` Guard Area |
| `F5` / `F6` / `F7` / `F8` or `LB + D-Up/Down/Right/Left` | Instant orders: `Follow` / `Hold Position` / `Attack Target` / `Hold-Free Fire` |
| `F9` or `LB + RB` | Heal Me |
| `F10` | Reload Me (partner drops ammo for the gun in your hands) |
| Hold `F` / `E` / `A` next to a downed partner | Help them up (Invincible off) |

### Requirements & Installation
1. Install **[REFramework](https://github.com/praydog/REFramework/releases)** (`dinput8.dll`) in your RE9 root directory.
2. Download **`Grace_Partner_v4.3.1.zip`** from [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) and extract it into your **Resident Evil Requiem** folder (`<GameFolder>/reframework/autorun/grace_partner_lmd.lua` and `grace_partner_check.lua`).

---

<a id="русский"></a>
## Русский

Автономный Lua-мод на базе **REFramework** для **Resident Evil Requiem (RE9)**, добавляющий умного **ИИ-напарника** сразу для всей **Сюжетной кампании** и режима **Leon Must Die (`OneSideL`)**: **Грейс Эшкрофт (`ch0200`)** сражается рядом с Леоном, а **Леон С. Кеннеди (`ch0100`)** прикрывает Грейс — с нативной навигацией по NavMesh RE9, прицелом по костям врага, ближним боем, уклонением с линии огня, личностями ИИ и колесом приказов.

### Основные возможности (v4.3.1)
- **Колесо на 8 приказов, лечение (Heal Me), выдача патронов (Reload Me) и спасение из захвата (`v4.3.1`):**
  - Колесо расширено до **8 приказов** (`Follow`, `Hold`, `Attack`, `Hold/Free Fire`, **`Heal Me`**, **`Reload Me`**, **`Go There`**, **`Guard Area`**) с **замедлением времени до 30%** при открытии, кольцами на полу, выбором правым стиком на геймпаде, лечением игрока (`F9` / `LB+RB` / авто-хил при `HP <= 35%`), сбросом патронов под текущее оружие (`F10`) и спасением из захвата (`GrappleFsmController`).
- **Чистые шаги, детекция прицеливания/приседа, боезапас и подъём упавшего напарника (`v4.3.1`):**
  - Убран посторонний «tsk» звук (шаги считаются по реальной дистанции и звучат от корня напарника с авто-материалом пола), исправлен баг с `player.aiming`/`crouched`, добавлен режим ограниченных патронов, тактика против боссов (`>= 4000 HP`), уровни внимания врагов, подъём упавшего напарника (`F`/`E`/`A`), телепорт вне кадра, журнал крашей (`grace_partner_crumbs.txt`) и скрипт проверки установки (`grace_partner_check.lua`).
### Основные возможности (v4.3.0)
- **Лестницы, стремянки, пауза в инвентаре и отсутствие кружения за спину (`v4.3.0`):**
  - Исправлена блокировка ступенек и порогов (проходимы до `+0.52 м`) с анимациями подъёма/спуска по ступенькам (`5150`/`5155`/`2302`), добавлен подъём/спуск по стремянкам, заморозка напарника при открытии инвентаря и меню паузы, и защита от «кружения» за спину игрока (`Stay calm nearby`).
- **Выбор оружия, фикс Requiem, костюмы `ch0250` и Hair Strands (`v4.3.0`):**
  - Исправлена геометрия курка Requiem (`arm0400` через маску `PartsEnable`), добавлены выпадающие списки оружия для Грейс и Леона, костюмы `ch0250` (`FBI / Flashback`), исправлен клиппинг спины куртки `45_*` и добавлена опция **`Enable Hair Strands across Grace outfits`**.
- **Чистый звук перезарядки, мягкая вспышка, реакции на приказы, пинки/толчки и геймпад (`v4.3.0`):**
  - Убран зацикленный фон щелчков перезарядки (`click, click, click`), яркость дульной вспышки снижена (слайдер `Muzzle flash brightness`, по умолчанию `0.12`), добавлены реакции на команды с мимикой рта, контекстный ближний бой (`Shove`/`Kick`) и бинды приказов для контроллера в стиле RE5/RE6 (`LB + D-Pad`).
- **Полноценный звук и лицевые анимации (`v4.2.0`):**
  - Нативные `soundlib.SoundContainer` + `soundlib.SoundMotionSequence` на теле и оружии (`arm0400`/`arm0007`/`arm0303`/`arm0300`): позиционные выстрелы, щелчки прицела/перезарядки, удары ножом/топором, шаги в такт движению и 3-слойная мимика лица с естественным морганием.
- **Рабочие альт-костюмы, коллизия тел и фиксация на платформах/лестницах (`v4.2.0`):**
  - Подгрузка настоящих костюмов напрямую из `MontageManager.Catalog` (`Outfit #001`–`#100` для Грейс и Леона) со своими материалами и волосами.
  - Нативный `via.physics.CharacterController` + безопасная раздвижка тел убирают прохождение насквозь, а переработанный `snap_ground` (без падения под приподнятые сцены и лестницы), проверка высоты голени `0.34 м` и контроль опоры убирают зависания в воздухе, скольжение и микротелепорты.
- **Трёхслойная анимация стрельбы (`JointMaskID = 4` + `AddBlend`) и производительность (~0.15–0.30 мс/кадр):**
  - Плавная двуручная стойка с отдачей, честные стены (`Layer 1` / `Layer 8`), сглаживание NavMesh (string-pulling) и маршрут из **80 точек** за игроком.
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
2. Скачайте **`Grace_Partner_v4.3.1.zip`** со страницы [Releases](https://github.com/haisuts/re9-grace-partner-lmd/releases) и распакуйте в папку с `re9.exe` (`<Папка игры>/reframework/autorun/grace_partner_lmd.lua` и `grace_partner_check.lua`).

## Contributors & Credits / Авторы и благодарности
- **Author / Автор:** **[haisuts](https://github.com/haisuts)** — project owner & contributor ([Contributors · haisuts/re9-coop-online](https://github.com/haisuts/re9-coop-online/graphs/contributors))
- **Framework:** [REFramework](https://github.com/praydog/REFramework) by **praydog**
- **AI Inspirations:** Tactical AI concepts adapted natively for RE9 inspired by RE2 Co-op community research; AI tooling assisted by Antigravity / Gemini.
