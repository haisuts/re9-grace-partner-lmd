# Changelog / История изменений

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
