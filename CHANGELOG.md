# Changelog / История изменений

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
