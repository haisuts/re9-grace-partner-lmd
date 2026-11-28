# Changelog / История изменений

## [4.0.0] - 2026-11-28
### English
- **RE9 Native NavMesh Pathfinding (`via.navigation.NavigationSurface` + `PathQueryReport`):** Added native NavMesh path routing around rooms, furniture, doorways, and stairs, with fallback to enemy nav surfaces and obstacle whisker steering.
- **Player Footstep Trail Breadcrumbs (`update_trail`):** Records up to 80 recent player path waypoints so the AI partner follows cleanly through tight doorways and corridors.
- **Line-of-Fire Dodging:** Steps out of the player's camera aim corridor when aiming (`get_IsHolding()` + primary camera `WorldMatrix`), and pauses fire / strafes aside when the player crosses the partner's line of fire.
- **Bone-Targeted Aiming & Barrier Filtering:** Sequentially checks `Spine_2` → `Head_0`/`Head` → `Hip` joints, detects downed enemies (`chest.y - root.y < 0.72`), and filters blocked shots behind closed doors, windows, grates, or bars via `enableAllHits` raycasts.
- **AI Personalities (`Bodyguard` vs `Survivor`) & Quick Command Wheel:** Added `Bodyguard` (aggressive cover, tracks player's aim target) and `Survivor` (kites close threats `< 3.5 m`, conserves ammo on distant downed enemies, prioritizes headshots & melee finishes), plus Command Wheel (**Hold `G` + `1–4`**) and instant hotkeys **`F5`** (`Follow`), **`F6`** (`Hold Position`), **`F7`** (`Attack Target`), **`F8`** (`Hold / Free Fire`).
- **Multi-Hit Floor Snap Fix:** Upgraded `snap_ground` to `enableAllHits` filtering surface normals `>= 0.72` closest to player floor height, fixing partners accidentally snapping onto doorframes or tall furniture.
- Uses native `via.hid.Keyboard` (`get_MergedDevice:isDown`) for reliable input polling.

### Русский
- **Нативная навигация по NavMesh (`via.navigation.NavigationSurface` + `PathQueryReport`):** Прокладка пути по мешу карты в обход препятствий, дверных проёмов и лестниц с запасным переходом на лучи.
- **«Хлебные крошки» по следам игрока:** Запись до 80 точек маршрута игрока для точного следования сквозь узкие двери и коридоры.
- **Уклонение с линии огня игрока:** Напарник отходит в сторону от луча прицела игрока и не стреляет через спину игрока (смещается вбок).
- **Прицел по костям и проверка барьеров:** Проверка видимости костей груди, головы (`Head_0`/`Head`) и таза, распознавание лежачих врагов и отсеивание целей за закрытыми дверями, окнами и решётками.
- **Личности ИИ (`Bodyguard` / `Survivor`) и колесо приказов:** Добавлены режимы поведения (Телохранитель и Выживший с отступлением `< 3.5 м` и экономией патронов), колесо приказов (**зажать `G` + `1–4`**) и быстрые клавиши **`F5`–`F8`** (`Follow`, `Hold Position`, `Attack Target`, `Hold/Free Fire`).
- **Фикс привязки к полу (`enableAllHits`):** Исправлено редкое зависание напарника на верхнем косяке дверных проёмов и высокой мебели.

## [3.0.0] - 2026-11-27
### English / Русский
- Full Main Story Campaign + Leon Must Die support (`Auto` AI Grace w/ Leon, AI Leon `ch0100` w/ Grace), close-range knife/hatchet melee & stagger finishers (`arm0303`/`arm0300`), Campaign stealth respect, and cutscene auto-hide.

## [2.0.0] - 2026-11-26
### English / Русский
- One-click LMD launcher, toggleable invincibility + real HP system with world/UI bars, 2-layer `Handgun10M`/`Handgun10H` + `Damage` animations, tactical `cp_C600` AI, and `Layer 0` wall sliding.

## [1.0.0] - 2026-11-26
### English / Русский
- Initial standalone REFramework prototype.
