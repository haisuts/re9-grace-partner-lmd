# Changelog / История изменений

## [3.0.0] - 2026-11-27
### English
- **Full Main Campaign + Leon Must Die Support:** Added dual character profiles (`grace` `ch0200` and `leon` `ch0100`), `Active Modes` selector (`Campaign + LMD`, `Only LMD`, `Only Campaign`), and `Partner Character` selector (`Auto`, `Always Grace`, `Always Leon`). AI **Leon** automatically spawns in Grace's story chapters (`cp_A100`) with 12 modular body parts, `GpuStrandsDynamics` hair binding, handgun (`arm0007`), tactical hatchet (`arm0300`), and native `ch0100.motbank` playback.
- **Close-Range Melee Attacks & Stagger Finishers:** Partners rush staggered enemies (`ReactionHPRatio <= 0.15` within `4.5 m`) or fight at close quarters (`< 1.85 m`), swapping `R_Wep` visuals between handgun and **Grace's combat knife** (`arm0303`, `ch0200_Knife00H` `1000` / `1103`) or **Leon's tactical hatchet** (`arm0300`, `ch0100_Axe00H` `1010` / `1040` / spin attack `1400`), plus `Body_Push_L` (`170`) shoves.
- **Campaign Stealth Respect & Cutscene Auto-Hide:** Partners hold fire in Campaign stealth until enemies alert (`isFinding()`), and automatically hide when `TimelineEventMediator:get_IsPlayingCutScene()` is active.
- **Ground-Snap Ceiling Fix:** Added `snap_ground_near_player` so partners never stay locked onto overhead roofs or awnings above the player's floor level.

### Русский
- **Поддержка всей Сюжетной кампании и Leon Must Die:** Добавлены профили **Грейс (`ch0200`)** и **Леона (`ch0100`)**, переключатель режимов `Active Modes` и выбор напарника (`Auto` / `Always Grace` / `Always Leon`). В сюжетных главах за Грейс (`cp_A100`) автоматически появляется ИИ **Леон** с 12 частями модели, физикой волос `GpuStrandsDynamics`, пистолетом (`arm0007`), топориком (`arm0300`) и анимациями `ch0100.motbank`.
- **Ближний бой и добивания оглушённых врагов:** При сближении (`< 1.85 м`) и оглушении врагов (`ReactionHPRatio <= 0.15` в пределах `4.5 м`) напарник переключается на **боевой нож Грейс** (`arm0303`, `ch0200_Knife00H` `1000` / `1103`) или **тактический топор Леона** (`arm0300`, `ch0100_Axe00H` `1010` / `1040` / круговой удар `1400`), либо отталкивает врага (`Body_Push_L` `170`), нанося 1.35× урон при добивании.
- **Стелс в Кампании и авто-скрытие в катсценах:** Напарник не нарушает стелс, пока враги не поднимут тревогу (`isFinding()`), и автоматически скрывается на время сюжетных роликов (`TimelineEventMediator:get_IsPlayingCutScene()`).
- **Исправление привязки к полу:** Добавлен `snap_ground_near_player`, исключающий прилипание напарника к навесам и потолкам выше этажа игрока.

## [2.0.0] - 2026-11-26
### English
- Added one-click **Leon Must Die (LMD)** launcher (`LMD Stage` selector + `Launch Leon Must Die (LMD)` button).
- Added **toggleable invincibility** (`Disable Invincibility (Show HP)` / `Enable Invincibility`), configurable `Max HP`, overhead 2D world HP bar + numeric label, ImGui progress bar, knockdown/death state at `0 HP`, and `Revive / Heal Grace` button.
- Upgraded to native **2-layer `Handgun10M` + `Handgun10H`** animations (directional walk/run strafes, `Hold_Start_L0`, `Hold_Loop`, `Shoot`, `1200_Reload`, `Hold_End`) and `ch0200_Damage` grab/break-free/knockdown clips.
- Upgraded AI to `cp_C600` human-NPC style tactical behavior: autonomous vanguard patrol within Leon's leash radius, smooth threat tracking, corner vigilance, lateral LOS flanking, and 2–4 round controlled bursts.
- Fixed REFramework Sol2 `Quaternion.new(w, x, y, z)` ordering and switched physics collision/floor raycasts to `Layer = 0` with surface-normal filtering and wall sliding.
- Added zombie aggro redirection (`TargetBlackboardUnit`) and invincible grab struggle / shove break-free.

### Русский
- Добавлен выбор главы и кнопка быстрого запуска режима **Leon Must Die (LMD)** с главного экрана и из игры.
- Добавлена кнопка/чекбокс отключения бессмертия, система реального HP (`Max HP`), полоска здоровья в мире над Грейс и в меню, получение урона, нокдаун при `0 HP` и кнопка возрождения.
- Внедрена полноценная **2-слойная анимация пистолета** (`Handgun10M` + `Handgun10H`, перезарядка `1200_Reload`) и анимации борьбы/освобождения/нокдауна из `ch0200_Damage`.
- Переработан ИИ под поведение врагов-людей `cp_C600`: свободный выход вперёд в радиусе от Леона, плавный разворот на цель, бдительность у углов, фланговый обход и стрельба очередями.
- Исправлен порядок аргументов `Quaternion.new(w, x, y, z)` и коллизия со стенами по `Layer = 0` со скольжением вдоль стен.

## [1.0.0] - 2026-11-26
### English / Русский
- Initial standalone REFramework prototype spawning invincible Grace (`ch0200`) with `arm0400` handgun and basic follow/shoot logic in Leon Must Die mode.
