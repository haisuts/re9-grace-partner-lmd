# Changelog / История изменений

## [4.3.0] - 2026-12-06
### English
- **Staircase & Ladder Traversal + Stair Animations:**
  - Fixed `is_step_blocked` (`0.34 m` shin ray) so walkable stairs and raised platforms up to `+0.52 m` step height are no longer treated as solid walls, allowing partners to walk and run smoothly up/down staircases with native `ch0200` stair climb/descend/walk locomotion (`5150` / `5155` / `2302`).
  - Added automatic **Ladder Climb / Descend** traversal (`Gimmick` bank `500` climb `30` / descend `130` animations + smooth vertical traversal) when the player climbs or descends ladders nearby (toggleable in menu).
- **Non-Orbiting Idle Behavior & Sliding Reduction:**
  - Added **`Stay calm nearby (don't revolve behind player)`** (enabled by default): when you turn toward or walk close to inspect your partner (`<= 3.3–4.4 m`), she stays put and faces toward you instead of revolving behind your back or rotating away with your camera.
  - Tightened velocity/motion stop cutoff (`0.32 m/s`) and synced playback speed during stair/walk/run switches to eliminate remaining sliding.
- **Pause & Inventory Freeze:**
  - Partners now freeze completely in place (`via.motion.Motion.set_Speed(0.0)`, AI timers and muzzle flash paused) whenever the Inventory, Item Box, Pause Menu, Map, or `app.PauseManager` pause state is active.
- **Requiem Hammer Model Fix (`arm0400`) & Full Weapon Selector:**
  - `extract_weapon_resources` / `create_weapon_go` now reads and applies each weapon prefab's native `PartsEnable` mask (disabling Requiem `arm0400` parts `1` and `5` at the hammer/cylinder area).
  - Added **Grace Weapon** and **Leon Weapon** dropdown selectors featuring `arm0400`, `arm0000`–`arm0008`, `arm0100`/`arm0103`, and `arm0200`–`arm0204` with live hot-swap support.
- **Costumes (`ch0200` + `ch0250`), Jacket Clipping Fix & Hair Strands Toggle:**
  - Added **`ch0250` (`FBI / Flashback #000–#001`)** presets from `MontageManager.Catalog` with descriptive outfit labels.
  - Added **`Enable Hair Strands across Grace outfits`** (substitutes `ch0200_21_000.pfb` Hair Strands across all outfits, including T-shirt outfits and `ch0250`).
  - Disabled unguided `GpuCloth` sag (`ActorGpuCloth = false`, `BlendWeight = 0.0`) on spawned outer jackets (`45_*`) and applied subtle inner-top scale tucking (`40_*` `(0.965, 1.0, 0.955)`) when a jacket is worn so jackets never clip through the torso.
- **Audio Fixes (No Reload Loop, Footstep Material Trigger, Reduced Muzzle Flash) & Order Responses:**
  - Eliminated the continuous background `"click, click, click"` noise by replacing the looping `SND_RELOAD_CLICK` (`1829826749`) call with a single one-shot handling cue, pausing `SoundMotionSequence` during reload, and calling `stopTriggered` + `stopAll` when reload completes.
  - Updated footstep cues to call `SoundContainer.triggerMaterial` before fallback triggers, and added a **Muzzle flash brightness** slider (`0.00–1.00`, default **`0.12`** — `~264` intensity instead of `2200` glare).
  - Added **Partner Command Responses** (`"Sure, on my way!"`, `"Got it, holding here!"`, `"Leaving none standing!"`, `"Got one!"`) with mouth animation, cue SFX, and world subtitle text when issuing orders or defeating threats (notes: full `ch0200` voice lines remain silent in Leon's `cp_A000` chapters where RE9 does not mount Grace's `.sbnk` dialogue banks).
- **Contextual Melee (`Shove` & `Kick`), Fixed Random Stumbling/Invisible Hits & RE5/RE6 Controller Commands:**
  - Grace now cycles contextual **`MELEE SHOVE` (`61`)**, **`MELEE KICK` (`62`)**, and **`LOW KICK` (`50`)** (`Attack` bank `6`) alongside her combat knife slashes.
  - Fixed a bug in `update_grab_and_melee` where `Layer 0` melee animations were overwritten by `MOT_DMG_PUSH_L` (which made Grace appear to stumble randomly and hid her kicks/shoves), and restricted zombie grab/flinch reactions to standing, non-staggered enemies actually facing Grace (`dot > 0.45`) so enemies no longer trigger invisible hits.
  - Added **Controller Orders** via `via.hid.GamePad` (`LB + D-Pad`, `L3 + D-Pad`, `Hold D-Pad 0.35s`, or `D-Pad Instant Tap`) with an updated HUD Command Wheel.

### Русский
- **Подъём по ступенькам/лестницам и анимации лестниц:**
  - Исправлена проверка `is_step_blocked` (луч `0.34 м`): проходимые ступеньки и пороги до `+0.52 м` больше не считаются стеной, а при движении вверх/вниз включаются нативные анимации лестниц (`5150` / `5155` / `2302`).
  - Добавлен подъём и спуск по вертикальным стремянкам (банк `500` `Gimmick`: `30` / `130` + плавный вертикальный переход к игроку).
- **Прекращение кружения вокруг игрока и уменьшение скольжения:**
  - Новая опция **`Stay calm nearby`** (вкл. по умолчанию): когда вы подходите или поворачиваетесь к Грейс, чтобы рассмотреть её спереди, она больше не обегает вас за спину и не вертится синхронно с вашей камерой.
  - Ужесточён порог остановки (`0.32 м/с`) и синхронизирована скорость анимации шага/бега/лестницы против скольжения.
- **Пауза напарника при открытии инвентаря и меню:**
  - При открытом инвентаре, ящике, карте или меню паузы напарник замирает на месте (`Motion.set_Speed(0)`, ИИ и таймеры на паузе).
- **Исправление модели молота Requiem (`arm0400`) и выбор оружия:**
  - При спавне оружия теперь переносится маска `PartsEnable` (отключает лишние части `1` и `5` на `arm0400`).
  - Добавлен выбор оружия в меню (**Grace Weapon** / **Leon Weapon**): `Requiem`, пистолеты `arm0000–0008`, дробовики `arm0100/0103`, ПП/винтовки `arm0200–0204` с горячей заменой без респавна.
- **Костюмы (`ch0200` + `ch0250`), фикс просвечивания куртки и Hair Strands:**
  - Добавлены костюмы **`ch0250` (`FBI / Flashback #000–#001`)** и понятные названия пресетов.
  - Добавлена опция **`Enable Hair Strands across Grace outfits`** — физические пряди волос (`ch0200_21_000`) теперь доступны на любом костюме, включая футболки и `ch0250`.
  - Отключено провисание `GpuCloth` (`BlendWeight = 0`) на куртках `45_*`, чтобы верхняя куртка держала чёткий силуэт и не проваливалась внутрь толстовки/торса.
- **Исправление звука перезарядки, шаги, приглушение вспышки и реакции на приказы:**
  - Убран бесконечный фоновый шум `click, click, click` (убран зацикленный вызов `1829826749`, `SoundMotionSequence` ставится на паузу во время перезарядки с `stopTriggered`/`stopAll` по окончании).
  - Шаги переведены на `SoundContainer.triggerMaterial` с фоллбэком; добавлен слайдер яркости дульной вспышки (**Muzzle flash brightness**, по умолчанию **`0.12`** — на ~88% мягче прежнего).
  - Добавлены текстовые ответы на приказы и фраги (`"Sure, on my way!"`, `"Got it!"`, `"Leaving none standing!"`, `"Got one!"`) с мимикой рта и звуковой отбивкой (примечание: озвученные банки диалогов Грейс `ch0200` физически не загружены игрой в главах Леона `cp_A000`).
- **Контекстный ближний бой (Толчок / Пинок) и управление с геймпада (RE5/RE6):**
  - В ближнем бою Грейс теперь чередует контекстные толчки (`61`), высокие и низкие пинки (`62` / `50`) из банка `Attack (6)` с ударами ножом.
  - Добавлены приказы с контроллера (`LB + D-Pad`, `L3 + D-Pad`, удержание `D-Pad 0.35 с` или нажатие `D-Pad`).

## [4.2.0] - 2026-12-02
### English
- **Audio Engine Overhaul (Gunfire, Weapon Foley, Reloads, Melee, Footsteps & Voice):**
  - Attached real `soundlib.SoundContainer` + `soundlib.SoundMotionSequence` components to both weapon instances (`arm0400`/`arm0007`/`arm0303`/`arm0300`) and the partner root, cloning loaded `SoundContainableUserData` cleanly without missing-file warnings.
  - Gunshots now play positional Wwise pistol audio (`502346124` / `2306885167`) directly through the weapon's own `SoundContainer`, plus aim raise/lower clicks, tactical reload clicks, knife/hatchet swing SFX, stride-synced footsteps (`walk_phase`), and character-matched pain/effort vocal cues.
- **Full Facial Animations (`ch0200_10` & `ch0100_10`):**
  - Bound the live face sub-mesh `via.motion.Motion` (`Layer 0` emotion, `Layer 1` mouth tension/lipsync, `Layer 2` eyes, using `BlendMode = 1` / `AddBlend` so additive facial delta clips never collapse rest-pose face skin bones on default or alternate outfits) with calm idle, alert combat focus, fatigue/low-HP breathing, melee attack grit, grapple struggle, damage grimaces, and natural periodic eye blinking.
- **Engine Lifecycle Stability:**
  - Scheduled partner prefab/component spawning, teardown (`SoundMotionSequence` / `CharacterController` / `NavigationSurface`), and combat `HitPoint` damage flushes inside RE9's safe `app.GuiAutoSaveFlowController.update` phase, preventing worker-thread `LockOnTargetDriver` / `MeshController` crashes or freezes during character/costume switches and armed enemy kills.
- **Real Alt Costumes via RE9 `MontageManager.Catalog`:**
  - Replaced legacy `.mesh`/`_00.mdf2` overrides with native `MontageManager.Catalog` preset instantiation (`Outfit #001`, `#004`, `#006`, `#007`, `#012`, `#013`, `#100` for Grace; distinct Leon presets too), loading each outfit's genuine prefabs, materials, coats, and hair strands natively.
- **Solid Character Collision (`CharacterController` + Actor Separation):**
  - Attached `via.physics.CharacterController` (`Radius = 0.36`, `Height = 1.75`, player `FilterInfo`/`FilterResource`) plus wall-safe capsule separation (`0.74 m` from player, `0.62 m` from enemies) so partners and players feel solid body collision without trapping in doorways.
- **Raised Platform, Staircase & Air-Floating Fix:**
  - Fixed `snap_ground` anchoring to partner `ref_y` (never pulling partners down toward `player.pos.y` underneath raised stages or stairs!), capped vertical step-up at `+0.52 m`, added `0.34 m` shin + lateral `+/- 0.22 m` feelers to `is_step_blocked`, grounded edge checks to block stepping into empty voids, synced `Layer 0` walk/run transitions immediately, and relaxed stuck recovery so partners navigate cleanly instead of micro-teleporting.

### Русский
- **Переработка звука (выстрелы, перезарядка, ближний бой, шаги, голос):**
  - Оружие (`arm0400`/`arm0007`/`arm0303`/`arm0300`) и тело напарника теперь используют нативные `soundlib.SoundContainer` + `soundlib.SoundMotionSequence` с клонированием `SoundContainableUserData` без `[Missing file]`.
  - Работают выстрелы из пистолета, щелчки прицела/перезарядки, взмахи ножа/топора, шаги в такт циклу ходьбы (`walk_phase`) и реплики боли/усилия при совпадении голосовой базы персонажа.
- **Живая лицевая анимация (`ch0200_10` и `ch0100_10`):**
  - Подключён 3-слойный лицевой контроллер (`Layer 0` эмоции, `Layer 1` мимика рта, `Layer 2` моргание раз в ~3–4.6 с) в режиме **`BlendMode = 1 (AddBlend)`** (сохраняет базовую геометрию костей кожи лица на всех костюмах, включая `Outfit #001`) с реакциями на бой, прицеливание, низкое HP, удары, захваты и урон.
- **Стабильность жизненного цикла и боя:**
  - Создание/удаление префабов и компонентов напарника (`SoundMotionSequence`, `CharacterController`, `NavigationSurface`) и применение урона (`HitPoint`) перенесены в безопасную фазу `app.GuiAutoSaveFlowController.update`, исключая конфликты с `LockOnTargetDriver` и зависания/вылеты при смене персонажей, костюмов и убийстве вооружённых врагов.
- **Рабочие альтернативные костюмы из `MontageManager.Catalog`:**
  - Вместо сломанной подмены `.mesh` / `_00.mdf2` напарник теперь спавнит оригинальные пресеты костюмов движка RE9 (`Outfit #001`, `#004`, `#006`, `#007`, `#012`, `#013`, `#100` для Грейс и костюмы Леона) со своими материалами, одеждой и волосами.
- **Коллизия тел (`CharacterController` + раздвижка капсул):**
  - Добавлен `via.physics.CharacterController` (слой игрока, `Radius = 0.36`, `Height = 1.75`) и мягкое выталкивание тел напарника, игрока и зомби друг из друга со скольжением в узких проходах.
- **Исправление провалов на платформах/лестницах, скольжения и телепортов:**
  - `snap_ground` теперь держится за высоту самого напарника (`ref_y`), а не падает вниз к `player.pos.y` под деревянные сцены и лестницы; добавлен луч на уровне голени (`0.34 м`) и боковые усы, проверка опоры под ногами (чтобы не зависать в воздухе), мгновенные переходы `Idle ↔ Walk ↔ Run` и мягкий обход препятствий вместо частых телепортов.

## [4.1.1] - 2026-12-01
### English
- **Fixed Broken Aiming & Shooting Animations (Grace & Leon):**
  - Replaced `MASK_UPPER_BODY = 201` (right fingers/wrist only) with RE9's real upper-body/arm aim mask `4` (`JointMaskID = 4`).
  - Upgraded partner motion controller from 2 layers to **3 layers**: `Layer 1` holds `Hold_Loop (160)` (`Overwrite`, `JointMaskID = 4`), while `Layer 2` plays `1100_Shoot` with `BlendMode = 1 (AddBlend)` recoil overlay instead of overwriting `Layer 1` (eliminates arms folding overhead/down to knees when firing).
  - Fixed head pitch additive joint lookup (`Head_0` fallback alongside `Head`).
- **Fixed Wall/Floor Line-of-Sight & Stair Ground Snapping:**
  - Switched `cast_ray` and `snap_ground` to single-arg `via.physics.System.castRay(CastRayQuery)` with `enableAllHits` + `disableInsideHits` filtering strictly **Layer 1** (`st*_COL` static architecture) and **Layer 8** (`e*_col` non-`cp_` props/doors), ignoring Layer 4/17/8 character hitboxes (`cp_*`) and Layer 6 trigger/decal zones (`DecalZone`, `Chap3_Probe`, `AnimatorFadeCollider`). Fixes both shooting through solid walls and self-blocking line-of-sight on open-room zombies.
  - Lowered `snap_ground` walkable surface normal threshold from `0.72` to `0.45` with closest-to-player multi-hit floor selection and faster vertical climb tracking (`dt * 32`), preventing partners from falling beneath 45° staircases or floors.
- **Eliminated Circling, Back-and-Forth Pacing & Missing Prefab Warnings:**
  - Updated `nav_query_next` with NavMesh LOS string-pulling (looking up to 5 waypoints ahead) and hysteresis (`2.0 m` goal shift / `2.2 s` refresh instead of `0.60 s` resets back to micro-links).
  - Removed the `compute_follow_spot()` (`-1.5 m`) vs idle `roam_pos` (`+2.4 m`) ping-pong, combat `math.sin` sideways orbiting, and `1.85 m / 2.2 m` melee tug-of-war; partners now calmly hold steady position once settled beside the player and only trigger melee in direct LOS (`closest.has_los`).
  - Added `pfb_suffix = { ["41"] = "001", ["44"] = "001" }` for Leon (`ch0100`) slots `41`/`44`, eliminating `[Missing file]` REFramework warnings.

### Русский
- **Исправлены сломанные анимации прицеливания и стрельбы (Грейс и Леон):**
  - Заменена ошибочная маска `MASK_UPPER_BODY = 201` (только пальцы/кисть правой руки) на реальную маску верха тела RE9 `JointMaskID = 4`.
  - Контроллер анимаций расширен до **3 слоёв**: `Layer 1` удерживает прицельную стойку `Hold_Loop (160)` (`Overwrite`), а `Layer 2` накладывает `1100_Shoot` в режиме **`BlendMode = 1 (AddBlend)`** как аддитивную отдачу вместо перезаписи стойки (руки больше не задираются над головой и не складываются к коленям при выстреле).
  - Исправлен поиск кости головы (`Head_0` с фоллбэком на `Head`).
- **Исправлена стрельба сквозь стены, проверка целей и упор под лестницами:**
  - Перевели рейкасты на 1-аргументный `castRay` с `enableAllHits` + `disableInsideHits` и строгой фильтрацией **только геометрии `Layer 1` и не-`cp_` `Layer 8`**: игнорируются коллайдеры игрока/зомби (`cp_*`) и невидимые триггеры (`Layer 6` `DecalZone`/`Probe`). Исправлена как стрельба сквозь стены, так и ложная блокировка огня об хитбокс самого зомби в чистом коридоре.
  - Порог нормали пола в `snap_ground` снижен с `0.72` до `0.45` (поддерживает лестницы `~45°`) с выбором ближайшего к высоте игрока этажа и ускоренным подъёмом (`dt * 32`) — напарник больше не проваливается под лестницы и полы.
- **Убраны беготня кругами/«туда-сюда» и `[Missing file]` при спавне Леона:**
  - Добавлено сглаживание пути NavMesh (string-pulling по видимым узлам до 5 шагов вперёд) без сброса к началу каждые `0.60 с`.
  - Убраны маятник между бегом вперёд на `+2.4 м` при остановке и отбегом за спину `-1.5 м`, боевое кружение `math.sin` и конфликт дистанций `1.85 / 2.2 м`; добавлена проверка `closest.has_los` перед ближним боем (без ударов ножом в воздух перед стеной).
  - Добавлен `pfb_suffix = { ["41"] = "001", ["44"] = "001" }` для Леона (`ch0100`), убравший сообщения `[Missing file] ch0100_41_000.pfb` / `ch0100_44_000.pfb`.

## [4.1.0] - 2026-12-01
### English
- **Major Performance Optimization (~0.15–0.30 ms/frame):**
  - Throttled enemy/joint scanning (`0.14 s`) and capped bone/barrier raycasts strictly to the top 3 closest threats, using a fast single-ray screen before `enableAllHits`.
  - Optimized `snap_ground` with a fast single-ray floor check first (escalating to `enableAllHits` only when hitting props/headers above player height, and skipping floor checks while standing still).
  - Cached `steer_around_obstacles` (`0.09 s`), throttled `nav_query_next` (`0.60 s`, max 1 enemy fallback surface), and throttled `refresh_enemy_aggro` (`0.25 s`, removed duplicate `LateUpdateBehavior` call).
  - Added live `tick_ms` profiler telemetry in the REFramework menu.
- **Responsive Following & Doorway Navigation Fix:**
  - Replaced stale ahead-of-player `roam_pos` lock during movement with dynamic `compute_follow_spot()`, matching player speed (`move_speed = 5.4`, sprint threshold `2.4 m`) and engaging `trail` breadcrumbs through blocked doorways at any distance `> 1.6 m`.
  - Tightened obstacle lookahead (`0.85–1.05 m`) so partners fit cleanly through standard doorways and unstuck reliably.
- **Smooth Animations Overhaul:**
  - Fixed `apply_grace_pose()` overwriting animated `Spine_1` / `Head` rotations with static spawn `rest_rot` (now applies aim pitch additively on top of live `Motion` bones).
  - Stopped backward/sideways "moonwalking" while following: outside combat aiming, partners cleanly walk/run forward (`Walk_F` / `Run_F`) with smooth body yaw turning; 8-way strafing now activates exclusively while aiming at threats.
  - Added locomotion animation speed scaling (`set_Speed` synced to movement velocity), start/stop hysteresis, `0.18 s` clip-switch cooldown, and forward step-in lunge during melee attacks (`melee_upper`).

### Русский
- **Большая оптимизация FPS (~0.15–0.30 мс на кадр):**
  - Кэшировано сканирование врагов (`0.14 с`) и проверка костей/барьеров ограничена только топ-3 ближайшими угрозами; добавлен быстрый одиночный луч до тяжёлого `enableAllHits`.
  - Оптимизирован `snap_ground` (быстрый одиночный луч + ноль проверок пола при стоянии на месте), кэшированы `steer_around_obstacles` (`0.09 с`), `nav_query_next` (`0.60 с`) и `refresh_enemy_aggro` (`0.25 с`, убран дубль в `LateUpdateBehavior`).
- **Исправление следования и прохода в двери:**
  - В движении напарник теперь сразу следует по `compute_follow_spot()` с быстрым спринтом (`> 2.4 м`, `5.4 м/с`) и активирует «хлебные крошки» на любой дистанции `> 1.6 м`, если дверь/стена перекрывает путь. Уменьшен радиус проверки препятствий для свободного прохода в дверные проёмы.
- **Доработка плавности анимаций:**
  - Убран баг перезаписи анимированных костей `Spine_1` / `Head` статичной позой спавна (теперь наклон добавляется поверх живой анимации `Motion`).
  - Убран «лунный бег» спиной при следовании: вне прицеливания напарник всегда бежит/идёт лицом вперёд (`Walk_F` / `Run_F`) с плавным поворотом, а стрейфы включаются только при прицеливании.
  - Скорость анимации `Layer 0` (`set_Speed`) теперь синхронизирована со скоростью движения, добавлены гистерезис старта/стопа и шаг вперёд во время удара в ближнем бою.

## [4.0.0] - 2026-11-28
### English / Русский
- Added RE9 NavMesh pathfinding (`via.navigation.NavigationSurface` + `PathQueryReport`), 80-pt player trail, line-of-fire dodging, skeletal bone aiming & barrier checks, `Bodyguard`/`Survivor` personalities, Command Wheel (`G` + `1–4` / `F5–F8`), and multi-hit doorframe floor-snap fix.

## [3.0.0] - 2026-11-27
### English / Русский
- Full Main Story Campaign + Leon Must Die support (`Auto` AI Grace w/ Leon, AI Leon `ch0100` w/ Grace), close-range knife/hatchet melee & stagger finishers (`arm0303`/`arm0300`), Campaign stealth respect, and cutscene auto-hide.

## [2.0.0] - 2026-11-26
### English / Русский
- One-click LMD launcher, toggleable invincibility + real HP system, 2-layer `Handgun10M`/`Handgun10H` + `Damage` animations, tactical `cp_C600` AI, and `Layer 0` wall sliding.

## [1.0.0] - 2026-11-26
### English / Русский
- Initial standalone REFramework prototype.
