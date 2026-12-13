-- Standalone REFramework mod: AI Partner (Grace & Leon) for Resident Evil Requiem (Campaign & Leon Must Die)
-- Independent of re9coop_main.lua; safe to drop into reframework/autorun/.

local TAG = "[GracePartner] "
local CFG_PATH = "grace_partner_lmd.json"
local MOD_VERSION = "4.3.1"
local CONFIG_VERSION = 2   -- bump when a default changes or a setting is replaced (see migrate_cfg)

-- Two copies of the mod in autorun (e.g. an old file under another name) would spawn two partners fighting over
-- the same state. REFramework runs every autorun script in one Lua state: the second copy steps aside.
if _G.__grace_partner_lmd_loaded then
    _G.__grace_partner_lmd_duplicates = (_G.__grace_partner_lmd_duplicates or 0) + 1
    log.info(TAG .. "another copy of the mod is already running: this copy does nothing (remove the extra file)")
    return
end
_G.__grace_partner_lmd_loaded = true
local A = {} -- newer helpers & constants live here (the main chunk is near Lua's 200-locals limit)

local cfg = {
    enabled = true,
    mode_scope = 1,            -- 1 = Campaign + Leon Must Die, 2 = Only Leon Must Die, 3 = Only Campaign
    partner_mode = 1,          -- 1 = Auto (Grace with Leon / Leon with Grace), 2 = Always Grace, 3 = Always Leon
    stealth_assist = true,     -- In Campaign stealth, hold fire until enemy is alerted or very close
    invincible = true,         -- toggle off to give partner real HP and allow knockdown/death
    max_hp = 1000,             -- Partner max HP when invincibility is disabled
    lmd_stage = 1,             -- default LMD chapter for Launch LMD button
    show_tag = true,           -- draw partner name & HP world tag
    use_motion = true,         -- play 2-layer native RE9 Handgun, Melee & Damage animations
    sound_fx = true,           -- play gunshot/combat audio at partner's position
    los_check = true,          -- require line-of-sight raycast before shooting
    melee_enabled = true,      -- close-range knife/hatchet/shove & stagger finishers
    zombie_aggro = true,       -- allow nearby zombies to target and chase partner
    zombies_can_grab = true,   -- zombies can lunge/grab partner
    costume = 1,               -- 1 = Default (00), plus installed presets
    hair_strands = true,       -- force RE9 Hair Strands on Grace across outfits
    grace_weapon = 1,          -- 1 = Requiem (arm0400), plus selectable catalog weapons
    leon_weapon = 1,           -- 1 = Alligator Snapper (arm0007), plus selectable weapons
    muzzle_flash_scale = 0.12, -- reduced muzzle flash intensity (0.05..1.0; prevents glare)
    no_orbit = true,           -- stay calm nearby so turning/walking up lets you look at partner
    leash_radius = 11.0,       -- max autonomous roam distance ahead/around player (metres)
    lead_distance = 2.4,       -- preferred scout/standby offset near player when idle (metres)
    teleport_dist = 24.0,      -- emergency warp distance if partner gets separated
    move_speed = 5.4,          -- max run speed (m/s)
    engage_range = 18.0,       -- max enemy targeting distance (metres)
    fire_interval = 0.68,      -- seconds between burst pauses
    clip_size = 12,            -- shots before tactical reload animation
    shot_damage = 185,         -- HitPoint damage per handgun shot
    reaction_damage = 95,      -- HitPoint stagger/reaction damage per shot
    melee_damage = 340,        -- HitPoint damage on melee slash / stagger finisher
    combat_enabled = true,     -- whether partner aims, shoots & performs melee
    ai_personality = 1,        -- 1 = Bodyguard (aggressive cover), 2 = Survivor (tactical/cautious)
    use_navmesh = true,        -- use RE9 via.navigation.NavigationSurface + PathQueryReport
    use_trail = true,          -- fallback to player footsteps breadcrumb trail
    dodge_player_fire = true,  -- step aside from player's aim ray & avoid shooting through player
    command_hotkeys = true,    -- enable G Command Wheel (+ 1-4) and F5-F8 quick orders
    gamepad_commands = true,   -- enable RE5/RE6-style controller command bindings
    gamepad_combo = 1,         -- 1 = LB + D-Pad, 2 = D-Pad (Hold), 3 = L3 + D-Pad, 4 = D-Pad Tap
    partner_ladders = true,    -- enable ladder climbing/descending traversal & animations
    config_version = CONFIG_VERSION,
    smart_warp = true,         -- catch-up / unstuck teleports only happen out of the camera's view
    rescue_player = true,      -- partner goes for the enemy grabbing you (melee or two hits free you)
    ammo_player = true,        -- "Reload Me" order: partner drops handgun ammo for you
    ammo_cooldown = 60,        -- seconds between ammo drops
    partner_ammo = 1,          -- 1 = Infinite, 2 = Limited (runs dry: knife only until you give more)
    partner_ammo_max = 90,     -- partner's spare rounds in Limited mode
    strong_hp = 4000,          -- enemies with at least this max HP get the "strong enemy" tactics
    strong_tactics = true,     -- headshots on strong enemies, back off to you until they're staggered
    ai_mirror = true,          -- raise the gun and cover your aim when you aim
    wheel_slow = true,         -- slow time while the command wheel is open
    wheel_invert_y = false,    -- flip the right stick's up / down on the command wheel
    order_markers = true,      -- floor ring on the Hold / Go There / Guard spot
    aggro_level = 3,           -- enemy attention on the partner: 0 Off, 1 Less, 2 Normal, 3 More, 4 Most
    revive_hold = 1.2,         -- seconds to hold Interact next to a downed partner
    revive_hp_pct = 50,        -- partner HP after being helped up (%)
    self_revive = 0,           -- seconds until a downed partner gets up alone (0 = never)
    footstep_sounds = true,    -- partner footsteps on the real floor surface (no more constant 'tsk')
    heal_player = true,        -- partner can heal the player ("Heal Me" order: F9 / G+5 / LB+RB)
    heal_auto = true,          -- partner heals the player on their own when HP drops low
    heal_threshold = 35,       -- auto-heal when player HP is at or below this % of max
    heal_amount = 40,          -- HP restored per heal, % of player's max HP
    heal_cooldown = 45,        -- seconds between heals
}

-- One step per old version: what changed since then. The old file is copied first.
function A.migrate_cfg(data, from_ver)
    if from_ver < 2 then
        -- v4.3.1: "Zombies target Partner" (on / off) became the Enemy attention level
        if data.zombie_aggro == false then cfg.aggro_level = 0 end
    end
end

A.cfg_needs_save = false
local function load_cfg()
    -- a first start has no file yet: json.load_file would log an error for it
    local ok_g, found = pcall(fs.glob, CFG_PATH:gsub("%.", "\\.") .. "$")
    if ok_g and type(found) == "table" and #found == 0 then return end
    local ok, data = pcall(json.load_file, CFG_PATH)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if k ~= "config_version" and type(v) == type(cfg[k]) then cfg[k] = v end
        end
        local from_ver = tonumber(data.config_version) or 1
        if from_ver < CONFIG_VERSION then
            pcall(json.dump_file, string.format("grace_partner_lmd_before_config_v%d.json", from_ver), data)
            A.migrate_cfg(data, from_ver)
            A.cfg_needs_save = true
        end
    end
    cfg.config_version = CONFIG_VERSION
end

local function save_cfg()
    pcall(json.dump_file, CFG_PATH, cfg)
end

load_cfg()
if A.cfg_needs_save then save_cfg() end

-------------------------------------------------------------------------------------------------
-- Engine handles & types
-------------------------------------------------------------------------------------------------
local T_GO = sdk.find_type_definition("via.GameObject")
local M_GO_CREATE = T_GO:get_method("create(System.String)")
local M_GO_DESTROY = T_GO:get_method("destroy(via.GameObject)")
local T_APP = sdk.find_type_definition("via.Application")
local T_HP = sdk.find_type_definition("app.HitPoint")
local M_ADD_HP = T_HP and T_HP:get_method("addDamageHitPoint(System.Int32, System.Boolean, System.Boolean)")
local M_ADD_RHP = T_HP and T_HP:get_method("addDamageReactionHP(System.Int32, System.Boolean, System.Boolean)")
local T_PHYS = sdk.find_type_definition("via.physics.System")
local M_CAST_RAY = T_PHYS and T_PHYS:get_method("castRay(via.physics.CastRayQuery)")

local ACT_SND = "System.Action`1<soundlib.SoundManager.RequestInfo>"
local T_SND = sdk.find_type_definition("soundlib.SoundContainer")
local M_SND_AT = T_SND and T_SND:get_method(
    "trigger(System.UInt32, via.vec3, via.GameObject, System.UInt32, via.simplewwise.CallbackType, "
    .. ACT_SND .. ", " .. ACT_SND .. ", " .. ACT_SND .. ", " .. ACT_SND .. ")")
local M_SND_FULL = T_SND and T_SND:get_method(
    "trigger(System.UInt32, via.GameObject, via.GameObject, System.UInt32, System.Boolean, System.UInt32, via.simplewwise.CallbackType, "
    .. ACT_SND .. ", " .. ACT_SND .. ", " .. ACT_SND .. ", " .. ACT_SND .. ")")

local TYPE_MESH = sdk.typeof("via.render.Mesh")
local TYPE_DUMMYSKEL = sdk.typeof("via.motion.DummySkeleton")
local TYPE_MOTION = sdk.typeof("via.motion.Motion")
local TYPE_SOUND = sdk.typeof("soundlib.SoundContainer")
local TYPE_SMS = sdk.typeof("soundlib.SoundMotionSequence")
local TYPE_CC = sdk.typeof("via.physics.CharacterController")
local TYPE_POINTLIGHT = sdk.typeof("via.render.PointLight")
local TYPE_SPOTLIGHT = sdk.typeof("via.render.SpotLight")
local TYPE_LIGHTSHAFT = sdk.typeof("via.render.LightShaft")
local TYPE_LENSFLARE = sdk.typeof("via.effect.lensflare.LensflarePlayer")
local TYPE_STRAND_DYN = sdk.typeof("via.dynamics.GpuStrandsDynamics")
local TYPE_STRAND_BIND = sdk.typeof("app.MontageStrandsDynamicsBinder")
local T_GO_REF = sdk.find_type_definition("via.GameObjectRef")

local X = {
    snd_stop = T_SND and T_SND:get_method("stopTriggered(System.UInt32, via.GameObject, System.UInt32)"),
    t_csp    = sdk.typeof("via.character.CollisionShapePreset"),
    t_gc     = sdk.typeof("via.dynamics.GpuCloth"),
    t_agc    = sdk.typeof("app.ActorGpuCloth"),
    t_kb     = sdk.find_type_definition("via.hid.Keyboard"),
    t_gp     = sdk.find_type_definition("via.hid.GamePad"),
    gp_bits  = {},
    stair_walk = 2302,
    stair_up   = 5150,
    stair_dn   = 5155,
    bank_atk   = 6,
    atk_lowk   = 50,
    atk_pushf  = 61,
    atk_kickf  = 62,
    bank_gim   = 500,
    lad_up     = 30,
    lad_dn     = 130,
}
do
    local t_gpb = sdk.find_type_definition("via.hid.GamePadButton")
    if t_gpb then
        for _, name in ipairs({ "LUp", "LDown", "LLeft", "LRight", "LTrigTop", "RTrigTop", "LStickPush", "RDown" }) do
            local fld = t_gpb:get_field(name)
            if fld then
                local okv, v = pcall(fld.get_data, fld, nil)
                if okv and type(v) == "number" then X.gp_bits[name] = v end
            end
        end
    end
end

local WEAPON_CATALOG_ENTRIES = {
    grace = {
        { label = "Requiem Revolver (arm0400)", pfb = "GameAssets/Weapon/Prefab/arm0400.pfb", clip = 6, interval = 0.72 },
        { label = "Handgun 00 (arm0000)",       pfb = "GameAssets/Weapon/Prefab/arm0000.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 01 (arm0001)",       pfb = "GameAssets/Weapon/Prefab/arm0001.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 03 (arm0003)",       pfb = "GameAssets/Weapon/Prefab/arm0003.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 04 (arm0004)",       pfb = "GameAssets/Weapon/Prefab/arm0004.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 05 (arm0005)",       pfb = "GameAssets/Weapon/Prefab/arm0005.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 06 (arm0006)",       pfb = "GameAssets/Weapon/Prefab/arm0006.pfb", clip = 12, interval = 0.56 },
        { label = "Leon's Handgun (arm0007)",   pfb = "GameAssets/Weapon/Prefab/arm0007.pfb", clip = 15, interval = 0.52 },
        { label = "Handgun 08 (arm0008)",       pfb = "GameAssets/Weapon/Prefab/arm0008.pfb", clip = 12, interval = 0.56 },
        { label = "Shotgun 100 (arm0100)",      pfb = "GameAssets/Weapon/Prefab/arm0100.pfb", clip = 6, interval = 0.95 },
        { label = "Shotgun 103 (arm0103)",      pfb = "GameAssets/Weapon/Prefab/arm0103.pfb", clip = 6, interval = 0.95 },
        { label = "SMG / Rifle 200 (arm0200)",  pfb = "GameAssets/Weapon/Prefab/arm0200.pfb", clip = 24, interval = 0.28 },
        { label = "SMG / Rifle 202 (arm0202)",  pfb = "GameAssets/Weapon/Prefab/arm0202.pfb", clip = 24, interval = 0.28 },
        { label = "SMG / Rifle 203 (arm0203)",  pfb = "GameAssets/Weapon/Prefab/arm0203.pfb", clip = 24, interval = 0.28 },
        { label = "SMG / Rifle 204 (arm0204)",  pfb = "GameAssets/Weapon/Prefab/arm0204.pfb", clip = 24, interval = 0.28 },
    },
    leon = {
        { label = "Leon's Handgun (arm0007)",   pfb = "GameAssets/Weapon/Prefab/arm0007.pfb", clip = 15, interval = 0.52 },
        { label = "Requiem Revolver (arm0400)", pfb = "GameAssets/Weapon/Prefab/arm0400.pfb", clip = 6, interval = 0.72 },
        { label = "Handgun 00 (arm0000)",       pfb = "GameAssets/Weapon/Prefab/arm0000.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 04 (arm0004)",       pfb = "GameAssets/Weapon/Prefab/arm0004.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 06 (arm0006)",       pfb = "GameAssets/Weapon/Prefab/arm0006.pfb", clip = 12, interval = 0.56 },
        { label = "Handgun 08 (arm0008)",       pfb = "GameAssets/Weapon/Prefab/arm0008.pfb", clip = 12, interval = 0.56 },
        { label = "Shotgun 100 (arm0100)",      pfb = "GameAssets/Weapon/Prefab/arm0100.pfb", clip = 6, interval = 0.95 },
        { label = "Shotgun 103 (arm0103)",      pfb = "GameAssets/Weapon/Prefab/arm0103.pfb", clip = 6, interval = 0.95 },
        { label = "SMG / Rifle 200 (arm0200)",  pfb = "GameAssets/Weapon/Prefab/arm0200.pfb", clip = 24, interval = 0.28 },
        { label = "SMG / Rifle 203 (arm0203)",  pfb = "GameAssets/Weapon/Prefab/arm0203.pfb", clip = 24, interval = 0.28 },
    },
}

local function get_weapon_choice(prof)
    local pkey = prof and prof.key or "grace"
    local list = WEAPON_CATALOG_ENTRIES[pkey] or WEAPON_CATALOG_ENTRIES.grace
    local idx = (pkey == "grace") and cfg.grace_weapon or cfg.leon_weapon
    if idx < 1 or idx > #list then idx = 1 end
    return list[idx], list, idx
end

local LIGHT_RIG_PFB = "AppSystem/Character/CharacterPrefab/PlayerCommon/Prefab/PlayerFlashLightPoolObject.pfb"

-------------------------------------------------------------------------------------------------
-- Character Profiles (Grace ch0200 & Leon ch0100)
-------------------------------------------------------------------------------------------------
local PROFILES = {
    grace = {
        key = "grace",
        label = "Grace",
        model_id = "0200",
        ch_dir = "ch02",
        skel = "Character/ch/ch02/ch02.refskel",
        jmap = "GameAssets/Character/CharacterPrefab/cp_A1/cp_A100/JointMap/cp_A1JointMap.jmap",
        motbank = "Animation/ch/ch02/ch0200/motbank/ch0200.motbank",
        slots = { "01", "02", "09", "10", "14", "21", "40", "50" },
        handgun_pfb = "GameAssets/Weapon/Prefab/arm0400.pfb",
        melee_pfb = "GameAssets/Weapon/Prefab/arm0303.pfb", -- wp4007 Grace combat knife
        melee_bt = 5,            -- ch0200_Knife00H
        melee_b = 100,
        melee_slash = 1000,      -- Combo1_Attack (190f)
        melee_finish = 1103,     -- Hold_Pierce (275f)
        melee_push = 170,        -- bt=0, b=2 Body_Push_L (190f)
        dmg_grab = 165,          -- ch0200_Damage_0165_GM_Large_F
    },
    leon = {
        key = "leon",
        label = "Leon",
        model_id = "0100",
        ch_dir = "ch01",
        skel = "Character/ch/ch01/ch01.refskel",
        jmap = "GameAssets/Character/CharacterPrefab/cp_A0/cp_A000/JointMap/cp_A0JointMap.jmap",
        motbank = "Animation/ch/ch01/ch0100/motbank/ch0100.motbank",
        slots = { "01", "02", "09", "10", "20", "21", "40", "41", "43", "44", "45", "50" },
        pfb_suffix = { ["41"] = "001", ["44"] = "001" },
        handgun_pfb = "GameAssets/Weapon/Prefab/arm0007.pfb", -- wp0111 Leon handgun
        melee_pfb = "GameAssets/Weapon/Prefab/arm0300.pfb",   -- wp4000 Leon tactical hatchet
        melee_bt = 6,            -- ch0100_Axe00H
        melee_b = 100,
        melee_slash = 1010,      -- Combo1_Attack_F (288f)
        melee_finish = 1040,     -- Combo1_Attack_Hit_Finish (331f)
        melee_push = 1400,       -- bt=6, b=100 Spatack_Start spin/kick finisher (or b=2 170)
        dmg_grab = 155,          -- ch0100_Damage_0155_Body_Large_F
    },
}

-- Shared motion IDs across ch0200 & ch0100 (verified identical in both motbanks)
local BT_HANDGUN = 1
local BANK_HG_MOVE = 0
local MOT_HG_IDLE_CAUTION = 0
local MOT_HG_COMBAT_IDLE = 6
local MOT_HG_WALK_B = 2200
local MOT_HG_WALK_R = 2201
local MOT_HG_WALK_F = 2202
local MOT_HG_WALK_L = 2203
local MOT_HG_RUN_RB = 5100
local MOT_HG_RUN_R = 5101
local MOT_HG_RUN_F = 5102
local MOT_HG_RUN_L = 5103
local MOT_HG_RUN_LB = 5104

local BANK_HG_UPPER = 100
local MASK_UPPER_BODY = 4
local MOT_HGU_HOLD_START = 140
local MOT_HGU_HOLD_LOOP = 160
local MOT_HGU_HOLD_END = 161
local MOT_HGU_SHOOT = 1100
local MOT_HGU_RELOAD = 1200

local BT_DAMAGE = 0
local BANK_DAMAGE = 2
local MOT_DMG_HEAD_F = 0
local MOT_DMG_MED_F = 150
local MOT_DMG_PUSH_L = 170
local MOT_DMG_BLOW_START = 270
local MOT_DMG_BLOW_LOOP = 271
local MOT_DMG_GRAPPLE_CANCEL = 325

local SND_PISTOL_SHOT = 502346124
local SND_PISTOL_SHOT_GRACE = 2306885167
local SND_AIM_START = 1618725184
local SND_AIM_END = 1659952173
local SND_RELOAD_CLICK = 1829826749
local SND_KNIFE_SLASH = 1978460441
local SND_AXE_SLASH = 1875995193
local SND_FOOTSTEPS = { 1902234208, 2201739742 }
local SND_PAIN_IDS = { 2914724134, 2267615271, 2943192466 }
local SND_EFFORT_IDS = { 96467121, 1675471854, 1911090283 }

local COSTUME_LABELS = { "Default (000)" }
local costume_catalog_cache = {} -- [profile_key] = { labels = {...}, presets = { { id=..., label=..., paths=... }, ... } }
local MODE_SCOPE_LABELS = { "Campaign + Leon Must Die (All Modes)", "Only Leon Must Die", "Only Main Campaign" }
local PARTNER_MODE_LABELS = { "Auto (Grace w/ Leon | Leon w/ Grace)", "Always Grace", "Always Leon" }
local PERSONALITY_LABELS = { "Bodyguard (Aggressive Cover)", "Survivor (Tactical / Cautious)" }
local ORDER_LABELS = { "Follow", "Hold Position", "Attack Target" }
local LMD_STAGES = { "Chap1_10", "Chap3_10", "Chap3_20", "Chap3_40", "Chap4_20", "Chap4_40", "Chap5_10", "Chap5_03" }
local TYPE_NAVSURF = sdk.typeof("via.navigation.NavigationSurface")

local KEY_WHEEL = 0x47 -- G (hold to open Command Wheel + press 1/2/3/4)
local KEY_HOTKEYS = { 0x74, 0x75, 0x76, 0x77, 0x78, 0x79, 0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37, 0x38 } -- F5..F10, 1..8
A.HEAL_RANGE = 2.6     -- metres: partner must be this close to hand over a heal
A.HEAL_APPROACH = 12.0 -- metres: auto-heal walks over from up to this far
A.SIG_RECOVERY = "recovery(System.Int32, app.HitPoint.RecoveryFactor)"

local NULLABLE_V3 = ValueType.new(sdk.find_type_definition("System.Nullable`1<via.vec3>"))
local NULLABLE_QUAT = ValueType.new(sdk.find_type_definition("System.Nullable`1<via.Quaternion>"))

local function now()
    local app = sdk.get_native_singleton("via.Application")
    if app == nil then return os.clock() end
    return sdk.call_native_func(app, T_APP, "get_UpTimeSecond")
end

-- Crash breadcrumbs: the last 200 events + a status line every 10 s in reframework/data/grace_partner_crumbs.txt
-- (written at most once a second, only when something changed). The previous session's file is kept as
-- grace_partner_crumbs_prev.txt, so after a crash it holds what the mod did last.
A.CRUMBS_FILE = "grace_partner_crumbs.txt"
A.CRUMBS_PREV = "grace_partner_crumbs_prev.txt"
A.crumbs = { lines = {}, dirty = false, write_at = 0, status_at = 0 }
do
    local okr, prev = pcall(fs.read, A.CRUMBS_FILE)
    if okr and type(prev) == "string" and #prev > 0 then pcall(fs.write, A.CRUMBS_PREV, prev) end
end
local function crumb(msg)
    local okd, stamp = pcall(os.date, "%H:%M:%S")
    local line = string.format("[%s %.1f] %s", okd and stamp or "?", now(), tostring(msg))
    local l = A.crumbs.lines
    l[#l + 1] = line
    if #l > 200 then table.remove(l, 1) end
    A.crumbs.dirty = true
end
function A.flush_crumbs(t_now)
    if not A.crumbs.dirty or t_now < A.crumbs.write_at then return end
    A.crumbs.dirty = false
    A.crumbs.write_at = t_now + 1.0
    pcall(fs.write, A.CRUMBS_FILE, string.format("AI Partner v%s (config v%d)\n", MOD_VERSION, CONFIG_VERSION)
        .. table.concat(A.crumbs.lines, "\n") .. "\n")
end
crumb("script loaded")

local function log_msg(fmt, ...)
    local msg = string.format(fmt, ...)
    log.info(TAG .. msg)
    crumb(msg)
end

local function elements(arr)
    if arr == nil then return {} end
    local ok, list = pcall(arr.get_elements, arr)
    if ok and list then return list end
    local okn, n = pcall(arr.call, arr, "get_Length")
    if not okn or type(n) ~= "number" then return {} end
    local out = {}
    for i = 0, n - 1 do
        local okv, v = pcall(arr.call, arr, "GetValue(System.Int32)", i)
        if not okv then break end
        out[#out + 1] = v
    end
    return out
end

local function destroy_go(go)
    if go ~= nil then pcall(M_GO_DESTROY.call, M_GO_DESTROY, nil, go) end
end

local function wrap_angle(a)
    if a ~= a or a > 1000 or a < -1000 then return 0.0 end
    while a > math.pi do a = a - 2 * math.pi end
    while a < -math.pi do a = a + 2 * math.pi end
    return a
end

local function lerp_angle(a, b, t)
    return wrap_angle(wrap_angle(a) + wrap_angle(b - a) * t)
end

local function quat_yaw(yaw)
    local h = yaw * 0.5
    return Quaternion.new(math.cos(h), 0.0, math.sin(h), 0.0)
end

local function euler_quat(x, y, z)
    local hx, hy, hz = x * 0.5, y * 0.5, z * 0.5
    local cx, sx = math.cos(hx), math.sin(hx)
    local cy, sy = math.cos(hy), math.sin(hy)
    local cz, sz = math.cos(hz), math.sin(hz)
    return Quaternion.new(
        cy * cx * cz + sy * sx * sz,
        cy * sx * cz + sy * cx * sz,
        sy * cx * cz - cy * sx * sz,
        cy * cx * sz - sy * sx * cz
    )
end

-------------------------------------------------------------------------------------------------
-- Permanent prefab cache (prevents worker-thread use-after-free on script reset)
-------------------------------------------------------------------------------------------------
local prefab_cache = {}
local weapon_mesh_cache = {} -- [pfb_path] = { pf=..., mesh=..., mat=... }

local function new_prefab(path, permanent)
    local res = sdk.create_resource("via.PrefabResource", path)
    if res == nil then return nil end
    res:add_ref()
    local pf = sdk.create_instance("via.Prefab", true)
    if pf == nil then return nil end
    local s = sdk.create_managed_string(path)
    if permanent then
        pf:add_ref_permanent()
        s:add_ref_permanent()
    else
        pf = pf:add_ref()
        s = s:add_ref()
    end
    pf:write_qword(0x10, res:get_address())
    pf:write_qword(0x18, s:get_address())
    pf:write_qword(0x20, 1)
    return pf
end

local function prefab_exists(path)
    if prefab_cache[path:lower()] then return true end
    local pf = new_prefab(path, false)
    return pf ~= nil and pf:call("get_Exist") == true
end

local function load_prefab(path)
    local key = path:lower()
    local pf = prefab_cache[key]
    if pf == nil then
        pf = new_prefab(path, true)
        if pf == nil then return nil end
        pf:call("set_Standby", true)
        prefab_cache[key] = pf
    end
    return pf
end

local function resource_holder(res_type, holder_type, path)
    local res = sdk.create_resource(res_type, path)
    if res == nil then return nil end
    res:add_ref()
    local h = res:create_holder(holder_type)
    return h and h:add_ref() or nil
end

-------------------------------------------------------------------------------------------------
-- Physics raycast helpers (Layer 0 enableAllHits filtering Layer 1 static & Layer 8 prop solids)
-------------------------------------------------------------------------------------------------
local ray_query = nil
local world_filter = nil

local function cast_ray(p_from, p_to, use_world_filter)
    if M_CAST_RAY == nil then return nil, nil end
    if ray_query == nil then
        local q = sdk.create_instance("via.physics.CastRayQuery", true)
        if q == nil then return nil, nil end
        ray_query = q:add_ref_permanent()
        local fi = sdk.create_instance("via.physics.FilterInfo", true)
        if fi then
            -- Layer 0 returns Layer 1 (st*_COL walls/floors), Layer 8 (e_r_col props), Layer 4/17 (actors) & Layer 6 (triggers)
            pcall(fi.call, fi, "set_Layer", 0)
            pcall(fi.call, fi, "set_MaskBits", 0xFFFFFFFF)
            world_filter = fi:add_ref_permanent()
        end
    end
    local want_solid = (use_world_filter ~= false)
    local ok, pos, norm = pcall(function()
        if world_filter then
            ray_query:call("copyFilterInfo(via.physics.FilterInfo)", world_filter)
        end
        ray_query:call("setRay(via.vec3, via.vec3)", p_from, p_to)
        pcall(ray_query.call, ray_query, "clearOptions")
        if want_solid then
            pcall(ray_query.call, ray_query, "enableAllHits")
            pcall(ray_query.call, ray_query, "enableNearSort")
            pcall(ray_query.call, ray_query, "disableInsideHits")
        end
        local r = sdk.call_native_func(nil, T_PHYS, "castRay(via.physics.CastRayQuery)", ray_query)
        local n = r and r:call("get_NumContactPoints") or 0
        if not want_solid then
            if n > 0 then
                local cp = r:call("getContactPoint(System.UInt32)", 0)
                if cp then return cp:get_field("Position"), cp:get_field("Normal") end
            end
            return nil, nil
        end
        for i = 0, math.min(n - 1, 48) do
            local cp = r:call("getContactPoint(System.UInt32)", i)
            local col = r:call("getContactCollidable(System.UInt32)", i)
            if cp and col then
                local cfi = col:call("get_FilterInfo")
                local lay = cfi and cfi:call("get_Layer") or -1
                -- Accept ONLY static architecture (Layer 1) and solid props/doors (Layer 8); skip actors (cp_*) & triggers (6)
                if lay == 1 then
                    return cp:get_field("Position"), cp:get_field("Normal")
                elseif lay == 8 then
                    local cgo = col:call("get_GameObject")
                    local nm = cgo and cgo:call("get_Name") or ""
                    if nm:sub(1, 3) ~= "cp_" then
                        return cp:get_field("Position"), cp:get_field("Normal")
                    end
                end
            end
        end
        return nil, nil
    end)
    if not ok then return nil, nil end
    return pos, norm
end

local function wall_ray(p_from, p_to)
    local hit, norm = cast_ray(p_from, p_to, true)
    if hit == nil then return nil, nil end
    if norm and norm.y > 0.72 then return nil, nil end
    return hit, norm
end

-------------------------------------------------------------------------------------------------
-- Player, cutscene, camera aim ray, breadcrumb trail & active mode detection
-------------------------------------------------------------------------------------------------
local player = {
    cm = nil,
    pc = nil,
    go = nil,
    go_addr = 0,
    sc = nil,
    kind = "",
    chapter = "",
    is_lmd = false,
    in_cutscene = false,
    in_menu_pause = false,
    crouched = false,
    aiming = false,
    pos = nil,
    prev_pos = nil,
    prev_t = 0,
    speed = 0.0,
    rot = nil,
    cam_pos = nil,
    cam_dir = nil,
    aim_enemy_addr = 0,
    trail = {},
}

local function update_player_trail()
    if player.pos == nil or not cfg.use_trail then return end
    local t = player.trail
    local last = t[#t]
    if last then
        local dx, dy, dz = player.pos.x - last.x, player.pos.y - last.y, player.pos.z - last.z
        local d2 = dx * dx + dz * dz
        if d2 > 625.0 or math.abs(dy) > 6.0 then
            player.trail = {}
            t = player.trail
            last = nil
        elseif d2 < 0.56 then
            return
        end
    end
    t[#t + 1] = { x = player.pos.x, y = player.pos.y, z = player.pos.z }
    if #t > 80 then table.remove(t, 1) end
end

local function detect_lmd()
    local ok, is_lmd = pcall(function()
        local mg = sdk.get_managed_singleton("app.MainGameFlowManager")
        return mg ~= nil and mg:call("get_IsOneSideLMode") == true
    end)
    return ok and is_lmd == true
end

local function detect_cutscene()
    local ok, playing = pcall(function()
        local tm = sdk.get_managed_singleton("app.TimelineEventMediator")
        return tm ~= nil and tm:call("get_IsPlayingCutScene") == true
    end)
    return ok and playing == true
end

local function detect_menu_pause()
    local gm = sdk.get_managed_singleton("app.GuiManager")
    if gm then
        local ok1, a1 = pcall(gm.call, gm, "get_ActiveGuiWithPause")
        if ok1 and a1 == true then return true end
        local ok2, wm = pcall(gm.call, gm, "get_IsOpenWorldMap")
        if ok2 and wm == true then return true end
        for _, getter in ipairs({ "get_Inventory", "get_PauseMenu", "get_ItemBox" }) do
            local ok3, obj = pcall(gm.call, gm, getter)
            if ok3 and obj then
                local ok4, act = pcall(obj.call, obj, "get_Active")
                if ok4 and act == true then return true end
            end
        end
    end
    local pm = sdk.get_managed_singleton("app.PauseManager")
    if pm then
        local okb, bits = pcall(pm.get_field, pm, "_CurrentPauseTypeBits")
        if okb and type(bits) == "number" and bits ~= 0 then return true end
    end
    return false
end

local function update_player_state()
    local cm = sdk.get_managed_singleton("app.CharacterManager")
    player.cm = cm
    local pc = cm and cm:call("get_PlayerContextFast")
    local go = pc and pc:call("get_GameObject")
    if go == nil then
        player.pc, player.go, player.go_addr, player.sc = nil, nil, 0, nil
        player.kind, player.chapter = "", ""
        player.is_lmd, player.in_cutscene, player.in_menu_pause, player.crouched, player.aiming = false, false, false, false, false
        player.pos, player.prev_pos, player.rot, player.cam_pos, player.cam_dir = nil, nil, nil, nil, nil
        player.speed, player.prev_t = 0.0, 0
        player.aim_enemy_addr = 0
        player.trail = {}
        return false
    end
    local addr = go:get_address()
    if addr ~= player.go_addr then
        player.pc, player.go, player.go_addr = pc, go, addr
        player.sc = go:call("getComponent(System.Type)", TYPE_SOUND)
        local okk, kind = pcall(function() return pc:call("get_KindID"):call("ToString") end)
        player.kind = okk and kind or "?"
        local folder = go:call("get_Folder")
        local path = folder and folder:call("get_Path") or ""
        player.chapter = path:match("^MainGame/([^/]+)") or path
        player.prev_pos = nil
        player.speed = 0.0
        player.trail = {}
    end
    player.is_lmd = detect_lmd()
    player.in_cutscene = detect_cutscene()
    player.in_menu_pause = detect_menu_pause()
    local okcm, cmn = pcall(pc.call, pc, "get_Common")
    -- (v4.3.1) Before, "a and b and pcall(...) or false, false" took the second value from the trailing "false",
    -- so crouched / aiming were always false (no line-of-fire dodge, stealth ignored crouching).
    local function common_flag(getter)
        if not okcm or cmn == nil then return false end
        local ok, v = pcall(cmn.call, cmn, getter)
        return ok and v == true
    end
    player.crouched = common_flag("get_IsCrouch")
    player.aiming = common_flag("get_IsHolding") or common_flag("get_IsShooting")
    local tr = go:call("get_Transform")
    player.pos = tr and tr:call("get_Position")
    player.rot = tr and tr:call("get_Rotation")
    local t_now = now()
    if player.pos and player.prev_pos and t_now > player.prev_t then
        local dt_p = t_now - player.prev_t
        if dt_p >= 0.04 then
            local dx, dz = player.pos.x - player.prev_pos.x, player.pos.z - player.prev_pos.z
            local inst_spd = math.sqrt(dx * dx + dz * dz) / dt_p
            player.speed = player.speed * 0.55 + math.min(7.0, inst_spd) * 0.45
            player.prev_pos = Vector3f.new(player.pos.x, player.pos.y, player.pos.z)
            player.prev_t = t_now
        end
    elseif player.pos then
        player.prev_pos = Vector3f.new(player.pos.x, player.pos.y, player.pos.z)
        player.prev_t = t_now
        player.speed = 0.0
    end
    local cam = sdk.get_primary_camera()
    local cwm = cam and cam:call("get_WorldMatrix")
    if cwm then
        player.cam_pos = cwm[3]
        local d = Vector3f.new(-cwm[2].x, -cwm[2].y, -cwm[2].z)
        local dl = d:length()
        player.cam_dir = dl > 0.001 and Vector3f.new(d.x / dl, d.y / dl, d.z / dl) or nil
    else
        player.cam_pos, player.cam_dir = nil, nil
    end
    update_player_trail()
    return player.pos ~= nil
end

local function desired_partner_key()
    if cfg.partner_mode == 2 then return "grace" end
    if cfg.partner_mode == 3 then return "leon" end
    -- Auto: Grace during Leon chapters & LMD; Leon during Grace chapters
    if player.kind == "cp_A100" then return "leon" end
    return "grace"
end

local function should_be_active()
    if not cfg.enabled or player.go == nil or player.pos == nil then return false end
    if player.kind ~= "cp_A000" and player.kind ~= "cp_A100" then return false end
    if cfg.mode_scope == 2 and not player.is_lmd then return false end
    if cfg.mode_scope == 3 and player.is_lmd then return false end
    return true
end

-------------------------------------------------------------------------------------------------
-- AI Partner entity (supports both Grace ch0200 and Leon ch0100)
-------------------------------------------------------------------------------------------------
local grace = {
    state = "idle",        -- idle | loading | ready | failed
    profile_key = "grace",
    profile = PROFILES.grace,
    costume = 0,
    loads = {},
    root = nil,
    mot = nil,
    layer0 = nil,
    layer1 = nil,
    layer2 = nil,
    mot_ready = false,
    mot_wait = 0,
    mot_paused = false,
    l0_key = "",
    l0_switch_at = 0,
    l0_speed = 1.0,
    l0_last_frame = -1.0,
    vert_speed = 0.0,
    on_stairs = 0,          -- 0 = flat, 1 = up, -1 = down
    climbing_ladder = false,
    ladder_until = 0,
    gp_prev = 0,
    gp_hold_t = 0,
    voice_text = "",
    voice_until = 0,
    weapon_idx = 1,
    hair_strands = true,
    melee_anim = nil,
    l1_key = "",
    l1_blend = 0.0,
    l1_mode = "off",       -- off | hold_start | hold | shoot | reload | melee_upper
    l1_timer = 0,
    l2_blend = 0.0,
    l2_timer = 0,
    parts = {},
    strands = {},
    strand_reset = 0,
    joints = {},
    rest_rot = {},
    weapon = nil,          -- handgun GO on R_Wep
    melee_weapon = nil,    -- knife / hatchet GO on R_Wep
    weapon_sc = nil,       -- weapon SoundContainer for gunfire/aim/reload audio
    melee_sc = nil,        -- melee SoundContainer for knife/hatchet swing audio
    sc = nil,              -- partner body SoundContainer
    sms = nil,             -- partner SoundMotionSequence
    cc = nil,              -- native CharacterController capsule
    face_mot = nil,        -- sub-mesh facial Motion component (ch*_10_*)
    face_l0_key = "",
    face_l1_key = "",
    face_l2_key = "",
    face_hurt_until = 0,
    face_atk_until = 0,
    face_mouth_until = 0,
    face_blink_at = 0,
    face_blink_end = 0,
    last_step_idx = -1,
    step_dist = 0,
    heal_ready_at = 0,
    heal_pending_until = 0,
    heal_auto_check = 0,
    heals_given = 0,
    ammo_ready_at = 0,
    ammo_pending_until = 0,
    ammo_drop_req = false,
    ammo_given = 0,
    ammo_reserve = 0,
    ammo_empty_said = false,
    rescues = 0,
    warps = 0,
    separated_since = 0,
    last_target_addr = 0,
    last_target_until = 0,
    nolos_since = 0,
    peek_spot = nil,
    peek_until = 0,
    hold_kind = "hold",
    revive_t = 0,
    down_since = 0,
    time_scale = 1.0,
    wheel_pick = 0,
    wheel_was_open = false,
    showing_melee = false,
    visible = true,
    muzzle = nil,
    flash_until = 0,
    pos = nil,
    vel = Vector3f.new(0, 0, 0),
    yaw = 0,
    moving = false,
    running = false,
    walk_phase = 0,
    recoil = 0,
    aim_pitch = 0,
    smooth_pitch = 0,
    last_shot = 0,
    shots_in_clip = 0,
    reload_until = 0,
    burst_left = 0,
    burst_pause_until = 0,
    vigilance_pos = nil,
    vigilance_until = 0,
    last_tick = 0,
    -- Performance caches & profiler
    enemies_cache = {},
    enemies_scan_at = 0,
    enemy_kinds = {},
    enemy_kinds_n = 0,
    enemy_max_hp = {},
    steer_vec = nil,
    steer_at = 0,
    aggro_at = 0,
    ground_checked = false,
    tick_ms = 0.0,
    -- Roam / navigation state
    roam_pos = nil,
    roam_until = 0,
    stuck_timer = 0,
    last_check_pos = nil,
    nav_surf = nil,
    nav_rep = nil,
    nav_path = nil,
    nav_idx = 1,
    nav_goal = nil,
    nav_at = 0,
    nav_active = false,
    follow_spot = nil,
    follow_anchor = nil,
    follow_yaw = 0,
    -- Enemy joint cache & quick orders / UI wheel
    enemy_joints = {},
    enemy_joints_n = 0,
    order_move = 1,        -- 1 = Follow, 2 = Hold Position, 3 = Attack Target
    order_fire = 1,        -- 1 = Free Fire, 2 = Hold Fire
    hold_pos = nil,
    focus_addr = 0,
    toast_text = "",
    toast_until = 0,
    wheel_open = false,
    key_prev = {},
    -- Melee & Stagger Finisher state
    melee_until = 0,
    melee_cooldown_until = 0,
    recent_stagger = {},   -- [addr] = expire_time
    pending_damage = {},   -- queued for post-UpdateBehavior flush so onDeadEquip/dropWeapon stays safe
    respawn_requested = false,
    -- Aggro, HP & grab/death state
    hp = cfg.max_hp,
    dead = false,
    last_ranged_hit = 0,
    grab_state = "none",   -- none | struggle | cancel | flinch | melee | dead
    grab_phase_until = 0,
    grab_cooldown_until = 0,
    grab_enemy = nil,
    recent_aggro = {},     -- [td_addr] = expire_time
    -- Telemetry
    target_id = "none",
    target_hp = 0,
    shots_fired = 0,
    melee_hits = 0,
    kills = 0,
    grabs_survived = 0,
    t0 = 0,
}

local function reset_anim_tracking()
    grace.l0_key = ""
    grace.l1_key = ""
    grace.l1_blend = 0.0
    grace.l1_mode = "off"
    grace.l1_timer = 0
    grace.l2_blend = 0.0
    grace.l2_timer = 0
    grace.face_l0_key = ""
    grace.face_l1_key = ""
    grace.face_l2_key = ""
end

local function set_partner_visible(vis)
    if grace.visible == vis then return end
    grace.visible = vis
    for _, p in ipairs(grace.parts) do
        pcall(p.call, p, "set_DrawSelf", vis)
    end
    if grace.weapon then pcall(grace.weapon.call, grace.weapon, "set_DrawSelf", vis and not grace.showing_melee) end
    if grace.melee_weapon then pcall(grace.melee_weapon.call, grace.melee_weapon, "set_DrawSelf", vis and grace.showing_melee) end
    if not vis and grace.muzzle and grace.muzzle.point then
        pcall(grace.muzzle.point.call, grace.muzzle.point, "set_Enabled", false)
    end
end

local function set_active_weapon_visual(use_melee)
    grace.showing_melee = use_melee
    if not grace.visible then return end
    if grace.weapon then pcall(grace.weapon.call, grace.weapon, "set_DrawSelf", not use_melee) end
    if grace.melee_weapon then pcall(grace.melee_weapon.call, grace.melee_weapon, "set_DrawSelf", use_melee) end
end

local function destroy_grace()
    if grace.sms then
        pcall(grace.sms.call, grace.sms, "removeWeaponContainer")
        pcall(grace.sms.call, grace.sms, "onUnload")
        pcall(grace.sms.call, grace.sms, "set_Enabled", false)
    end
    if grace.cc then pcall(grace.cc.call, grace.cc, "set_Enabled", false) end
    if grace.nav_surf then pcall(grace.nav_surf.call, grace.nav_surf, "set_Enabled", false) end
    if grace.sc then pcall(grace.sc.call, grace.sc, "stopAll") end
    if grace.weapon_sc then pcall(grace.weapon_sc.call, grace.weapon_sc, "stopAll") end
    if grace.melee_sc then pcall(grace.melee_sc.call, grace.melee_sc, "stopAll") end
    if grace.muzzle and grace.muzzle.go then destroy_go(grace.muzzle.go) end
    if grace.melee_weapon then destroy_go(grace.melee_weapon) end
    if grace.weapon and grace.weapon ~= grace.root then destroy_go(grace.weapon) end
    for _, p in ipairs(grace.parts) do destroy_go(p) end
    if grace.root then destroy_go(grace.root) end
    grace.pending_damage = {}
    grace.state = "idle"
    grace.loads = {}
    grace.root = nil
    grace.mot = nil
    grace.layer0 = nil
    grace.layer1 = nil
    grace.layer2 = nil
    grace.sc = nil
    grace.sms = nil
    grace.cc = nil
    grace.face_mot = nil
    grace.weapon_sc = nil
    grace.melee_sc = nil
    grace.last_step_idx = -1
    grace.step_dist = 0
    grace.heal_pending_until = 0
    grace.mot_ready = false
    grace.mot_wait = 0
    grace.mot_paused = false
    grace.vert_speed = 0.0
    grace.on_stairs = 0
    grace.climbing_ladder = false
    grace.ladder_until = 0
    reset_anim_tracking()
    grace.parts = {}
    grace.strands = {}
    grace.joints = {}
    grace.rest_rot = {}
    grace.weapon = nil
    grace.melee_weapon = nil
    grace.showing_melee = false
    grace.visible = true
    grace.muzzle = nil
    grace.flash_until = 0
    grace.pos = nil
    grace.vel = Vector3f.new(0, 0, 0)
    grace.roam_pos = nil
    grace.last_check_pos = nil
    grace.nav_surf = nil
    grace.nav_path = nil
    grace.nav_idx = 1
    grace.nav_goal = nil
    grace.nav_at = 0
    grace.nav_active = false
    grace.enemies_cache = {}
    grace.enemies_scan_at = 0
    grace.enemy_kinds = {}
    grace.enemy_max_hp = {}
    grace.enemy_kinds_n = 0
    grace.steer_vec = nil
    grace.steer_at = 0
    grace.aggro_at = 0
    grace.ground_checked = false
    grace.tick_ms = 0.0
    grace.l0_switch_at = 0
    grace.l0_speed = 1.0
    grace.l0_last_frame = -1.0
    grace.follow_spot = nil
    grace.follow_anchor = nil
    grace.enemy_joints = {}
    grace.enemy_joints_n = 0
    grace.hold_pos = nil
    grace.focus_addr = 0
    grace.melee_until = 0
    grace.recent_stagger = {}
    grace.hp = cfg.max_hp
    grace.dead = false
    grace.last_ranged_hit = 0
    grace.grab_state = "none"
    grace.grab_enemy = nil
    grace.recent_aggro = {}
    grace.target_id = "none"
    grace.target_hp = 0
end

local function describe_grace_preset(mid, pid, paths)
    if mid == 250 then
        return string.format("FBI / Flashback #%03d (ch0250)", pid)
    end
    local by_slot = {}
    for _, item in ipairs(paths) do by_slot[item.slot] = item.pfb end
    if pid == 1 then return "Red Jacket + Hoodie (001)"
    elseif pid == 4 then return "Jacket + Alt Hoodie (004)"
    elseif pid == 6 then return "T-Shirt Only #1 (006)"
    elseif pid == 7 then return "T-Shirt Only #2 (007)"
    elseif pid == 12 then return "Battle-Worn Jacket (012)"
    elseif pid == 13 then return "Dark T-Shirt (013)"
    elseif pid == 100 then return "Bonus Casual Outfit (100)"
    elseif not by_slot["45"] then return string.format("No-Jacket Outfit #%03d", pid)
    end
    return string.format("Outfit #%03d", pid)
end

local function get_costume_catalog(prof)
    local cached = costume_catalog_cache[prof.key]
    if cached then return cached end

    local list = {}
    local labels = {}
    local seen_key = {}

    -- Entry 1: Profile baseline default (_000, or verified _001 for Leon slots 41/44)
    local def_paths = {}
    for _, slot in ipairs(prof.slots) do
        local suf = prof.pfb_suffix and prof.pfb_suffix[slot] or "000"
        def_paths[#def_paths + 1] = {
            slot = slot,
            pfb = string.format("Character/ch/%s/%s/%s/ch%s_%s_%s.pfb", prof.ch_dir, prof.model_id, slot, prof.model_id, slot, suf),
        }
    end
    local def_lbl = (prof.key == "grace") and "Default Vest / Classic (000)" or "Default (000)"
    list[1] = { pid = 0, mid = tonumber(prof.model_id) or 200, label = def_lbl, paths = def_paths }
    labels[1] = def_lbl
    seen_key["200:0"] = true
    seen_key["100:0"] = true

    -- Read real installed presets from RE9's in-memory MontageManager Catalog (including mid=250 ch0250 for Grace!)
    pcall(function()
        local cm = player.cm or sdk.get_managed_singleton("app.CharacterManager")
        local mm = cm and cm:call("get_MontageManager")
        local cat = mm and mm:get_field("Catalog")
        local pd = cat and cat:get_field("<PresetDict>k__BackingField")
        local ents = pd and pd:get_field("_entries")
        local cnt = pd and pd:get_field("_count") or 0
        local want_kind = (prof.key == "grace") and "cp_A100" or "cp_A000"
        local want_mid = tonumber(prof.model_id) or ((prof.key == "grace") and 200 or 100)
        local alt_mid = (prof.key == "grace") and 250 or -1

        local presets = {}
        for i = 0, cnt - 1 do
            local e = ents:get_element(i)
            local k = e:get_field("key")
            local kn = k and pcall(k.call, k, "ToString") and k:call("ToString") or ""
            if kn == want_kind then
                local sub = e:get_field("value")
                local se = sub and sub:get_field("_entries")
                local sc = sub and sub:get_field("_count") or 0
                for j = 0, sc - 1 do
                    local sv = se:get_element(j):get_field("value")
                    local pdat = sv and sv:get_field("<PresetData>k__BackingField")
                    local mid = pdat and pdat:get_field("_ModelID")
                    local pid = pdat and pdat:get_field("_ID")
                    local plist = pdat and pdat:get_field("_PartsList")
                    local skey = tostring(mid) .. ":" .. tostring(pid)
                    local valid_mid = (mid == want_mid and pid and pid > 0 and pid <= 200)
                        or (mid == alt_mid and pid and pid >= 0 and pid <= 200)
                    if valid_mid and not seen_key[skey] and plist then
                        local ppaths = {}
                        local has_ext = false
                        local pn = plist:call("get_Count") or 0
                        for pi = 0, pn - 1 do
                            local it = plist:call("get_Item", pi)
                            local pnm = it and tostring(it:get_field("_PartsName") or "")
                            local pf = it and it:get_field("_PrefabResource")
                            local pfp = pf and pcall(pf.call, pf, "get_ResourcePath") and pf:call("get_ResourcePath") or ""
                            if pfp ~= "" then
                                if pfp:sub(1, 1) == "@" then
                                    has_ext = true
                                    break
                                end
                                ppaths[#ppaths + 1] = { slot = pnm, pfb = pfp }
                            end
                        end
                        if not has_ext and #ppaths >= 4 then
                            seen_key[skey] = true
                            local clsp = pdat:get_field("_CollisionShapePresetResource")
                            local clsp_p = clsp and pcall(clsp.call, clsp, "get_ResourcePath") and clsp:call("get_ResourcePath") or nil
                            presets[#presets + 1] = { mid = mid, pid = pid, paths = ppaths, clsp = clsp_p }
                        end
                    end
                end
            end
        end
        table.sort(presets, function(a, b)
            if a.mid ~= b.mid then return a.mid < b.mid end
            return a.pid < b.pid
        end)
        for _, pr in ipairs(presets) do
            local lbl = (prof.key == "grace") and describe_grace_preset(pr.mid, pr.pid, pr.paths) or string.format("Outfit #%03d", pr.pid)
            list[#list + 1] = { mid = pr.mid, pid = pr.pid, label = lbl, paths = pr.paths, clsp = pr.clsp }
            labels[#labels + 1] = lbl
        end
    end)

    local entry = { presets = list, labels = labels }
    if #list > 1 then
        costume_catalog_cache[prof.key] = entry
    end
    COSTUME_LABELS = labels
    return entry
end

local function queue_weapon_prefab(pfb_path)
    if not pfb_path or pfb_path == "" then return end
    if weapon_mesh_cache[pfb_path] == nil and prefab_exists(pfb_path) then
        weapon_mesh_cache[pfb_path] = { pf = load_prefab(pfb_path), mesh = "", mat = "" }
    end
end

local function begin_spawn_grace()
    destroy_grace()
    local pkey = desired_partner_key()
    local prof = PROFILES[pkey] or PROFILES.grace
    grace.profile_key = prof.key
    grace.profile = prof
    grace.state = "loading"
    grace.costume = cfg.costume
    grace.t0 = now()
    local cat = get_costume_catalog(prof)
    local preset = cat.presets[cfg.costume] or cat.presets[1]
    if cfg.costume > #cat.presets then cfg.costume = 1 end
    grace.costume = cfg.costume
    grace.hair_strands = cfg.hair_strands
    local w_choice, _, w_idx = get_weapon_choice(prof)
    grace.weapon_idx = w_idx
    grace.clsp_path = preset.clsp or ((prof.key == "grace") and "Character/ch/ch02/0200/ch0200.clsp" or "Character/ch/ch01/0100/ch0100.clsp")

    local resolved_paths = {}
    local has_hair_21 = false
    for _, item in ipairs(preset.paths) do
        local slot = item.slot
        local pfb = item.pfb
        if prof.key == "grace" and cfg.hair_strands and (slot == "20" or slot == "21") then
            local strand_pfb = "Character/ch/ch02/0200/21/ch0200_21_000.pfb"
            if prefab_exists(strand_pfb) then
                slot = "21"
                pfb = strand_pfb
            end
        end
        if slot == "20" or slot == "21" then has_hair_21 = true end
        resolved_paths[#resolved_paths + 1] = { slot = slot, pfb = pfb }
    end
    if prof.key == "grace" and not has_hair_21 then
        local fb_hair = cfg.hair_strands and "Character/ch/ch02/0200/21/ch0200_21_000.pfb" or "Character/ch/ch02/0200/20/ch0200_20_001.pfb"
        resolved_paths[#resolved_paths + 1] = { slot = cfg.hair_strands and "21" or "20", pfb = fb_hair }
    end
    for _, item in ipairs(resolved_paths) do
        local pfb = item.pfb
        if prefab_exists(pfb) then
            local pf = load_prefab(pfb)
            if pf then
                grace.loads[#grace.loads + 1] = { slot = item.slot, pf = pf, path = pfb }
            end
        end
    end
    grace.skel = resource_holder("via.motion.SkeletonResource", "via.motion.SkeletonResourceHolder", prof.skel)
    grace.jmap = resource_holder("via.motion.JointMapResource", "via.motion.JointMapResourceHolder", prof.jmap)
    grace.motbank = resource_holder("via.motion.MotionBankResource", "via.motion.MotionBankResourceHolder", prof.motbank)
    queue_weapon_prefab(w_choice and w_choice.pfb or prof.handgun_pfb)
    queue_weapon_prefab(prof.melee_pfb)
    load_prefab(LIGHT_RIG_PFB)
    if grace.skel == nil or #grace.loads == 0 then
        grace.state = "failed"
        log_msg("failed to queue %s assets (skel=%s, parts=%d)", prof.label, tostring(grace.skel ~= nil), #grace.loads)
    end
end

local function bind_strands()
    local by_slot = {}
    for _, go in ipairs(grace.parts) do
        local slot = go:call("get_Name"):match("^ch%d%d%d%d_(%d%d)_")
        if slot then by_slot[slot] = go end
    end
    grace.strands = {}
    for _, go in ipairs(grace.parts) do
        local c = go:call("get_Transform"):call("get_Child")
        while c do
            local g = c:call("get_GameObject")
            local d = g and g:call("getComponent(System.Type)", TYPE_STRAND_DYN)
            local b = d and g:call("getComponent(System.Type)", TYPE_STRAND_BIND)
            local target = b and by_slot[b:call("get_BindTargetName")]
            if target then
                local ref = ValueType.new(T_GO_REF)
                ref:call(".ctor(via.GameObject)", target)
                d:call("set_BindingGameObject", ref)
                grace.strands[#grace.strands + 1] = d
            end
            c = c:call("get_Next")
        end
    end
end

local function bind_cloth_and_physics()
    local has_jacket = false
    for _, go in ipairs(grace.parts) do
        local nm = go:call("get_Name") or ""
        if nm:find("_45_") then
            has_jacket = true
            break
        end
    end
    for _, go in ipairs(grace.parts) do
        local nm = go:call("get_Name") or ""
        if has_jacket and nm:find("_40_") then
            local tr = go:call("get_Transform")
            if tr then pcall(tr.call, tr, "set_LocalScale", Vector3f.new(0.965, 1.0, 0.955)) end
        end
        -- Keep GpuCloth in rigid skinned bind pose (BlendWeight = 0) so outer jackets (45_*) never sag into inner torso/hoodie (40_*) without PlayerMeshController
        local agc = X.t_agc and go:call("getComponent(System.Type)", X.t_agc)
        if agc then
            pcall(agc.call, agc, "set_Enabled", false)
            pcall(agc.call, agc, "set_ManualSimulationStrength", 0.0)
            pcall(agc.call, agc, "set_ManualSimulationBlend", 0.0)
        end
        local gc = X.t_gc and go:call("getComponent(System.Type)", X.t_gc)
        if gc then
            pcall(gc.call, gc, "set_BlendWeight", 0.0)
            pcall(gc.call, gc, "set_Enabled", false)
        end
    end
end

local function clone_sound_userdata_to_sc(target_sc, source_sc)
    if target_sc == nil or source_sc == nil then return false end
    local ok_any = false
    pcall(function()
        local udl = source_sc:get_field("_UserDataList")
        local n = udl and udl:call("get_Count") or 0
        for i = 0, n - 1 do
            local u = udl:call("get_Item", i)
            if u then
                pcall(target_sc.call, target_sc, "dynamicLoadImmediate(soundlib.SoundContainableUserData)", u)
                ok_any = true
            end
        end
        pcall(target_sc.call, target_sc, "reconstructTriggerInfoList")
    end)
    return ok_any
end

local function extract_weapon_resources(pfb_path)
    local entry = weapon_mesh_cache[pfb_path]
    if entry == nil then
        queue_weapon_prefab(pfb_path)
        entry = weapon_mesh_cache[pfb_path]
    end
    if entry == nil or entry.mesh ~= "" or entry.pf == nil then return entry end
    if not entry.pf:call("get_Ready") then return entry end
    local tmp = entry.pf:call("instantiate(via.vec3)", Vector3f.new(0, -1000, 0))
    if tmp == nil then return entry end
    pcall(tmp.call, tmp, "set_UpdateSelf", false)
    local mc = tmp:call("getComponent(System.Type)", TYPE_MESH)
    if mc then
        local mh = mc:call("getMesh")
        local mt = mc:call("get_Material")
        entry.mesh = mh and mh:call("get_ResourcePath") or ""
        entry.mat = mt and mt:call("get_ResourcePath") or ""
        entry.pe_off = {}
        local ok_pc, pe_cnt = pcall(mc.call, mc, "getPartsEnableCount")
        if ok_pc and type(pe_cnt) == "number" then
            for pi = 0, pe_cnt - 1 do
                local ok_e, en = pcall(mc.call, mc, "getPartsEnable", pi)
                if ok_e and en == false then
                    entry.pe_off[#entry.pe_off + 1] = pi
                end
            end
        end
    end
    local wsc = tmp:call("getComponent(System.Type)", TYPE_SOUND)
    if wsc then
        local t_snd_ud = sdk.find_type_definition("soundlib.SoundContainableUserData")
        local udl = wsc:get_field("_UserDataList")
        local n = udl and udl:call("get_Count") or 0
        entry.snd_uds = {}
        for i = 0, n - 1 do
            local u = udl:call("get_Item", i)
            if u then
                local td = u:get_type_definition()
                if t_snd_ud == nil or (td and td:is_a(t_snd_ud)) then
                    entry.snd_uds[#entry.snd_uds + 1] = u:add_ref_permanent()
                end
            end
        end
    end
    destroy_go(tmp)
    return entry
end

local function create_weapon_go(go_name, pfb_path, draw_initially)
    if grace.root == nil then return nil, nil end
    local info = extract_weapon_resources(pfb_path)
    if info == nil or info.mesh == "" then return nil, nil end
    local go = M_GO_CREATE:call(nil, go_name)
    if go == nil then return nil, nil end
    local ref = go:add_ref()
    local mc = ref:call("createComponent(System.Type)", TYPE_MESH)
    local mh = resource_holder("via.render.MeshResource", "via.render.MeshResourceHolder", info.mesh)
    local mm = info.mat ~= "" and resource_holder("via.render.MeshMaterialResource", "via.render.MeshMaterialResourceHolder", info.mat)
    if mh then mc:call("setMesh", mh) end
    if mm then mc:call("set_Material", mm) end
    if info.pe_off then
        for _, pi in ipairs(info.pe_off) do
            pcall(mc.call, mc, "setPartsEnable", pi, false)
        end
    end
    local sc = nil
    if info.snd_uds and #info.snd_uds > 0 then
        local ok_sc, csc = pcall(ref.call, ref, "createComponent(System.Type)", TYPE_SOUND)
        if ok_sc and csc then
            for _, u in ipairs(info.snd_uds) do
                pcall(csc.call, csc, "dynamicLoadImmediate(soundlib.SoundContainableUserData)", u)
            end
            pcall(csc.call, csc, "reconstructTriggerInfoList")
            sc = csc:add_ref()
        end
    end
    local t = ref:call("get_Transform")
    t:call("setParent(via.Transform, System.Boolean)", grace.root:call("get_Transform"), false)
    t:call("set_ParentJoint", "R_Wep")
    t:call("set_LocalPosition", Vector3f.new(0, 0, 0))
    t:call("set_LocalRotation", Quaternion.new(1, 0, 0, 0))
    ref:call("set_DrawSelf", draw_initially == true)
    return ref, sc
end

local function attach_weapons()
    if grace.root == nil then return end
    local w_choice, _, w_idx = get_weapon_choice(grace.profile)
    local want_pfb = (w_choice and w_choice.pfb) or grace.profile.handgun_pfb
    if grace.weapon ~= nil and grace.weapon_idx ~= w_idx then
        if grace.sms then pcall(grace.sms.call, grace.sms, "removeWeaponContainer") end
        if grace.weapon_sc then pcall(grace.weapon_sc.call, grace.weapon_sc, "stopAll") end
        destroy_go(grace.weapon)
        grace.weapon = nil
        grace.weapon_sc = nil
    end
    if grace.weapon == nil then
        grace.weapon_idx = w_idx
        grace.weapon, grace.weapon_sc = create_weapon_go("partner_lmd_handgun", want_pfb, grace.visible and not grace.showing_melee)
        if grace.sms and grace.weapon_sc then
            pcall(grace.sms.call, grace.sms, "addWeaponContainer", grace.weapon_sc, 1138773017)
        end
    end
    if grace.melee_weapon == nil then
        grace.melee_weapon, grace.melee_sc = create_weapon_go("partner_lmd_melee", grace.profile.melee_pfb, grace.visible and grace.showing_melee)
    end
end

local function snap_ground(x, z, ref_y)
    if M_CAST_RAY == nil then return ref_y, false end
    if ray_query == nil then cast_ray(Vector3f.new(x, ref_y + 1, z), Vector3f.new(x, ref_y - 1, z), true) end
    -- Always anchor to partner's own ref_y so raised platforms and staircases never snap down to a sub-floor near player.pos.y
    local p_from = Vector3f.new(x, ref_y + 0.85, z)
    local p_to = Vector3f.new(x, ref_y - 3.5, z)

    local best_y, best_d = nil, 1e9
    local ok = pcall(function()
        if world_filter then ray_query:call("copyFilterInfo(via.physics.FilterInfo)", world_filter) end
        ray_query:call("setRay(via.vec3, via.vec3)", p_from, p_to)
        pcall(ray_query.call, ray_query, "clearOptions")
        pcall(ray_query.call, ray_query, "enableAllHits")
        pcall(ray_query.call, ray_query, "enableNearSort")
        local r = sdk.call_native_func(nil, T_PHYS, "castRay(via.physics.CastRayQuery)", ray_query)
        local n = r and r:call("get_NumContactPoints") or 0
        for i = 0, math.min(n - 1, 48) do
            local cp = r:call("getContactPoint(System.UInt32)", i)
            local col = r:call("getContactCollidable(System.UInt32)", i)
            if cp and col then
                local cfi = col:call("get_FilterInfo")
                local lay = cfi and cfi:call("get_Layer") or -1
                if lay == 1 or lay == 8 then
                    local ok_hit = (lay == 1)
                    if not ok_hit then
                        local cgo = col:call("get_GameObject")
                        local nm = cgo and cgo:call("get_Name") or ""
                        ok_hit = (nm:sub(1, 3) ~= "cp_")
                    end
                    if ok_hit then
                        local pos = cp:get_field("Position")
                        local nrm = cp:get_field("Normal")
                        -- Accept >= 0.45 slope normal (stairs/ramps) and cap climb at +0.52m so walls/stages cannot be stepped through
                        if (nrm == nil or nrm.y >= 0.45) and pos.y <= ref_y + 0.52 then
                            local d = math.abs(pos.y - ref_y)
                            if d < best_d then
                                best_d = d
                                best_y = pos.y
                            end
                        end
                    end
                end
            end
        end
    end)
    if ok and best_y ~= nil then
        return best_y, true
    end
    return ref_y, false
end

local function snap_ground_near_player(x, z, cur_y)
    local y, found = snap_ground(x, z, cur_y)
    if found then return y, true end
    if player.pos then
        local py, pfound = snap_ground(x, z, player.pos.y)
        if pfound and math.abs(py - cur_y) < 1.35 then
            return py, true
        end
    end
    return y, false
end

local function clamp_walkable_from_player(cand)
    local p_chest = Vector3f.new(player.pos.x, player.pos.y + 1.0, player.pos.z)
    local c_chest = Vector3f.new(cand.x, player.pos.y + 1.0, cand.z)
    local hit = wall_ray(p_chest, c_chest)
    if hit then
        local dv = Vector3f.new(cand.x - player.pos.x, 0, cand.z - player.pos.z)
        local len = math.sqrt(dv.x * dv.x + dv.z * dv.z)
        local hd = math.sqrt((hit.x - player.pos.x)^2 + (hit.z - player.pos.z)^2)
        if len > 0.1 then
            local safe_d = math.max(0.4, hd - 0.65)
            local sx = player.pos.x + (dv.x / len) * safe_d
            local sz = player.pos.z + (dv.z / len) * safe_d
            return Vector3f.new(sx, snap_ground_near_player(sx, sz, player.pos.y), sz)
        end
    end
    return Vector3f.new(cand.x, snap_ground_near_player(cand.x, cand.z, player.pos.y), cand.z)
end

local function compute_vanguard_spot()
    local f = player.rot * Vector3f.new(0, 0, 1)
    local r = player.rot * Vector3f.new(1, 0, 0)
    local p = player.pos + f * cfg.lead_distance + r * 1.35
    local p_chest = Vector3f.new(player.pos.x, player.pos.y + 1.0, player.pos.z)
    if wall_ray(p_chest, Vector3f.new(p.x, player.pos.y + 1.0, p.z)) ~= nil then
        p = player.pos - f * 1.45 + r * 1.15
        if wall_ray(p_chest, Vector3f.new(p.x, player.pos.y + 1.0, p.z)) ~= nil then
            p = player.pos - f * 1.3
        end
    end
    return clamp_walkable_from_player(p)
end

local function compute_follow_spot()
    local f = player.rot * Vector3f.new(0, 0, 1)
    local p_yaw = math.atan(f.x, f.z)
    -- Only recompute follow spot when player moves > 0.75 m or turns body > 35 deg (prevents orbiting around player)
    if grace.follow_spot and grace.follow_anchor then
        local ad = grace.follow_anchor - player.pos
        local ad2 = ad.x * ad.x + ad.z * ad.z
        if ad2 < 0.56 and math.abs(wrap_angle(p_yaw - grace.follow_yaw)) < 0.60 then
            return Vector3f.new(grace.follow_spot.x, player.pos.y, grace.follow_spot.z)
        end
    end
    local r = player.rot * Vector3f.new(1, 0, 0)
    local p_chest = Vector3f.new(player.pos.x, player.pos.y + 1.0, player.pos.z)
    local chosen = Vector3f.new(player.pos.x - f.x * 1.15, player.pos.y, player.pos.z - f.z * 1.15)
    for _, cand in ipairs({
        player.pos - f * 1.50 + r * 1.10,
        player.pos - f * 1.50 - r * 1.10,
        player.pos - f * 1.40,
    }) do
        if wall_ray(p_chest, Vector3f.new(cand.x, player.pos.y + 1.0, cand.z)) == nil then
            chosen = Vector3f.new(cand.x, player.pos.y, cand.z)
            break
        end
    end
    grace.follow_anchor = Vector3f.new(player.pos.x, player.pos.y, player.pos.z)
    grace.follow_yaw = p_yaw
    grace.follow_spot = Vector3f.new(chosen.x, chosen.y, chosen.z)
    return chosen
end

-------------------------------------------------------------------------------------------------
-- 2-Layer Handgun + Melee + Damage Animation Controller
-------------------------------------------------------------------------------------------------
local function init_motion_layers()
    if grace.mot == nil or grace.mot_ready then return end
    if grace.mot_wait > 0 then
        grace.mot_wait = grace.mot_wait - 1
        return
    end
    local ok = pcall(function()
        grace.mot:call("setLayerCount", 3)
        for idx = 0, 2 do
            local lyr = grace.mot:call("getLayer", idx)
            if lyr == nil then
                local tl = sdk.create_instance("via.motion.TreeLayer", true)
                if tl then
                    tl:add_ref()
                    pcall(tl.call, tl, ".ctor")
                    grace.mot:call("setLayer", idx, tl)
                    lyr = grace.mot:call("getLayer", idx)
                end
            end
            if idx == 0 then
                grace.layer0 = lyr
            elseif idx == 1 then
                grace.layer1 = lyr
            else
                grace.layer2 = lyr
            end
        end
        if grace.layer0 and grace.layer1 and grace.layer2 then
            pcall(grace.mot.call, grace.mot, "set_TargetBankType", BT_HANDGUN)
            pcall(grace.layer0.call, grace.layer0, "set_LocalBankType", BT_HANDGUN)
            pcall(grace.layer0.call, grace.layer0, "set_JointMaskID", 0)
            pcall(grace.layer0.call, grace.layer0, "set_WrapMode", 2)

            pcall(grace.layer1.call, grace.layer1, "set_LocalBankType", BT_HANDGUN)
            pcall(grace.layer1.call, grace.layer1, "set_JointMaskID", MASK_UPPER_BODY)
            pcall(grace.layer1.call, grace.layer1, "set_BlendMode", 0)
            pcall(grace.layer1.call, grace.layer1, "set_BlendRate", 0.0)
            pcall(grace.layer1.call, grace.layer1, "set_WrapMode", 2)

            -- Layer 2 holds additive recoil overlay (1100_Shoot is AddBlend=1) layered on top of Hold_Loop
            pcall(grace.layer2.call, grace.layer2, "set_LocalBankType", BT_HANDGUN)
            pcall(grace.layer2.call, grace.layer2, "set_JointMaskID", MASK_UPPER_BODY)
            pcall(grace.layer2.call, grace.layer2, "set_BlendMode", 1)
            pcall(grace.layer2.call, grace.layer2, "set_BlendRate", 0.0)
            pcall(grace.layer2.call, grace.layer2, "set_WrapMode", 0)

            grace.mot_ready = true
            reset_anim_tracking()
        end
    end)
    if not ok then grace.mot = nil end
end

local function set_layer0_motion(bank_type, bank_id, mot_id, wrap_mode, blend_frames, speed, t_now, force)
    if not cfg.use_motion or not grace.mot_ready or grace.layer0 == nil then return end
    local key = string.format("%d:%d:%d", bank_type, bank_id, mot_id)
    local spd = speed or 1.0
    if grace.l0_key == key then
        if math.abs(spd - grace.l0_speed) > 0.05 then
            grace.l0_speed = spd
            pcall(grace.layer0.call, grace.layer0, "set_Speed", spd)
        end
        return
    end
    if not force and t_now and (t_now - grace.l0_switch_at) < 0.18 then
        return
    end
    grace.l0_key = key
    grace.l0_switch_at = t_now or 0
    grace.l0_speed = spd
    pcall(function()
        grace.layer0:call("set_LocalBankType", bank_type)
        grace.layer0:call("set_WrapMode", wrap_mode or 2)
        grace.layer0:call("set_Speed", spd)
        grace.layer0:call(
            "changeMotion(System.UInt32, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve)",
            bank_id, mot_id, 0.0, blend_frames or 12.0, 1, 0)
    end)
end

local function set_layer1_motion(bank_type, bank_id, mot_id, wrap_mode, blend_frames, speed, force)
    if not cfg.use_motion or not grace.mot_ready or grace.layer1 == nil then return end
    local key = string.format("%d:%d:%d", bank_type, bank_id, mot_id)
    if not force and grace.l1_key == key then return end
    grace.l1_key = key
    pcall(function()
        grace.layer1:call("set_LocalBankType", bank_type)
        grace.layer1:call("set_JointMaskID", MASK_UPPER_BODY)
        grace.layer1:call("set_WrapMode", wrap_mode or 2)
        grace.layer1:call("set_Speed", speed or 1.0)
        grace.layer1:call(
            "changeMotion(System.UInt32, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve)",
            bank_id, mot_id, 0.0, blend_frames or 8.0, 1, 0)
    end)
end

local function pick_locomotion_motion(is_aiming)
    if not grace.moving then
        return grace.target_hp > 0 and MOT_HG_COMBAT_IDLE or MOT_HG_IDLE_CAUTION
    end
    local vx, vz = grace.vel.x, grace.vel.z
    local speed_sq = vx * vx + vz * vz
    if speed_sq < 0.02 then
        return grace.target_hp > 0 and MOT_HG_COMBAT_IDLE or MOT_HG_IDLE_CAUTION
    end
    -- Outside combat aiming, use stair animations on inclines/stairs or clean walk/run forward while body yaws smoothly
    if not is_aiming then
        if grace.on_stairs ~= 0 and grace.profile_key == "grace" then
            if grace.running then
                return grace.on_stairs > 0 and X.stair_up or X.stair_dn
            end
            return X.stair_walk
        end
        return grace.running and MOT_HG_RUN_F or MOT_HG_WALK_F
    end

    local inv = 1.0 / math.sqrt(speed_sq)
    local nx, nz = vx * inv, vz * inv
    local fx, fz = math.sin(grace.yaw), math.cos(grace.yaw)
    local rx, rz = fz, -fx
    local fwd_dot = nx * fx + nz * fz
    local right_dot = nx * rx + nz * rz

    if grace.running then
        if fwd_dot < -0.45 then
            return right_dot >= 0 and MOT_HG_RUN_RB or MOT_HG_RUN_LB
        elseif math.abs(right_dot) > math.abs(fwd_dot) * 1.45 and fwd_dot < 0.45 then
            return right_dot > 0 and MOT_HG_RUN_R or MOT_HG_RUN_L
        end
        return MOT_HG_RUN_F
    else
        if fwd_dot >= 0.42 then
            return MOT_HG_WALK_F
        elseif fwd_dot < -0.55 then
            return MOT_HG_WALK_B
        elseif math.abs(right_dot) > math.abs(fwd_dot) * 1.25 then
            return right_dot > 0 and MOT_HG_WALK_R or MOT_HG_WALK_L
        end
        return fwd_dot >= 0 and MOT_HG_WALK_F or MOT_HG_WALK_B
    end
end

local function update_upper_layer(t_now, dt, want_aim)
    if not cfg.use_motion or not grace.mot_ready or grace.layer1 == nil then return end

    if grace.grab_state == "melee_upper" then
        grace.l1_blend = math.min(1.0, grace.l1_blend + dt * 14.0)
        grace.l2_blend = 0.0
        pcall(grace.layer1.call, grace.layer1, "set_BlendRate", grace.l1_blend)
        if grace.layer2 then pcall(grace.layer2.call, grace.layer2, "set_BlendRate", 0.0) end
        return
    end

    if grace.grab_state ~= "none" then
        grace.l1_blend = math.max(0.0, grace.l1_blend - dt * 14.0)
        grace.l2_blend = 0.0
        pcall(grace.layer1.call, grace.layer1, "set_BlendRate", grace.l1_blend)
        if grace.layer2 then pcall(grace.layer2.call, grace.layer2, "set_BlendRate", 0.0) end
        grace.l1_mode = "off"
        return
    end

    if grace.l1_mode == "reload" then
        grace.l1_blend = math.min(1.0, grace.l1_blend + dt * 9.0)
        grace.l2_blend = math.max(0.0, grace.l2_blend - dt * 12.0)
        if grace.sms then pcall(grace.sms.call, grace.sms, "set_Enabled", false) end
        set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_RELOAD, 0, 8.0, 1.55, false)
        if t_now >= grace.reload_until then
            if grace.weapon_sc then
                if X.snd_stop then pcall(X.snd_stop.call, X.snd_stop, grace.weapon_sc, SND_RELOAD_CLICK, nil, 0) end
                pcall(grace.weapon_sc.call, grace.weapon_sc, "stopAll")
            end
            if grace.sms then pcall(grace.sms.call, grace.sms, "set_Enabled", true) end
            grace.shots_in_clip = 0
            grace.l1_mode = want_aim and "hold" or "off"
        end
    elseif grace.l1_mode == "shoot" then
        -- Keep Layer 1 firmly in Hold_Loop so arms stay aimed while Layer 2 plays additive 1100_Shoot recoil
        grace.l1_blend = 1.0
        set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_HOLD_LOOP, 2, 4.0, 1.0, false)
        grace.l2_blend = (t_now < grace.l2_timer) and 1.0 or math.max(0.0, grace.l2_blend - dt * 10.0)
        if t_now >= grace.l1_timer then
            local w_choice = get_weapon_choice(grace.profile)
            local eff_clip = (w_choice and w_choice.clip) or cfg.clip_size
            if grace.shots_in_clip >= eff_clip then
                grace.l1_mode = "reload"
                grace.reload_until = t_now + 2.35
                if grace.sms then pcall(grace.sms.call, grace.sms, "set_Enabled", false) end
                if cfg.sound_fx and M_SND_AT and grace.weapon_sc and grace.pos then
                    -- Use one-shot weapon handling click (SND_AIM_END) instead of looping SND_RELOAD_CLICK
                    pcall(M_SND_AT.call, M_SND_AT, grace.weapon_sc, SND_AIM_END,
                        grace.pos + Vector3f.new(0, 1.35, 0), nil, 0xFFFFFFFF, 1, nil, nil, nil, nil)
                end
            else
                grace.l1_mode = want_aim and "hold" or "off"
            end
        end
    elseif want_aim then
        grace.l1_blend = math.min(1.0, grace.l1_blend + dt * 10.0)
        grace.l2_blend = math.max(0.0, grace.l2_blend - dt * 10.0)
        if grace.l1_mode == "off" then
            grace.l1_mode = "hold_start"
            grace.l1_timer = t_now + 0.35
            set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_HOLD_START, 0, 6.0, 1.25, true)
            if cfg.sound_fx and M_SND_AT and grace.weapon_sc and grace.pos then
                pcall(M_SND_AT.call, M_SND_AT, grace.weapon_sc, SND_AIM_START,
                    grace.pos + Vector3f.new(0, 1.35, 0), nil, 0xFFFFFFFF, 1, nil, nil, nil, nil)
            end
        elseif grace.l1_mode == "hold_start" then
            if t_now >= grace.l1_timer then
                grace.l1_mode = "hold"
                set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_HOLD_LOOP, 2, 6.0, 1.0, false)
            end
        else
            grace.l1_mode = "hold"
            set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_HOLD_LOOP, 2, 8.0, 1.0, false)
        end
    else
        if grace.l1_mode ~= "off" then
            grace.l1_mode = "off"
            set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_HOLD_END, 0, 10.0, 1.4, false)
            if cfg.sound_fx and M_SND_AT and grace.weapon_sc and grace.pos then
                pcall(M_SND_AT.call, M_SND_AT, grace.weapon_sc, SND_AIM_END,
                    grace.pos + Vector3f.new(0, 1.35, 0), nil, 0xFFFFFFFF, 1, nil, nil, nil, nil)
            end
        end
        grace.l1_blend = math.max(0.0, grace.l1_blend - dt * 5.0)
        grace.l2_blend = math.max(0.0, grace.l2_blend - dt * 10.0)
    end

    pcall(grace.layer1.call, grace.layer1, "set_BlendRate", grace.l1_blend)
    if grace.layer2 then pcall(grace.layer2.call, grace.layer2, "set_BlendRate", grace.l2_blend) end
end

local function spawn_step()
    if grace.state ~= "loading" then return end
    for _, l in ipairs(grace.loads) do
        if not l.pf:call("get_Ready") then
            if now() - grace.t0 < 15 then return end
            l.skip = true
        end
    end
    local spawn_pos = compute_vanguard_spot()
    local root = M_GO_CREATE:call(nil, "grace_partner_lmd_root")
    if root == nil then
        grace.state = "failed"
        return
    end
    grace.root = root:add_ref()
    local ds = root:call("createComponent(System.Type)", TYPE_DUMMYSKEL)
    ds:call("set_SkeletonResourceHandle", grace.skel)
    if grace.jmap and grace.motbank then
        local ok_m, mot = pcall(root.call, root, "createComponent(System.Type)", TYPE_MOTION)
        if ok_m and mot then
            pcall(mot.call, mot, "set_JointMap", grace.jmap)
            pcall(mot.call, mot, "set_MotionBankAsset", grace.motbank)
            pcall(mot.call, mot, "set_RootMotion", 0)
            pcall(mot.call, mot, "setupMotionBank")
            grace.mot = mot
            grace.mot_wait = 2
        end
    end
    local rtr = root:call("get_Transform")
    rtr:call("set_Position", spawn_pos)
    rtr:call("set_Rotation", player.rot)
    for _, l in ipairs(grace.loads) do
        if not l.skip then
            local go = l.pf:call("instantiate(via.vec3)", spawn_pos)
            if go then
                go = go:add_ref()
                local t = go:call("get_Transform")
                t:call("setParent(via.Transform, System.Boolean)", rtr, false)
                t:call("set_LocalPosition", Vector3f.new(0, 0, 0))
                t:call("set_LocalRotation", Quaternion.new(1, 0, 0, 0))
                local gn = go:call("get_Name") or ""
                if (l.slot == "10" or gn:find("_10_")) and grace.face_mot == nil then
                    local fmot = go:call("getComponent(System.Type)", TYPE_MOTION)
                    if fmot then
                        pcall(fmot.call, fmot, "setLayerCount", 3)
                        for fi = 0, 2 do
                            local ok_fl, flyr = pcall(fmot.call, fmot, "getLayer", fi)
                            if ok_fl and flyr then pcall(flyr.call, flyr, "set_BlendMode", 1) end
                        end
                        grace.face_mot = fmot:add_ref()
                    end
                end
                grace.parts[#grace.parts + 1] = go
            end
        end
    end
    grace.loads = {}
    pcall(bind_strands)
    pcall(bind_cloth_and_physics)
    grace.joints, grace.rest_rot = {}, {}
    for _, j in ipairs(elements(rtr:call("get_Joints"))) do
        local jn = j:call("get_Name")
        grace.joints[jn] = j
        grace.rest_rot[jn] = j:call("get_LocalRotation")
    end
    if TYPE_SOUND and player.sc then
        local ok_sc, gsc = pcall(root.call, root, "createComponent(System.Type)", TYPE_SOUND)
        if ok_sc and gsc then
            if clone_sound_userdata_to_sc(gsc, player.sc) then
                grace.sc = gsc:add_ref()
            end
        end
    end
    if TYPE_SMS and grace.sc and grace.mot then
        local ok_sms, gsms = pcall(root.call, root, "createComponent(System.Type)", TYPE_SMS)
        if ok_sms and gsms then
            pcall(gsms.call, gsms, "awake")
            pcall(gsms.call, gsms, "start")
            grace.sms = gsms:add_ref()
        end
    end
    if TYPE_CC then
        local ok_cc, gcc = pcall(root.call, root, "createComponent(System.Type)", TYPE_CC)
        if ok_cc and gcc then
            local pcc = player.go and player.go:call("getComponent(System.Type)", TYPE_CC)
            if pcc then
                pcall(gcc.call, gcc, "set_FilterResource", pcc:call("get_FilterResource"))
                pcall(gcc.call, gcc, "set_FilterInfo", pcc:call("get_FilterInfo"))
            end
            pcall(gcc.call, gcc, "set_Radius", 0.36)
            pcall(gcc.call, gcc, "set_Height", 1.75)
            pcall(gcc.call, gcc, "set_Enabled", true)
            pcall(gcc.call, gcc, "warp")
            grace.cc = gcc:add_ref()
        end
    end
    attach_weapons()
    if cfg.use_navmesh and TYPE_NAVSURF then
        local ns = root:call("getComponent(System.Type)", TYPE_NAVSURF) or root:call("createComponent(System.Type)", TYPE_NAVSURF)
        if ns then
            ns = ns:add_ref()
            pcall(ns.call, ns, "set_MapName", "")
            pcall(ns.call, ns, "set_AgentRad", 0.3)
            pcall(ns.call, ns, "set_AgentHeight", 2.0)
            pcall(ns.call, ns, "set_Enabled", true)
            pcall(ns.call, ns, "start")
            grace.nav_surf = ns
        end
    end
    grace.pos = spawn_pos
    grace.vel = Vector3f.new(0, 0, 0)
    grace.yaw = math.atan((player.rot * Vector3f.new(0, 0, 1)).x, (player.rot * Vector3f.new(0, 0, 1)).z)
    grace.strand_reset = 3
    grace.last_tick = now()
    grace.state = "ready"
    grace.ammo_reserve = cfg.partner_ammo_max
    grace.ammo_empty_said = false
    log_msg("%s spawned (%d parts, motion=%s) in %s (LMD=%s)",
        grace.profile.label, #grace.parts, tostring(grace.mot ~= nil), player.chapter, tostring(player.is_lmd))
end

-------------------------------------------------------------------------------------------------
-- Effects (muzzle flash & gunshot sound)
-------------------------------------------------------------------------------------------------
local function trigger_muzzle_flash(t_now)
    if grace.state ~= "ready" or not grace.visible then return end
    local at = grace.joints["R_Wep"] and grace.joints["R_Wep"]:call("get_Position")
        or (grace.pos + Vector3f.new(0, 1.35, 0))
    at = at + Vector3f.new(math.sin(grace.yaw) * 0.22, 0.08, math.cos(grace.yaw) * 0.22)
    if grace.muzzle == nil then
        local pf = load_prefab(LIGHT_RIG_PFB)
        if pf == nil or not pf:call("get_Ready") then return end
        local go = pf:call("instantiate(via.vec3)", at)
        if go == nil then return end
        local rig = { go = go:add_ref(), spot = go:call("getComponent(System.Type)", TYPE_SPOTLIGHT) }
        local c = go:call("get_Transform"):call("get_Child")
        while c do
            local cgo = c:call("get_GameObject")
            local n = cgo and cgo:call("get_Name") or ""
            if n == "PointLight" then rig.point = cgo:call("getComponent(System.Type)", TYPE_POINTLIGHT) end
            if n == "LightShaft" then rig.shaft = cgo:call("getComponent(System.Type)", TYPE_LIGHTSHAFT) end
            if n == "LensFlare" then rig.flare = cgo:call("getComponent(System.Type)", TYPE_LENSFLARE) end
            c = c:call("get_Next")
        end
        if rig.spot then rig.spot:call("set_Enabled", false) end
        if rig.shaft then pcall(rig.shaft.call, rig.shaft, "set_Enabled", false) end
        if rig.flare then pcall(rig.flare.call, rig.flare, "set_Enabled", false) end
        if rig.point then
            rig.point:call("set_Color", Vector3f.new(1.0, 0.72, 0.38))
            rig.point:call("set_ShadowEnable", false)
        end
        grace.muzzle = rig
    end
    local scale = math.max(0.0, math.min(1.0, cfg.muzzle_flash_scale or 0.12))
    if grace.muzzle.point and scale > 0.01 then
        grace.muzzle.point:call("set_Radius", 1.1 + scale * 1.6)
        grace.muzzle.point:call("set_Intensity", 2200.0 * scale)
        grace.muzzle.go:call("get_Transform"):call("set_Position", at)
        grace.muzzle.point:call("set_Enabled", true)
        grace.flash_until = t_now + 0.035
    end
end

local function trigger_weapon_sound(id, use_melee)
    if not cfg.sound_fx or M_SND_AT == nil or grace.pos == nil then return end
    local sc = use_melee and grace.melee_sc or grace.weapon_sc
    if sc == nil then return end
    local at = grace.joints["R_Wep"] and grace.joints["R_Wep"]:call("get_Position")
        or (grace.pos + Vector3f.new(0, 1.35, 0))
    pcall(M_SND_AT.call, M_SND_AT, sc, id, at, nil, 0xFFFFFFFF, 1, nil, nil, nil, nil)
end

local function trigger_shot_sound()
    trigger_weapon_sound(SND_PISTOL_SHOT, false)
    if grace.profile_key == "grace" then
        trigger_weapon_sound(SND_PISTOL_SHOT_GRACE, false)
    end
end

local function trigger_body_sound(id, allow_voice)
    if not cfg.sound_fx or grace.root == nil then return end
    -- Play gender-matched voice lines only when player's loaded bank matches partner character; footsteps/foley always play
    if allow_voice then
        local player_is_leon = (player.kind == "cp_A000")
        local same_char = (player_is_leon and grace.profile_key == "leon") or (not player_is_leon and grace.profile_key == "grace")
        if not same_char then return end
    end
    local sc = grace.sc or player.sc
    if sc == nil then return end
    -- Started with the partner's own root as the source object, the way the game starts the player's: the container
    -- finds the foot joint on the partner's skeleton and picks the floor material itself. (Before v4.3.1 footsteps went
    -- through triggerMaterial(id, pos, 0) first: material 0 is "no surface", heard as a constant thin 'tsk'.)
    if M_SND_FULL then
        pcall(M_SND_FULL.call, M_SND_FULL, sc, id, grace.root, nil, 0xFFFFFFFF, false, 0, 1, nil, nil, nil, nil)
    elseif M_SND_AT and grace.pos then
        pcall(M_SND_AT.call, M_SND_AT, sc, id, grace.pos, nil, 0xFFFFFFFF, 1, nil, nil, nil, nil)
    end
end

function A.trigger_footstep(id)
    if not cfg.footstep_sounds or not grace.visible then return end
    trigger_body_sound(id, false)
end

local PARTNER_LINES = {
    heal      = { "Here, patch yourself up!", "Hold still, this will help.", "Take this, you're hurt!" },
    heal_fine = { "You look fine to me!", "Save it, you're okay." },
    ammo      = { "Here, ammo!", "Catch, you'll need these.", "Rounds on the floor, grab them!" },
    no_ammo   = { "I'm out of ammo!", "No more rounds, knife only!" },
    rescue    = { "Hang on!", "Get off them!" },
    ["goto"]  = { "Moving there!", "On my way to that spot!" },
    guard     = { "I'll guard this area.", "Watching this spot!" },
    revived   = { "Thanks, I owe you one.", "I'm okay, let's go." },
    follow    = { "Right behind you!", "Sure, on my way!", "Got it, staying close!" },
    hold      = { "Got it, holding here!", "Sure, I'll cover this spot!", "Staying put!" },
    attack    = { "On it! Taking them down!", "Sure! Focusing targets!", "Leaving none standing!" },
    hold_fire = { "Copy, holding fire!", "Weapons down, staying stealthy." },
    free_fire = { "Weapons free! Ready!", "Sure, engaging threats!" },
    nice      = { "Nice!", "Great shot!", "Thanks!" },
    kill      = { "Got one!", "Threat neutralized!", "Watch out!" },
}

local function speak_partner_line(category, t_now, force)
    local t = t_now or now()
    if not force and t < grace.voice_until then return end
    local pool = PARTNER_LINES[category]
    if not pool or #pool == 0 then return end
    local idx = 1 + (math.floor(t * 13) % #pool)
    local who = grace.profile and grace.profile.label or "Grace"
    grace.voice_text = string.format("%s: \"%s\"", who, pool[idx])
    grace.voice_until = t + 2.4
    grace.face_mouth_until = math.max(grace.face_mouth_until, t + 0.75)
    -- Play matched native voice line when same character's voice bank is loaded, or tactile radio/handling cue otherwise
    local player_is_leon = (player.kind == "cp_A000")
    local same_char = (player_is_leon and grace.profile_key == "leon") or (not player_is_leon and grace.profile_key == "grace")
    if same_char then
        trigger_body_sound(SND_EFFORT_IDS[1 + (idx % #SND_EFFORT_IDS)], true)
    elseif cfg.sound_fx and M_SND_AT and grace.weapon_sc and grace.pos and force then
        pcall(M_SND_AT.call, M_SND_AT, grace.weapon_sc, SND_AIM_START,
            grace.pos + Vector3f.new(0, 1.35, 0), nil, 0xFFFFFFFF, 1, nil, nil, nil, nil)
    end
end

local function set_face_layer(lyr_idx, bank, mot, wrap_mode, blend_frames, blend_rate, cache_field)
    if grace.face_mot == nil then return end
    local key = string.format("%d:%d", bank, mot)
    local lyr = grace.face_mot:call("getLayer", lyr_idx)
    if lyr == nil then return end
    if grace[cache_field] ~= key then
        grace[cache_field] = key
        pcall(function()
            lyr:call("set_WrapMode", wrap_mode)
            -- Facial rigs in RE Engine use additive delta motions over the rest pose; Overwrite (0) collapses skin bones to the head origin.
            lyr:call("set_BlendMode", 1)
            lyr:call(
                "changeMotion(System.UInt32, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve)",
                bank, mot, 0.0, blend_frames, 1, 0)
        end)
    end
    pcall(lyr.call, lyr, "set_BlendRate", blend_rate)
end

local function update_facial_animation(t_now, want_aim, enemies)
    if not cfg.use_motion or grace.face_mot == nil then return end
    local bank, mot, wm = 0, 0, 2
    if grace.dead then
        bank, mot, wm = 4, 0, 0
    elseif grace.grab_state == "struggle" or grace.grab_state == "cancel" then
        bank, mot, wm = 3, 0, 2
    elseif grace.grab_state == "flinch" or t_now < grace.face_hurt_until then
        bank, mot, wm = 2, 20, 0
    elseif grace.grab_state == "melee" or grace.grab_state == "melee_upper" or t_now < grace.face_atk_until then
        bank, mot, wm = 5, 0, 0
    elseif not cfg.invincible and grace.hp < cfg.max_hp * 0.40 then
        bank, mot, wm = 0, 120, 2
    elseif want_aim or (enemies and enemies[1] and enemies[1].alerted) then
        bank, mot, wm = 0, (grace.running and 110 or 100), 2
    elseif grace.running then
        bank, mot, wm = 0, 10, 2
    end
    set_face_layer(0, bank, mot, wm, 8.0, 1.0, "face_l0_key")

    -- Layer 1: mouth tension / vocal exertion during damage, melee, or burst fire
    local mouth_open = (t_now < grace.face_mouth_until) or grace.grab_state == "struggle" or (t_now < grace.face_hurt_until)
    set_face_layer(1, 1, mouth_open and 21 or 10, 2, 4.0, mouth_open and 0.65 or 0.0, "face_l1_key")

    -- Layer 2: natural eye blinking every 3.2 - 4.6 s (squeeze shut during damage/grab)
    if grace.dead or t_now < grace.face_hurt_until then
        set_face_layer(2, 6, 20, 2, 4.0, 1.0, "face_l2_key")
    else
        if t_now >= grace.face_blink_at then
            grace.face_blink_end = t_now + 0.14
            grace.face_blink_at = t_now + 3.0 + ((math.floor(t_now * 17) % 16) * 0.1)
        end
        local blink = (t_now < grace.face_blink_end)
        set_face_layer(2, 6, blink and 10 or 0, 2, 2.0, blink and 1.0 or 0.0, "face_l2_key")
    end
end

-------------------------------------------------------------------------------------------------
-- Bone-based enemy aim, barrier LOS, stealth/stagger, Survivor/Bodyguard, melee & HP system
-------------------------------------------------------------------------------------------------
local AIM_CHEST_NAMES = { "Spine_2", "Spine_1", "Spine_0", "Spine", "spine_2", "spine_1" }
local AIM_HEAD_NAMES = { "Head_0", "Head", "head", "Neck" }
local AIM_HIP_NAMES = { "Hip", "COG", "hip", "pelvis" }

local function get_enemy_joints(go)
    local addr = go:get_address()
    local cached = grace.enemy_joints[addr]
    if cached ~= nil then return cached end
    local res = { chest = nil, head = nil, hip = nil }
    local ok, tr = pcall(go.call, go, "get_Transform")
    if ok and tr then
        local by_name = {}
        for _, j in ipairs(elements(tr:call("get_Joints"))) do
            local jn = j:call("get_Name")
            if jn then by_name[jn] = j end
        end
        for _, n in ipairs(AIM_CHEST_NAMES) do if by_name[n] then res.chest = by_name[n]; break end end
        for _, n in ipairs(AIM_HEAD_NAMES) do if by_name[n] then res.head = by_name[n]; break end end
        for _, n in ipairs(AIM_HIP_NAMES) do if by_name[n] then res.hip = by_name[n]; break end end
    end
    if grace.enemy_joints_n > 96 then
        grace.enemy_joints = {}
        grace.enemy_joints_n = 0
    end
    grace.enemy_joints[addr] = res
    grace.enemy_joints_n = grace.enemy_joints_n + 1
    return res
end

local function has_line_of_sight(from_pt, target_pt, enemy_addr)
    if not cfg.los_check then return true end
    -- cast_ray hits ONLY solid Layer 1 & Layer 8 world/door geometry (skipping player/enemy capsules & Layer 6 triggers)
    local hit, norm = cast_ray(from_pt, target_pt, true)
    if hit == nil then return true end
    local total_d = (target_pt - from_pt):length()
    local hit_d = (hit - from_pt):length()
    if hit_d >= total_d - 0.35 then
        return true
    end
    return false
end

local function analyze_enemy_aim(ego, epos, kind, eye_from, prefer_head)
    local addr = ego:get_address()
    local js = get_enemy_joints(ego)
    local cp = js.chest and js.chest:call("get_Position")
    local hp = js.head and js.head:call("get_Position")
    local gp = js.hip and js.hip:call("get_Position")
    local low_kind = (kind == "cp_C750" or kind == "cp_B050")
    local down = (not low_kind) and cp ~= nil and (cp.y - epos.y) < 0.72
    local fallback = Vector3f.new(epos.x, epos.y + (low_kind and 0.45 or (down and 0.35 or 1.25)), epos.z)
    local order = (cfg.ai_personality == 2 or prefer_head) and { hp, cp, gp, fallback } or { cp, hp, gp, fallback }
    if eye_from == nil then
        for _, pt in ipairs(order) do
            if pt then return pt, down, true end
        end
        return fallback, down, true
    end
    for _, pt in ipairs(order) do
        if pt and has_line_of_sight(eye_from, pt, addr) then
            return pt, down, true
        end
    end
    return cp or hp or gp or fallback, down, false
end

-------------------------------------------------------------------------------------------------
-- The player grabbed: the game's grapple controller starts every grab with the list of GameObjects in it
-- (GrappleFsmController.requestGrapple / startGrapple). A grab that includes the player is kept here; the enemy in
-- it becomes the partner's first target, and a melee hit or two shots on it end the grab (forceEndGrapple, run
-- inside the game's GUI update like the other game-state changes).
-------------------------------------------------------------------------------------------------
A.player_grab = nil -- { ctl, enemies = { [GameObject address] = true }, since, hits, end_req }
do
    local t_grapple = sdk.find_type_definition("app.GrappleFsmController")
    if t_grapple then
        local function grapple_hook(args)
            if player.go_addr == 0 then return end
            local ok, list = pcall(function() return sdk.to_managed_object(args[3]):get_elements() end)
            if not ok or list == nil then return end
            local mine, others = false, {}
            for _, g in ipairs(list) do
                local a = g:get_address()
                if a == player.go_addr then mine = true else others[a] = true end
            end
            if mine then
                A.player_grab = { ctl = sdk.to_managed_object(args[2]), enemies = others, since = now(), hits = 0, end_req = false }
                crumb("player grabbed")
            end
        end
        for _, m in ipairs(t_grapple:get_methods()) do
            local n = m:get_name()
            if n == "requestGrapple" or n == "startGrapple" then pcall(sdk.hook, m, grapple_hook, nil) end
        end
    end
end

function A.update_player_grab(t_now)
    local g = A.player_grab
    if g == nil then return end
    if t_now - g.since > 0.4 then
        local ok, playing = pcall(g.ctl.call, g.ctl, "get_IsPlaying")
        if not ok or playing ~= true or t_now - g.since > 20 then A.player_grab = nil end
    end
end

-- inside the GUI update: a melee hit or two shots on the grabber free the player
function A.note_hit_on_grabber(addr, is_melee)
    local g = A.player_grab
    if g == nil or not cfg.rescue_player or not g.enemies[addr] or g.end_req then return end
    g.hits = g.hits + (is_melee and 2 or 1)
    if g.hits >= 2 then
        g.end_req = true
        pcall(g.ctl.call, g.ctl, "forceEndGrapple(System.Boolean)", false)
        grace.rescues = grace.rescues + 1
        crumb("partner freed the player from a grab")
    end
end

local function collect_nearby_enemies(t_now, force_scan)
    if player.cm == nil or grace.pos == nil then return {} end
    if not force_scan and (t_now - grace.enemies_scan_at) < 0.14 then
        local cached = grace.enemies_cache
        local alive = {}
        for idx, e in ipairs(cached) do
            if e.ctx and not e.ctx:call("get_IsDead") then
                local cur = e.hp and e.hp:call("get_CurrentHitPoint") or 0
                if cur > 0 then
                    e.cur = cur
                    if idx <= 2 then
                        e.pos = e.go:call("get_Transform"):call("get_Position")
                        local dg = e.pos - grace.pos
                        e.dist = math.sqrt(dg.x * dg.x + dg.z * dg.z)
                        e.aim_pos = analyze_enemy_aim(e.go, e.pos, e.kind, nil)
                    end
                    alive[#alive + 1] = e
                end
            end
        end
        return alive
    end
    grace.enemies_scan_at = t_now

    local list = player.cm:call("get_EnemyContextList")
    if list == nil then
        grace.enemies_cache = {}
        return {}
    end
    local eye_from = Vector3f.new(grace.pos.x, grace.pos.y + 1.38, grace.pos.z)
    local cam_pos, cam_dir = player.cam_pos, player.cam_dir
    local best_cam_addr, best_cam_score = 0, 999.0
    local found = {}
    local n = list:call("get_Count") or 0
    local max_r2 = cfg.engage_range * cfg.engage_range
    for i = 0, n - 1 do
        local ctx = list:call("get_Item", i)
        if ctx and ctx:call("get_IsSpawn") and not ctx:call("get_IsDead") then
            local ego = ctx:call("get_GameObject")
            local hp = ctx:call("get_HitPoint")
            local cur = hp and hp:call("get_CurrentHitPoint") or 0
            if ego and hp and cur > 0 and ego:call("get_UpdateSelf") then
                local epos = ego:call("get_Transform"):call("get_Position")
                local dg = epos - grace.pos
                local d2 = dg.x * dg.x + dg.z * dg.z
                if math.abs(dg.y) < 4.5 and d2 < max_r2 then
                    local addr = ego:get_address()
                    local kind = grace.enemy_kinds[addr]
                    if kind == nil then
                        local ok_k, ks = pcall(function() return ctx:call("get_KindID"):call("ToString") end)
                        kind = ok_k and ks or "enemy"
                        if grace.enemy_kinds_n > 128 then
                            grace.enemy_kinds = {}
                            grace.enemy_max_hp = {}
                            grace.enemy_kinds_n = 0
                        end
                        grace.enemy_kinds[addr] = kind
                        grace.enemy_kinds_n = grace.enemy_kinds_n + 1
                    end
                    local upd = ctx:call("get_CharacterUpdaterBase")
                    local td = upd and upd:call("get_ThinkDriver")
                    local ok_rr, r_ratio = pcall(hp.call, hp, "get_ReactionHPRatio")
                    local stag_exp = grace.recent_stagger[addr]
                    local staggered = (ok_rr and type(r_ratio) == "number" and r_ratio <= 0.15)
                        or (stag_exp ~= nil and t_now < stag_exp)
                    local alerted = true
                    if cfg.stealth_assist and not player.is_lmd and td then
                        local ok_f, finding = pcall(td.call, td, "isFinding")
                        if ok_f and not finding then
                            local td_addr = td:get_address()
                            local agg_exp = grace.recent_aggro[td_addr]
                            alerted = (agg_exp ~= nil and t_now < agg_exp) or (not player.crouched and math.sqrt(d2) < 4.2)
                        end
                    end
                    local dp = player.pos and (epos - player.pos):length() or 99.0
                    local dg_len = math.sqrt(d2)
                    local score = math.min(dg_len, dp * 0.85)
                    if dp < 1.8 then score = 0.0 end
                    -- the current target keeps a bonus for a moment: no flicking between two similar enemies
                    if addr == grace.last_target_addr and t_now < grace.last_target_until then score = score * 0.7 - 0.8 end
                    if grace.focus_addr == addr then score = -10.0 end
                    local grabbing = cfg.rescue_player and A.player_grab ~= nil and A.player_grab.enemies[addr] == true
                    if grabbing then
                        score = -20.0
                        alerted = true
                    end
                    local max_hp = grace.enemy_max_hp[addr]
                    if max_hp == nil then
                        local okm, mh = pcall(hp.call, hp, "get_CurrentMaximumHitPoint")
                        max_hp = (okm and type(mh) == "number") and mh or cur
                        grace.enemy_max_hp[addr] = max_hp
                    end
                    found[#found + 1] = {
                        ctx = ctx,
                        go = ego,
                        addr = addr,
                        td = td,
                        td_addr = td and td:get_address() or 0,
                        hp = hp,
                        cur = cur,
                        pos = epos,
                        aim_pos = epos,
                        down = false,
                        has_los = false,
                        dist = dg_len,
                        dist_player = dp,
                        kind = kind,
                        staggered = staggered,
                        alerted = alerted,
                        score = score,
                        grabbing = grabbing,
                        strong = cfg.strong_tactics and max_hp >= cfg.strong_hp,
                    }
                end
            end
        end
    end
    table.sort(found, function(a, b) return a.score < b.score end)

    -- Compute bone positions & raycast LOS ONLY for top 3 closest threats (massive FPS gain)
    for idx = 1, math.min(#found, 3) do
        local e = found[idx]
        local aim_pos, is_down, has_los = analyze_enemy_aim(e.go, e.pos, e.kind, eye_from, e.strong)
        e.aim_pos = aim_pos
        e.down = is_down
        e.has_los = has_los
        if is_down then e.score = e.score + 4.5 end
        if cam_pos and cam_dir and e.dist_player < 25.0 then
            local vc = aim_pos - cam_pos
            local clen = vc:length()
            if clen > 0.5 then
                local dot = (vc.x * cam_dir.x + vc.y * cam_dir.y + vc.z * cam_dir.z) / clen
                if dot > 0.94 then
                    local cscore = (1.0 - dot) * 40.0 + clen * 0.12
                    if cscore < best_cam_score then
                        best_cam_score = cscore
                        best_cam_addr = e.addr
                    end
                end
            end
        end
    end
    player.aim_enemy_addr = best_cam_addr
    if player.aim_enemy_addr ~= 0 then
        for idx = 1, math.min(#found, 3) do
            local e = found[idx]
            if e.addr == player.aim_enemy_addr and e.addr ~= grace.focus_addr then
                e.score = e.score * 0.55
            end
        end
        table.sort(found, function(a, b) return a.score < b.score end)
    end
    grace.enemies_cache = found
    return found
end

local function find_shoot_target(enemies, t_now)
    if cfg.partner_ammo == 2 and grace.ammo_reserve <= 0 then
        if not grace.ammo_empty_said then
            grace.ammo_empty_said = true
            speak_partner_line("no_ammo", t_now, true)
        end
        return nil
    end
    local first = enemies[1]
    if first and first.grabbing and first.has_los then return first end
    if grace.order_fire == 2 then return nil end
    local survivor = (cfg.ai_personality == 2)
    for _, e in ipairs(enemies) do
        local allow = e.alerted and e.has_los
        if allow and survivor then
            local danger = e.dist_player < 2.5 or e.dist < 2.2
            if not danger and e.down and e.dist > 5.0 then
                allow = false
            elseif not danger and e.dist > 11.0 then
                allow = false
            end
        end
        if allow then
            if e.addr == grace.focus_addr then return e end
            if grace.focus_addr == 0 or not enemies[1] then return e end
        end
    end
    -- Fallback if focus target wasn't in LOS
    if grace.focus_addr ~= 0 then
        for _, e in ipairs(enemies) do
            if e.alerted and e.has_los and not (survivor and e.down and e.dist > 5.0 and e.dist_player >= 2.5) then
                return e
            end
        end
    end
    if grace.focus_addr ~= 0 and t_now > 0 then
        grace.focus_addr = 0
    end
    return nil
end

local function flush_pending_damage()
    local q = grace.pending_damage
    if q == nil or #q == 0 then return end
    grace.pending_damage = {}
    if M_ADD_HP == nil then return end
    local t_now = now()
    for _, item in ipairs(q) do
        local ok_alive, alive = pcall(function()
            return item.ctx and item.hp and item.ctx:call("get_IsSpawn") and not item.ctx:call("get_IsDead")
        end)
        if ok_alive and alive then
            local ok_cur, cur = pcall(item.hp.call, item.hp, "get_CurrentHitPoint")
            if ok_cur and type(cur) == "number" and cur > 0 then
                A.note_hit_on_grabber(item.addr, item.melee)
                local lethal = cur <= item.dmg
                pcall(M_ADD_HP.call, M_ADD_HP, item.hp, item.dmg, false, lethal)
                local ok_dead, is_dead = pcall(item.ctx.call, item.ctx, "get_IsDead")
                if ok_dead and is_dead then
                    grace.kills = grace.kills + 1
                    speak_partner_line("kill", t_now)
                elseif M_ADD_RHP and item.rhp and item.rhp > 0 then
                    pcall(M_ADD_RHP.call, M_ADD_RHP, item.hp, item.rhp, false, false)
                    local ok_rr, r_ratio = pcall(item.hp.call, item.hp, "get_ReactionHPRatio")
                    if ok_rr and type(r_ratio) == "number" and r_ratio <= 0.25 and item.addr and item.addr ~= 0 then
                        grace.recent_stagger[item.addr] = t_now + 2.5
                    end
                end
            end
        end
    end
end

local function shoot_enemy(target, t_now)
    if M_ADD_HP == nil then return end
    grace.pending_damage[#grace.pending_damage + 1] = {
        ctx = target.ctx,
        hp = target.hp,
        addr = target.addr,
        dmg = cfg.shot_damage,
        rhp = cfg.reaction_damage,
    }
    grace.last_shot = t_now
    grace.recoil = 1.0
    grace.shots_fired = grace.shots_fired + 1
    grace.shots_in_clip = grace.shots_in_clip + 1
    if cfg.partner_ammo == 2 then grace.ammo_reserve = math.max(0, grace.ammo_reserve - 1) end
    if target.td_addr ~= 0 then grace.recent_aggro[target.td_addr] = t_now + 8.0 end

    set_active_weapon_visual(false)
    grace.l1_mode = "shoot"
    grace.l1_timer = t_now + 0.34
    set_layer1_motion(BT_HANDGUN, BANK_HG_UPPER, MOT_HGU_HOLD_LOOP, 2, 4.0, 1.0, false)
    if cfg.use_motion and grace.mot_ready and grace.layer2 then
        grace.l2_blend = 1.0
        grace.l2_timer = t_now + 0.26
        pcall(function()
            grace.layer2:call("set_LocalBankType", BT_HANDGUN)
            grace.layer2:call("set_JointMaskID", MASK_UPPER_BODY)
            grace.layer2:call("set_BlendMode", 1)
            grace.layer2:call("set_BlendRate", 1.0)
            grace.layer2:call("set_WrapMode", 0)
            grace.layer2:call("set_Speed", 1.35)
            grace.layer2:call(
                "changeMotion(System.UInt32, System.UInt32, System.Single, System.Single, via.motion.InterpolationMode, via.motion.InterpolationCurve)",
                BANK_HG_UPPER, MOT_HGU_SHOOT, 0.0, 2.0, 1, 0)
        end)
    end

    trigger_muzzle_flash(t_now)
    trigger_shot_sound()
end

local function execute_melee_attack(target, use_finisher, t_now)
    if M_ADD_HP == nil then return false end
    local prof = grace.profile
    local td = target.pos - grace.pos
    grace.yaw = math.atan(td.x, td.z)
    grace.vel = Vector3f.new(0, 0, 0)
    grace.moving = false
    grace.running = false
    grace.target_id = string.format("%s (%s)", target.kind, use_finisher and "MELEE FINISH" or "MELEE")
    grace.target_hp = target.cur

    local dmg = use_finisher and math.floor(cfg.melee_damage * 1.35) or cfg.melee_damage
    local rhp = 380
    local is_contextual = use_finisher or (grace.profile_key == "grace" and (grace.melee_hits % 2 == 0))
    local melee_kind = "MELEE"
    if grace.profile_key == "grace" and is_contextual then
        local style = (grace.melee_hits % 3)
        if style == 0 then
            melee_kind = "MELEE SHOVE"
            rhp = 560
        elseif style == 1 then
            melee_kind = "MELEE KICK"
            dmg = math.floor(cfg.melee_damage * 1.35)
            rhp = 640
        else
            melee_kind = "LOW KICK"
            dmg = math.floor(cfg.melee_damage * 1.25)
            rhp = 520
        end
    elseif use_finisher then
        melee_kind = "MELEE FINISH"
    end
    grace.target_id = string.format("%s (%s)", target.kind, melee_kind)
    grace.pending_damage[#grace.pending_damage + 1] = {
        ctx = target.ctx,
        hp = target.hp,
        addr = target.addr,
        dmg = dmg,
        rhp = rhp,
        melee = true,
    }
    grace.melee_hits = grace.melee_hits + 1
    if target.td_addr ~= 0 then grace.recent_aggro[target.td_addr] = t_now + 8.0 end

    -- Alternate between contextual Shove / Kick (unarmed Layer 0 Attack motions) and Knife/Hatchet slashes (Layer 1)
    grace.face_atk_until = t_now + 0.75
    grace.face_mouth_until = t_now + 0.45
    trigger_body_sound(SND_EFFORT_IDS[1 + (grace.melee_hits % #SND_EFFORT_IDS)], true)
    if prof.key == "grace" and is_contextual then
        set_active_weapon_visual(false)
        local c_style = ((grace.melee_hits - 1) % 3)
        local cmot = (c_style == 0) and X.atk_pushf or ((c_style == 1) and X.atk_kickf or X.atk_lowk)
        grace.grab_state = "melee"
        grace.grab_phase_until = t_now + ((c_style == 1) and 0.92 or 0.74)
        grace.melee_anim = { bt = 0, b = X.bank_atk, id = cmot, spd = 1.45 }
        set_layer0_motion(0, X.bank_atk, cmot, 0, 4.0, 1.45, t_now, true)
    else
        set_active_weapon_visual(true)
        trigger_weapon_sound(prof.key == "grace" and SND_KNIFE_SLASH or SND_AXE_SLASH, true)
        local mot_id = use_finisher and prof.melee_finish or prof.melee_slash
        if use_finisher and prof.key == "leon" and (grace.melee_hits % 2 == 0) then
            mot_id = prof.melee_push
        end
        grace.grab_state = "melee_upper"
        grace.grab_phase_until = t_now + (use_finisher and 0.95 or 0.78)
        grace.l1_blend = math.max(grace.l1_blend, 0.40)
        set_layer1_motion(prof.melee_bt, prof.melee_b, mot_id, 0, 4.0, 1.55, true)
    end
    grace.melee_cooldown_until = t_now + 2.2
    return true
end

-- Redirect nearby enemy ThinkDriver targets toward partner without fragile vtable hooks
local active_aggro_enemies = {}

-- Enemy attention: { radius around the partner, how much nearer than the player she must be }
A.AGGRO_LEVELS = { { 3.5, 0.8 }, { 5.0, 1.0 }, { 6.5, 1.15 }, { 9.0, 1.6 } }
A.AGGRO_LABELS = { "Off", "Less", "Normal", "More", "Most" }

local function redirect_think_target(td, t_now)
    if not cfg.enabled or cfg.aggro_level <= 0 or grace.state ~= "ready" or grace.dead or not grace.visible then return end
    if grace.root == nil or grace.pos == nil or player.pos == nil or td == nil then return end
    local epos = td:call("get_Position")
    if epos == nil then return end
    local dg = (epos - grace.pos):length()
    if dg > 22.0 then return end
    local dp = (epos - player.pos):length()
    local exp = grace.recent_aggro[td:get_address()]
    local provoked = exp ~= nil and t_now < exp
    local lv = A.AGGRO_LEVELS[math.max(1, math.min(4, cfg.aggro_level))]
    if provoked or (dg < lv[1] and dg < dp * lv[2]) then
        local tb = td:call("get_TargetBlackboardUnit")
        if tb then
            local mt = tb:call("get_MainTarget")
            local at = tb:call("get_ActiveTarget")
            if mt then pcall(mt.call, mt, "setTargetObject", grace.root, NULLABLE_V3, NULLABLE_QUAT) end
            if at then pcall(at.call, at, "setTargetObject", grace.root, NULLABLE_V3, NULLABLE_QUAT) end
        end
    end
end

local function refresh_enemy_aggro(t_now)
    if not cfg.enabled or cfg.aggro_level <= 0 or grace.state ~= "ready" or grace.dead then return end
    if (t_now - grace.aggro_at) < 0.25 then return end
    grace.aggro_at = t_now
    for _, td in ipairs(active_aggro_enemies) do
        pcall(redirect_think_target, td, t_now)
    end
end

local function revive_grace()
    grace.hp = cfg.max_hp
    grace.dead = false
    set_active_weapon_visual(false)
    if grace.grab_state == "dead" then
        grace.grab_state = "none"
        grace.grab_cooldown_until = now() + 2.0
        grace.l1_mode = "off"
    end
end

local function apply_grace_damage(amount, t_now)
    if cfg.invincible or grace.dead or amount <= 0 then return false end
    grace.hp = math.max(0, grace.hp - amount)
    grace.face_hurt_until = t_now + 0.85
    grace.face_mouth_until = t_now + 0.60
    trigger_body_sound(SND_PAIN_IDS[1 + (math.floor(t_now * 10) % #SND_PAIN_IDS)], true)
    if grace.hp <= 0 then
        grace.hp = 0
        grace.dead = true
        grace.grab_state = "dead"
        grace.grab_phase_until = t_now + 0.55
        grace.grab_enemy = nil
        grace.vel = Vector3f.new(0, 0, 0)
        grace.moving = false
        grace.running = false
        grace.target_id = "DOWN (0 HP)"
        grace.target_hp = 0
        grace.down_since = t_now
        grace.revive_t = 0
        crumb("partner down")
        set_active_weapon_visual(false)
        set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_BLOW_START, 0, 4.0, 1.2)
        return true
    end
    return false
end

local function update_grab_and_melee(enemies, t_now, dt)
    for addr, exp in pairs(grace.recent_aggro) do
        if t_now > exp then grace.recent_aggro[addr] = nil end
    end
    for addr, exp in pairs(grace.recent_stagger) do
        if t_now > exp then grace.recent_stagger[addr] = nil end
    end

    if grace.dead or grace.grab_state == "dead" then
        if cfg.invincible then
            revive_grace()
            return false
        end
        if t_now < grace.grab_phase_until then
            set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_BLOW_START, 0, 4.0, 1.2)
        else
            set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_BLOW_LOOP, 2, 10.0, 0.25)
        end
        return true
    end

    if grace.grab_state == "melee" or grace.grab_state == "melee_upper" then
        if grace.grab_state == "melee" then
            local ma = grace.melee_anim
            if ma then
                set_layer0_motion(ma.bt, ma.b, ma.id, 0, 4.0, ma.spd or 1.45, t_now, false)
            end
        else
            local stepped = false
            local tgt = enemies[1]
            if tgt and (grace.grab_phase_until - t_now) > 0.30 then
                local td = tgt.pos - grace.pos
                local d_xz = math.sqrt(td.x * td.x + td.z * td.z)
                grace.yaw = lerp_angle(grace.yaw, math.atan(td.x, td.z), math.min(1.0, dt * 14.0))
                if d_xz > 1.05 and d_xz < 2.6 then
                    local nx, nz = td.x / d_xz, td.z / d_xz
                    if wall_ray(Vector3f.new(grace.pos.x, grace.pos.y + 0.9, grace.pos.z),
                            Vector3f.new(grace.pos.x + nx * 0.65, grace.pos.y + 0.9, grace.pos.z + nz * 0.65)) == nil then
                        local lunge_spd = 2.0
                        grace.pos = Vector3f.new(grace.pos.x + nx * lunge_spd * dt, grace.pos.y, grace.pos.z + nz * lunge_spd * dt)
                        set_layer0_motion(BT_HANDGUN, BANK_HG_MOVE, MOT_HG_WALK_F, 2, 6.0, 1.25, t_now, true)
                        stepped = true
                    end
                end
            end
            if not stepped then
                set_layer0_motion(BT_HANDGUN, BANK_HG_MOVE, MOT_HG_COMBAT_IDLE, 2, 6.0, 1.0, t_now, false)
            end
        end
        if t_now >= grace.grab_phase_until then
            grace.grab_state = "none"
            set_active_weapon_visual(false)
            grace.l1_mode = "off"
        end
        return true
    elseif grace.grab_state == "struggle" then
        set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, grace.profile.dmg_grab, 2, 6.0, 1.1)
        local ge = grace.grab_enemy
        if ge and not ge.ctx:call("get_IsDead") then
            local gp_now = ge.go:call("get_Transform"):call("get_Position")
            local to_e = gp_now - grace.pos
            local hd = math.sqrt(to_e.x * to_e.x + to_e.z * to_e.z)
            if hd > 0.05 then
                grace.yaw = lerp_angle(grace.yaw, math.atan(to_e.x, to_e.z), math.min(1.0, dt * 12.0))
                local hold_pos = Vector3f.new(grace.pos.x + (to_e.x / hd) * 0.88, gp_now.y, grace.pos.z + (to_e.z / hd) * 0.88)
                pcall(ge.go:call("get_Transform").call, ge.go:call("get_Transform"), "set_Position", hold_pos)
            end
        end
        if t_now >= grace.grab_phase_until then
            if apply_grace_damage(95, t_now) then return true end
            grace.grab_state = "cancel"
            grace.grab_phase_until = t_now + 1.05
            set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_GRAPPLE_CANCEL, 0, 5.0, 1.35)
            if ge and not ge.ctx:call("get_IsDead") and M_ADD_RHP then
                pcall(M_ADD_RHP.call, M_ADD_RHP, ge.hp, 260, false, false)
            end
            grace.grabs_survived = grace.grabs_survived + 1
        end
        return true
    elseif grace.grab_state == "cancel" then
        set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_GRAPPLE_CANCEL, 0, 5.0, 1.35)
        if t_now >= grace.grab_phase_until then
            grace.grab_state = "none"
            grace.grab_enemy = nil
            grace.grab_cooldown_until = t_now + 7.5
            grace.l1_mode = "off"
        end
        return true
    elseif grace.grab_state == "flinch" then
        set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_MED_F, 0, 4.0, 1.3)
        if t_now >= grace.grab_phase_until then
            grace.grab_state = "none"
            grace.grab_cooldown_until = t_now + 3.5
            grace.l1_mode = "off"
        end
        return true
    end

    if #enemies == 0 then return false end

    -- Ranged enemy hits when invincibility is OFF (cp_C600 armed enemies)
    if not cfg.invincible and t_now - grace.last_ranged_hit >= 1.9 then
        local eye_from = Vector3f.new(grace.pos.x, grace.pos.y + 1.38, grace.pos.z)
        for _, e in ipairs(enemies) do
            if e.kind == "cp_C600" and e.dist > 2.2 and e.dist < 16.0 and has_line_of_sight(eye_from, e.aim_pos, e.addr) then
                grace.last_ranged_hit = t_now
                if apply_grace_damage(65, t_now) then return true end
                grace.grab_state = "flinch"
                grace.grab_phase_until = t_now + 0.35
                set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_HEAD_F, 0, 4.0, 1.4)
                return true
            end
        end
    end

    -- Priority 1: Partner melee / stagger finisher against close, staggered, or Survivor-downed enemies (only in direct LOS!)
    local closest = enemies[1]
    if cfg.combat_enabled and cfg.melee_enabled and closest.grabbing and closest.dist < 2.1 and t_now >= grace.melee_cooldown_until then
        return execute_melee_attack(closest, true, t_now)
    end
    if cfg.combat_enabled and cfg.melee_enabled and grace.order_fire ~= 2 and closest.alerted and closest.has_los and t_now >= grace.melee_cooldown_until then
        if (closest.staggered or (cfg.ai_personality == 2 and closest.down)) and closest.dist < 2.35 then
            return execute_melee_attack(closest, true, t_now)
        elseif closest.dist < 1.85 and not (closest.strong and not closest.down)
                and (t_now >= grace.grab_cooldown_until or closest.dist < 1.45) then
            return execute_melee_attack(closest, false, t_now)
        end
    end

    -- Priority 2: Zombie grabs/hits partner ONLY when standing, not staggered, facing partner directly (prevents "invisible hit / random stumble")
    if cfg.zombies_can_grab and closest.has_los and not closest.down and not closest.staggered
            and closest.dist < 1.25 and t_now >= grace.grab_cooldown_until then
        local z_rot = closest.go and closest.go:call("get_Transform"):call("get_Rotation")
        local z_fwd = z_rot and (z_rot * Vector3f.new(0, 0, 1))
        local to_g = grace.pos - closest.pos
        local to_g_l = math.max(0.1, math.sqrt(to_g.x * to_g.x + to_g.z * to_g.z))
        local facing_partner = z_fwd and (((z_fwd.x * to_g.x + z_fwd.z * to_g.z) / to_g_l) > 0.45) or false
        if facing_partner then
            if closest.kind:find("cp_B00") then
                if apply_grace_damage(85, t_now) then return true end
                set_active_weapon_visual(false)
                grace.grab_state = "struggle"
                grace.grab_phase_until = t_now + 1.25
                grace.grab_enemy = closest
                grace.vel = Vector3f.new(0, 0, 0)
                grace.moving = false
                grace.running = false
                set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, grace.profile.dmg_grab, 2, 6.0, 1.1)
            else
                if apply_grace_damage(140, t_now) then return true end
                set_active_weapon_visual(false)
                grace.grab_state = "flinch"
                grace.grab_phase_until = t_now + 0.65
                grace.grabs_survived = grace.grabs_survived + 1
                set_layer0_motion(BT_DAMAGE, BANK_DAMAGE, MOT_DMG_MED_F, 0, 4.0, 1.3)
            end
            return true
        end
    end
    return false
end

-------------------------------------------------------------------------------------------------
-- Navigation Mesh (via.navigation.NavigationSurface), Trail Breadcrumbs, Line-of-Fire & Tactical AI
-------------------------------------------------------------------------------------------------
local function is_step_blocked(px, py, pz, nx, nz, reach)
    -- Solid torso/head/shoulder rays first; low shin obstacles allow climbable stairs/steps (<= 0.52m)
    local sx, sz = -nz * 0.22, nx * 0.22
    for _, h in ipairs({ 0.72, 1.25 }) do
        local orig = Vector3f.new(px, py + h, pz)
        local dest = Vector3f.new(px + nx * reach, py + h, pz + nz * reach)
        local hit, norm = wall_ray(orig, dest)
        if hit then return hit, norm end
    end
    for _, side in ipairs({ -1, 1 }) do
        local orig = Vector3f.new(px + sx * side, py + 0.72, pz + sz * side)
        local dest = Vector3f.new(px + sx * side + nx * reach, py + 0.72, pz + sz * side + nz * reach)
        local hit, norm = wall_ray(orig, dest)
        if hit then return hit, norm end
    end
    local shin_orig = Vector3f.new(px, py + 0.34, pz)
    local shin_dest = Vector3f.new(px + nx * reach, py + 0.34, pz + nz * reach)
    local hit_low, norm_low = wall_ray(shin_orig, shin_dest)
    if hit_low then
        local probe_d = math.min(reach, 0.58)
        local step_y, step_ok = snap_ground(px + nx * probe_d, pz + nz * probe_d, py)
        -- Walkable stairs/ramps/curbs (vertical riser <= 0.52m) are traversable, not walls
        if step_ok and step_y >= py - 0.12 and step_y <= py + 0.52 then
            return nil, nil
        end
        return hit_low, norm_low
    end
    return nil, nil
end

local function apply_actor_separation(enemies)
    if grace.pos == nil or grace.grab_state == "struggle" then return end
    local function push_away(ax, ay, az, min_r)
        if math.abs(ay - grace.pos.y) > 1.35 then return end
        local dx, dz = grace.pos.x - ax, grace.pos.z - az
        local d2 = dx * dx + dz * dz
        if d2 < min_r * min_r then
            local d = math.sqrt(d2)
            local ux, uz
            if d > 0.02 then
                ux, uz = dx / d, dz / d
            else
                local r = grace.yaw + 1.57
                ux, uz = math.sin(r), math.cos(r)
            end
            local push = min_r - d
            local cand_x = grace.pos.x + ux * push
            local cand_z = grace.pos.z + uz * push
            local orig = Vector3f.new(grace.pos.x, grace.pos.y + 0.72, grace.pos.z)
            local dest = Vector3f.new(cand_x, grace.pos.y + 0.72, cand_z)
            if wall_ray(orig, dest) == nil then
                local gy, gok = snap_ground(cand_x, cand_z, grace.pos.y)
                grace.pos = Vector3f.new(cand_x, gok and gy or grace.pos.y, cand_z)
            else
                -- Slide tangentially if pinned against a wall so player isn't blocked in doorways
                local tx, tz = -uz, ux
                for _, sgn in ipairs({ 1, -1 }) do
                    local lx, lz = grace.pos.x + tx * sgn * push, grace.pos.z + tz * sgn * push
                    if wall_ray(orig, Vector3f.new(lx, grace.pos.y + 0.72, lz)) == nil then
                        local gy, gok = snap_ground(lx, lz, grace.pos.y)
                        grace.pos = Vector3f.new(lx, gok and gy or grace.pos.y, lz)
                        break
                    end
                end
            end
        end
    end
    if player.pos then
        push_away(player.pos.x, player.pos.y, player.pos.z, 0.74)
    end
    if enemies then
        for i = 1, math.min(#enemies, 4) do
            local e = enemies[i]
            if e and e.pos and e.dist < 1.2 then
                push_away(e.pos.x, e.pos.y, e.pos.z, 0.62)
            end
        end
    end
end

local function steer_around_obstacles(desired_dir, t_now)
    if grace.pos == nil then return desired_dir end
    local len = math.sqrt(desired_dir.x * desired_dir.x + desired_dir.z * desired_dir.z)
    if len < 0.001 then return Vector3f.new(0, 0, 0) end
    local fx, fz = desired_dir.x / len, desired_dir.z / len
    if grace.steer_vec and t_now and (t_now - grace.steer_at) < 0.22 then
        if (grace.steer_vec.fx * fx + grace.steer_vec.fz * fz) > 0.85 then
            return Vector3f.new(grace.steer_vec.dx, 0, grace.steer_vec.dz)
        end
    end
    local reach = grace.running and 1.05 or 0.85
    local rx, rz = fx, fz
    if is_step_blocked(grace.pos.x, grace.pos.y, grace.pos.z, fx, fz, reach) then
        local pref = grace.steer_sign or 1
        for _, mag in ipairs({ 0.55, 1.05, 1.55 }) do
            local chosen = false
            for _, sgn in ipairs({ pref, -pref }) do
                local ang = mag * sgn
                local c, s = math.cos(ang), math.sin(ang)
                local dx, dz = fx * c - fz * s, fx * s + fz * c
                if not is_step_blocked(grace.pos.x, grace.pos.y, grace.pos.z, dx, dz, reach) then
                    rx, rz = dx, dz
                    grace.steer_sign = sgn
                    chosen = true
                    break
                end
            end
            if chosen then break end
        end
    else
        grace.steer_sign = nil
    end
    grace.steer_vec = { fx = fx, fz = fz, dx = rx, dz = rz }
    grace.steer_at = t_now or now()
    return Vector3f.new(rx, 0, rz)
end

local function nav_query_next(goal, t_now, enemies)
    if not cfg.use_navmesh or grace.pos == nil or goal == nil then
        grace.nav_active = false
        return nil
    end
    local dx_g, dz_g = goal.x - grace.pos.x, goal.z - grace.pos.z
    if (dx_g * dx_g + dz_g * dz_g) < 3.2 and math.abs(goal.y - grace.pos.y) < 0.9 then
        grace.nav_active = false
        return nil
    end
    -- Direct unobstructed corridor to goal needs no NavMesh detour
    local eye_from = Vector3f.new(grace.pos.x, grace.pos.y + 1.10, grace.pos.z)
    if (dx_g * dx_g + dz_g * dz_g) < 36.0 and math.abs(goal.y - grace.pos.y) < 0.85
            and wall_ray(eye_from, Vector3f.new(goal.x, goal.y + 1.10, goal.z)) == nil then
        grace.nav_active = false
        return nil
    end
    local path = grace.nav_path
    local need_replan = path == nil or grace.nav_idx > #path or grace.stuck_timer > 0.75
    if not need_replan and grace.nav_goal then
        local gdx, gdy, gdz = goal.x - grace.nav_goal.x, goal.y - grace.nav_goal.y, goal.z - grace.nav_goal.z
        if (gdx * gdx + gdz * gdz) > 4.0 or math.abs(gdy) > 1.0 then
            need_replan = true
        elseif (t_now - grace.nav_at) > 2.2 then
            need_replan = true
        end
    end
    if need_replan then
        grace.nav_at = t_now
        grace.nav_goal = Vector3f.new(goal.x, goal.y, goal.z)
        grace.nav_path = nil
        grace.nav_idx = 1
        local ns = grace.nav_surf
        local rep = grace.nav_rep
        if rep == nil then
            local r = sdk.create_instance("via.navigation.PathQueryReport", true)
            if r then rep = r:add_ref_permanent(); grace.nav_rep = rep end
        end
        local function try_surf(surf)
            if surf == nil or rep == nil then return false end
            local ok = pcall(surf.call, surf, "queryPathSync(via.vec3, via.vec3, via.navigation.PathQueryReport)", grace.pos, goal, rep)
            return ok and rep:call("get_Exist") == true
        end
        local ok_nav = try_surf(ns)
        if not ok_nav and enemies and enemies[1] and enemies[1].go then
            local ens = enemies[1].go:call("getComponent(System.Type)", TYPE_NAVSURF)
            if ens and try_surf(ens) then ok_nav = true end
        end
        if ok_nav then
            local ok_pi, pi = pcall(rep.call, rep, "get_PathInfo")
            local lc = ok_pi and pi and pi:call("getLinkCount") or 0
            if lc > 0 then
                local pts = {}
                for i = 0, math.min(lc - 1, 64) do
                    local lk = pi:call("getLink", i)
                    local nd = lk and lk:call("queryToNode")
                    local pt = nd and nd:call("get_Pos")
                    if pt then
                        local d_self2 = (pt.x - grace.pos.x)^2 + (pt.z - grace.pos.z)^2
                        local last = pts[#pts]
                        if d_self2 > 0.85 and (last == nil or ((pt.x - last.x)^2 + (pt.z - last.z)^2) > 0.45) then
                            pts[#pts + 1] = Vector3f.new(pt.x, pt.y, pt.z)
                        end
                    end
                end
                pts[#pts + 1] = goal
                if #pts > 0 then
                    grace.nav_path = pts
                    grace.nav_idx = 1
                end
            end
        end
        path = grace.nav_path
    end
    if path == nil or #path == 0 then
        grace.nav_active = false
        return nil
    end
    while grace.nav_idx < #path do
        local cur = path[grace.nav_idx]
        local nxt = path[grace.nav_idx + 1]
        local cd2 = (cur.x - grace.pos.x)^2 + (cur.z - grace.pos.z)^2
        local cdy = math.abs(cur.y - grace.pos.y)
        local nd2 = (nxt.x - grace.pos.x)^2 + (nxt.z - grace.pos.z)^2
        local cn2 = (nxt.x - cur.x)^2 + (nxt.z - cur.z)^2
        if (cd2 < 1.10 and cdy < 1.2) or nd2 < cn2 then
            grace.nav_idx = grace.nav_idx + 1
        else
            break
        end
    end
    -- String-pull forward to the furthest directly visible waypoint (eliminates zigzag doorways)
    local best_idx = grace.nav_idx
    local max_look = math.min(#path, grace.nav_idx + 5)
    for k = max_look, grace.nav_idx + 1, -1 do
        local wp = path[k]
        if math.abs(wp.y - grace.pos.y) < 0.95
                and wall_ray(eye_from, Vector3f.new(wp.x, wp.y + 1.10, wp.z)) == nil then
            best_idx = k
            break
        end
    end
    grace.nav_idx = best_idx
    grace.nav_active = true
    return path[grace.nav_idx]
end

local function trail_next_point(from_pos)
    if not cfg.use_trail or player.trail == nil or #player.trail == 0 then return nil end
    local t = player.trail
    local near_i, near_d2 = nil, 1e9
    for i, p in ipairs(t) do
        local dx, dz = p.x - from_pos.x, p.z - from_pos.z
        local d2 = dx * dx + dz * dz
        if d2 < near_d2 then near_i, near_d2 = i, d2 end
    end
    if near_i and near_d2 < 16.0 then
        for _ = 1, near_i - 1 do table.remove(t, 1) end
        while #t > 1 do
            local dx, dz = t[1].x - from_pos.x, t[1].z - from_pos.z
            if (dx * dx + dz * dz) < 0.64 then table.remove(t, 1) else break end
        end
        if t[1] then return Vector3f.new(t[1].x, t[1].y, t[1].z) end
    end
    return nil
end

local function compute_dodge_from_player()
    if not cfg.dodge_player_fire or not player.aiming or player.cam_pos == nil or player.cam_dir == nil or grace.pos == nil then
        return nil
    end
    local qx = grace.pos.x - player.cam_pos.x
    local qy = (grace.pos.y + 1.15) - player.cam_pos.y
    local qz = grace.pos.z - player.cam_pos.z
    local dx, dy, dz = player.cam_dir.x, player.cam_dir.y, player.cam_dir.z
    local along = qx * dx + qy * dy + qz * dz
    if along < 0.8 or along > 22.0 then return nil end
    local px, py, pz = qx - dx * along, qy - dy * along, qz - dz * along
    local perp2 = px * px + py * py + pz * pz
    if perp2 >= 0.56 then return nil end
    local sx, sz = dz, -dx
    local sl = math.sqrt(sx * sx + sz * sz)
    if sl < 0.01 then return nil end
    sx, sz = sx / sl, sz / sl
    if sx * px + sz * pz < 0 then sx, sz = -sx, -sz end
    return Vector3f.new(grace.pos.x + sx * 1.65, grace.pos.y, grace.pos.z + sz * 1.65), true
end

local function is_player_in_line_of_fire(target_pt)
    if not cfg.dodge_player_fire or player.pos == nil or grace.pos == nil or target_pt == nil then
        return false, nil
    end
    local ex, ey, ez = grace.pos.x, grace.pos.y + 1.38, grace.pos.z
    local dx, dy, dz = target_pt.x - ex, target_pt.y - ey, target_pt.z - ez
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 0.4 then return false, nil end
    dx, dy, dz = dx / len, dy / len, dz / len
    local lx, ly, lz = player.pos.x - ex, (player.pos.y + 1.0) - ey, player.pos.z - ez
    local along = lx * dx + ly * dy + lz * dz
    if along <= 0.1 or along >= len then return false, nil end
    local px, py, pz = lx - dx * along, ly - dy * along, lz - dz * along
    if (px * px + py * py + pz * pz) >= 0.46 then return false, nil end
    local side = (dx * lz - dz * lx) > 0 and -1 or 1
    local sx, sz = -dz * side, dx * side
    local sl = math.sqrt(sx * sx + sz * sz)
    if sl < 0.01 then return true, nil end
    return true, Vector3f.new(grace.pos.x + (sx / sl) * 1.65, grace.pos.y, grace.pos.z + (sz / sl) * 1.65)
end

local function pick_goal_point(enemies, t_now)
    local f_pl = player.rot * Vector3f.new(0, 0, 1)
    local r_pl = player.rot * Vector3f.new(1, 0, 0)
    local dist_to_pl = (grace.pos - player.pos):length()

    -- Player grabbed: get to the enemy holding them (melee range) whatever the order
    local grabber = enemies[1]
    if grabber and grabber.grabbing and cfg.combat_enabled then
        local gx, gz = grabber.pos.x - grace.pos.x, grabber.pos.z - grace.pos.z
        local gd = math.max(0.1, math.sqrt(gx * gx + gz * gz))
        if gd > 1.5 then
            return Vector3f.new(grabber.pos.x - gx / gd * 1.2, grabber.pos.y, grabber.pos.z - gz / gd * 1.2), true, "rescuing you"
        end
    end

    -- Heal / ammo pending: walk up to the player (beats every order, Hold Position included)
    if (t_now < grace.heal_pending_until or t_now < grace.ammo_pending_until) and dist_to_pl > A.HEAL_RANGE * 0.6 then
        local to = grace.pos - player.pos
        local to_xz = math.max(0.1, math.sqrt(to.x * to.x + to.z * to.z))
        local spot = Vector3f.new(player.pos.x + to.x / to_xz * 1.1, player.pos.y, player.pos.z + to.z / to_xz * 1.1)
        return clamp_walkable_from_player(spot), dist_to_pl > 3.5
    end

    -- Order 2: Hold Position / Go There (stay on the spot) / Guard Area (free within 4 m of it)
    if grace.order_move == 2 and grace.hold_pos then
        local dh = (grace.hold_pos - grace.pos):length()
        local slack = (grace.hold_kind == "guard") and 4.0 or 1.4
        if dh > slack then return grace.hold_pos, dh > 5.0 end
    end

    if grace.order_move ~= 2 and dist_to_pl > cfg.leash_radius then
        return compute_vanguard_spot(), true
    end

    -- Dodge out of player's line of fire while player aims
    local dodge_spot = compute_dodge_from_player()
    if dodge_spot then return dodge_spot, false, "out of line of fire" end

    local closest = enemies[1]
    local survivor = (cfg.ai_personality == 2)
    -- In Follow mode, prioritize catching up to a moving/distant player unless a threat is actively dangerous nearby
    if grace.order_move == 1 and (player.speed > 1.35 or dist_to_pl > 5.8) then
        local close_danger = closest and closest.alerted and closest.has_los and (closest.dist < 3.6 or closest.dist_player < 3.6)
        if not close_danger then
            grace.roam_pos = nil
            return compute_follow_spot(), dist_to_pl > 4.2 or player.speed > 2.6
        end
    end

    if closest and closest.alerted and closest.dist < cfg.engage_range then
        local ex, ez = closest.pos.x, closest.pos.z
        local to_e_x, to_e_z = ex - grace.pos.x, ez - grace.pos.z
        local d = math.max(0.1, math.sqrt(to_e_x * to_e_x + to_e_z * to_e_z))
        local nx, nz = to_e_x / d, to_e_z / d

        -- Strong enemy up close and not staggered: fall back to the player's far side and keep shooting
        if closest.strong and not closest.staggered and not closest.down and d < 5.5 and grace.order_move ~= 2 then
            local px, pz = player.pos.x - ex, player.pos.z - ez
            local pl = math.max(0.1, math.sqrt(px * px + pz * pz))
            local back = Vector3f.new(player.pos.x + px / pl * 2.0, player.pos.y, player.pos.z + pz / pl * 2.0)
            return clamp_walkable_from_player(back), true, "backing off (strong enemy)"
        end

        -- Target hidden by a door frame or shelf: a short side step that clears the shot
        if not closest.has_los and d < 10.0 and grace.order_move ~= 2 then
            if grace.nolos_since == 0 then grace.nolos_since = t_now end
            if grace.peek_spot and t_now < grace.peek_until then
                return grace.peek_spot, false, "side step for a clear shot"
            end
            if t_now - grace.nolos_since > 0.8 then
                grace.nolos_since = t_now
                local tgt = closest.aim_pos or Vector3f.new(ex, closest.pos.y + 1.25, ez)
                for _, side in ipairs({ 1.3, -1.3, 2.4, -2.4 }) do
                    local sx, sz = -nz * side, nx * side
                    local len = math.abs(side)
                    if not is_step_blocked(grace.pos.x, grace.pos.y, grace.pos.z, sx / len, sz / len, len) then
                        local spot = Vector3f.new(grace.pos.x + sx, grace.pos.y, grace.pos.z + sz)
                        if has_line_of_sight(Vector3f.new(spot.x, spot.y + 1.38, spot.z), tgt, closest.addr) then
                            grace.peek_spot, grace.peek_until = spot, t_now + 1.6
                            return spot, false, "side step for a clear shot"
                        end
                    end
                end
            end
        else
            grace.nolos_since, grace.peek_spot = 0, nil
        end

        local goal
        if cfg.melee_enabled and grace.order_fire ~= 2 and closest.has_los
                and (closest.staggered or (survivor and closest.down and (not enemies[2] or enemies[2].dist > 5.5)))
                and closest.dist < 5.0 and t_now >= grace.melee_cooldown_until then
            goal = Vector3f.new(ex - nx * 1.1, grace.pos.y, ez - nz * 1.1)
        elseif grace.order_move == 2 and grace.hold_pos then
            goal = grace.hold_pos
        elseif survivor and d < 3.5 then
            goal = Vector3f.new(grace.pos.x - nx * 2.8, grace.pos.y, grace.pos.z - nz * 2.8)
        elseif not closest.has_los then
            -- Enemy is behind a wall: only push toward it on Attack Target order; otherwise stay with player
            if grace.order_move == 3 and dist_to_pl < cfg.leash_radius * 0.90 then
                goal = Vector3f.new(ex - nx * 2.5, closest.pos.y, ez - nz * 2.5)
            else
                goal = compute_follow_spot()
            end
        elseif d < 1.45 and (not cfg.melee_enabled or t_now < grace.melee_cooldown_until or t_now < grace.grab_cooldown_until) then
            -- Backstep cleanly away from melee/grabbing enemies when melee is unavailable
            goal = Vector3f.new(grace.pos.x - nx * 2.2, grace.pos.y, grace.pos.z - nz * 2.2)
        elseif (d > 8.5 or grace.order_move == 3 and d > 5.0) and dist_to_pl < cfg.leash_radius * 0.85 then
            goal = Vector3f.new(grace.pos.x + nx * 2.2, grace.pos.y, grace.pos.z + nz * 2.2)
        else
            -- Hold a steady firing stance when in clean LOS (prevents circling/wandering during firefights)
            goal = Vector3f.new(grace.pos.x, grace.pos.y, grace.pos.z)
        end
        if grace.order_move ~= 2 then
            local from_pl = goal - player.pos
            local from_pl_xz = math.sqrt(from_pl.x * from_pl.x + from_pl.z * from_pl.z)
            if from_pl_xz > cfg.leash_radius * 0.92 then
                local scale = (cfg.leash_radius * 0.92) / from_pl_xz
                goal = Vector3f.new(player.pos.x + from_pl.x * scale, grace.pos.y, player.pos.z + from_pl.z * scale)
            end
        end
        return goal, (survivor and d < 1.6) or dist_to_pl > 5.0
    end

    if grace.order_move == 2 and grace.hold_pos then
        return grace.hold_pos, false
    end

    -- Follow behind player while distant (> 3.2 m) or running fast; when player is close/looking at partner, do NOT revolve behind player's back
    if cfg.no_orbit then
        local to_g = grace.pos - player.pos
        local to_g_xz = math.sqrt(to_g.x * to_g.x + to_g.z * to_g.z)
        local lf = player.rot * Vector3f.new(0, 0, 1)
        local looking_at_partner = to_g_xz > 0.1 and ((lf.x * to_g.x + lf.z * to_g.z) / to_g_xz) > 0.35
        if to_g_xz <= 3.3 or (looking_at_partner and to_g_xz <= 4.4) then
            return grace.pos, false
        end
        -- Walk straight toward a comfortable ~2.1 m standby distance along current corridor instead of flanking behind Leon's facing
        local dir_x = -to_g.x / math.max(0.1, to_g_xz)
        local dir_z = -to_g.z / math.max(0.1, to_g_xz)
        local direct_pt = Vector3f.new(player.pos.x - dir_x * 2.1, player.pos.y, player.pos.z - dir_z * 2.1)
        local p_chest = Vector3f.new(player.pos.x, player.pos.y + 1.0, player.pos.z)
        if wall_ray(p_chest, Vector3f.new(direct_pt.x, player.pos.y + 1.0, direct_pt.z)) == nil then
            return clamp_walkable_from_player(direct_pt), dist_to_pl > 4.8 or player.speed > 2.8
        end
        return compute_follow_spot(), dist_to_pl > 4.8 or player.speed > 2.8
    end

    if player.speed > 0.55 or dist_to_pl > 2.8 then
        return compute_follow_spot(), dist_to_pl > 4.2 or player.speed > 2.6
    end
    return grace.pos, false
end

local function show_toast(msg, t_now)
    grace.toast_text = msg
    grace.toast_until = (t_now or now()) + 2.5
end

local function set_order_move(mode, t_now)
    grace.order_move = mode
    if mode == 1 then
        grace.focus_addr = 0
        show_toast("Partner Order: Follow", t_now)
        speak_partner_line("follow", t_now, true)
    elseif mode == 2 then
        grace.focus_addr = 0
        grace.hold_kind = "hold"
        grace.hold_pos = grace.pos and Vector3f.new(grace.pos.x, grace.pos.y, grace.pos.z) or (player.pos and Vector3f.new(player.pos.x, player.pos.y, player.pos.z))
        show_toast("Partner Order: Hold Position", t_now)
        speak_partner_line("hold", t_now, true)
    elseif mode == 3 then
        grace.focus_addr = player.aim_enemy_addr or 0
        if grace.focus_addr == 0 and grace.pos and player.cm then
            local tmp = collect_nearby_enemies(t_now or now())
            if tmp[1] then grace.focus_addr = tmp[1].addr end
        end
        show_toast(grace.focus_addr ~= 0 and "Partner Order: Attack Target" or "Partner Order: Engage Nearest", t_now)
        speak_partner_line("attack", t_now, true)
    end
end

local function toggle_hold_fire(t_now)
    grace.order_fire = (grace.order_fire == 2) and 1 or 2
    show_toast(grace.order_fire == 2 and "Partner Order: Hold Fire" or "Partner Order: Free Fire", t_now)
    speak_partner_line(grace.order_fire == 2 and "hold_fire" or "free_fire", t_now, true)
end

function A.player_hit_point()
    local pc = player.pc
    if pc == nil then return nil end
    local ok, hp = pcall(pc.call, pc, "get_HitPoint")
    if not ok or hp == nil then return nil end
    local ok_c, cur = pcall(hp.call, hp, "get_CurrentHitPoint")
    local ok_m, max = pcall(hp.call, hp, "get_CurrentMaximumHitPoint")
    if not ok_c or not ok_m or type(cur) ~= "number" or type(max) ~= "number" or max <= 0 then return nil end
    return hp, cur, max
end

function A.partner_can_heal()
    return grace.state == "ready" and grace.pos ~= nil and player.pos ~= nil and not grace.dead
        and grace.grab_state == "none" and not grace.climbing_ladder
end

-- Hands the player a heal now (partner within A.HEAL_RANGE). Returns true if HP went up.
function A.give_heal(t_now)
    local hp, cur, max = A.player_hit_point()
    if hp == nil or cur <= 0 or cur >= max then return false end
    local amount = math.min(max - cur, math.max(1, math.floor(max * cfg.heal_amount / 100)))
    local ok = pcall(hp.call, hp, A.SIG_RECOVERY, amount, nil)
    if not ok then
        show_toast("Partner: heal failed", t_now)
        return false
    end
    grace.heal_ready_at = t_now + cfg.heal_cooldown
    grace.heal_pending_until = 0
    grace.heals_given = grace.heals_given + 1
    show_toast(string.format("%s healed you (+%d HP)", grace.profile.label, amount), t_now)
    speak_partner_line("heal", t_now, true)
    return true
end

-- "Heal Me" order (manual) or the auto check (manual = false: quiet when nothing to do).
function A.request_heal(t_now, manual)
    if not cfg.heal_player then
        if manual then show_toast("Partner healing is turned off", t_now) end
        return
    end
    if not A.partner_can_heal() then
        if manual then show_toast("Partner can't heal right now", t_now) end
        return
    end
    local hp, cur, max = A.player_hit_point()
    if hp == nil or cur <= 0 then return end
    if cur >= max then
        if manual then speak_partner_line("heal_fine", t_now, true) end
        return
    end
    if t_now < grace.heal_ready_at then
        if manual then show_toast(string.format("Heal ready in %d s", math.ceil(grace.heal_ready_at - t_now)), t_now) end
        return
    end
    local d = (grace.pos - player.pos):length()
    if d <= A.HEAL_RANGE then
        A.give_heal(t_now)
    elseif manual or d <= A.HEAL_APPROACH then
        grace.heal_pending_until = t_now + 10.0
        if manual then show_toast(grace.profile.label .. " is coming to heal you", t_now) end
    end
end

-- "Reload Me": ammo for the gun in the player's hands dropped in front of them. Item creation must run inside the
-- game's GUI update (app.GuiAutoSaveFlowController.update), so the request is queued for gui_lifecycle_tick.
-- A.AMMO_ITEM is only the fallback (Grace's handgun ammo): every character's guns take their own ammo (Leon's
-- handgun it10_00_006 takes it40_00_000, tested in Chap3_10).
A.AMMO_ITEM, A.AMMO_COUNT = "it40_02_000", 15

-- The ammo item and drop size for the equipped gun: PlayerEquipment maps weapon panels to (ItemID, WeaponID);
-- the item's catalog entry lists the ammo it reloads with. A gun without ammo (knife, empty hands) falls back to
-- the first handgun-class ammo (it40_0x) among the player's guns.
function A.player_ammo_item()
    local go = player.go
    local eq = go and go:call("getComponent(System.Type)", sdk.typeof("app.PlayerEquipment"))
    if eq == nil then return A.AMMO_ITEM, A.AMMO_COUNT end
    local ok_w, wid = pcall(function() return eq:call("get_EquipWeaponID"):call("ToString") end)
    local map = eq:get_field("_AddWeaponKeyItemID")
    local cat = sdk.get_managed_singleton("app.ItemManager")
    cat = cat and cat:get_field("_ItemCatalog")
    if map == nil or cat == nil then return A.AMMO_ITEM, A.AMMO_COUNT end
    local equipped, fallback
    for _, e in ipairs(elements(map:get_field("_entries"))) do
        local v = e:get_field("value")
        local item = v and v:get_field("Item1")
        local w = v and v:get_field("Item2")
        local det = item and cat:call("getValue", item, nil)
        local rel = det and det:get_field("_ReloadableItems")
        if rel then
            for _, r in ipairs(elements(rel:get_field("_entries"))) do
                for _, info in ipairs(elements(r:get_field("value"))) do
                    local ammo = info:call("get_ItemID"):call("ToString")
                    local cap = info:call("get_Capacity") or 9
                    local count = cap <= 20 and math.min(A.AMMO_COUNT, cap * 2) or math.floor(cap / 4)
                    if ok_w and w and w:call("ToString") == wid then equipped = equipped or { ammo, count } end
                    if fallback == nil and ammo:sub(1, 6) == "it40_0" then fallback = { ammo, count } end
                end
            end
        end
    end
    local pick = equipped or fallback
    if pick then return pick[1], pick[2] end
    return A.AMMO_ITEM, A.AMMO_COUNT
end
A.SIG_GEN_ITEM = "requestGenerateItem(app.ItemAmountData, via.Position, via.Quaternion, app.ItemGenerateRequestType, System.Action`1<app.ItemContext>, System.Action`1<app.ItemCore>)"

-- a fresh stock to fill in (app.ItemAmountData can't be created from Lua): a copy of one in the inventories
function A.item_stock_copy()
    local m = sdk.get_managed_singleton("app.InventoryManager")
    local invs = m and m:get_field("_Inventories")
    local entries = invs and invs:get_field("_entries")
    for _, e in ipairs(elements(entries)) do
        local v = e:get_field("value")
        if v then
            for _, st in ipairs(elements(v:call("getPanelStates"))) do
                local a = st:call("deployAmountData")
                if a and a:get_type_definition():get_full_name() == "app.ItemStockData" then return a end
            end
        end
    end
    return nil
end

function A.drop_ammo_for_player()
    if player.pos == nil or player.rot == nil then return false end
    local a = A.item_stock_copy()
    local ok_i, ammo_item, ammo_count = pcall(A.player_ammo_item)
    if not ok_i or type(ammo_item) ~= "string" then ammo_item, ammo_count = A.AMMO_ITEM, A.AMMO_COUNT end
    local f_id = sdk.find_type_definition("app.ItemID"):get_field(ammo_item)
    local f_req = sdk.find_type_definition("app.ItemGenerateRequestType"):get_field("ReliefCh")
    local im = sdk.get_managed_singleton("app.ItemManager")
    if a == nil or f_id == nil or f_req == nil or im == nil then return false end
    a:call("set_ItemID", f_id:get_data(nil))
    a:set_field("_Stock", ammo_count)
    A.last_drop_count = ammo_count
    crumb("ammo drop " .. ammo_item .. " x" .. tostring(ammo_count))
    local fwd = player.rot * Vector3f.new(0, 0, 1)
    local pos = ValueType.new(sdk.find_type_definition("via.Position"))
    pos:set_field("x", player.pos.x + fwd.x * 0.9)
    pos:set_field("y", player.pos.y + 0.1)
    pos:set_field("z", player.pos.z + fwd.z * 0.9)
    return pcall(im.call, im, A.SIG_GEN_ITEM, a, pos, Quaternion.new(1, 0, 0, 0), f_req:get_data(nil), nil, nil) == true
end

function A.request_ammo(t_now, manual)
    if not cfg.ammo_player then
        if manual then show_toast("Partner ammo drops are turned off", t_now) end
        return
    end
    if not A.partner_can_heal() then
        if manual then show_toast("Partner can't do that right now", t_now) end
        return
    end
    if t_now < grace.ammo_ready_at then
        if manual then show_toast(string.format("Ammo ready in %d s", math.ceil(grace.ammo_ready_at - t_now)), t_now) end
        return
    end
    if (grace.pos - player.pos):length() <= A.HEAL_RANGE then
        grace.ammo_drop_req = true
    else
        grace.ammo_pending_until = t_now + 10.0
        if manual then show_toast(grace.profile.label .. " is bringing you ammo", t_now) end
    end
end

function A.update_ammo_assist(t_now)
    if grace.ammo_pending_until > 0 then
        if t_now >= grace.ammo_pending_until then
            grace.ammo_pending_until = 0
            show_toast(grace.profile.label .. " couldn't reach you with ammo", t_now)
        elseif A.partner_can_heal() and (grace.pos - player.pos):length() <= A.HEAL_RANGE then
            grace.ammo_pending_until = 0
            grace.ammo_drop_req = true
        end
    end
end

-- runs inside the GUI update
function A.process_ammo_drop()
    if not grace.ammo_drop_req then return end
    grace.ammo_drop_req = false
    local t_now = now()
    if A.drop_ammo_for_player() then
        grace.ammo_ready_at = t_now + cfg.ammo_cooldown
        grace.ammo_given = grace.ammo_given + 1
        show_toast(string.format("%s dropped ammo for you (x%d)", grace.profile.label, A.last_drop_count or A.AMMO_COUNT), t_now)
        speak_partner_line("ammo", t_now, true)
    else
        show_toast("Partner: ammo drop failed", t_now)
    end
end

function A.give_partner_ammo(t_now)
    grace.ammo_reserve = cfg.partner_ammo_max
    grace.ammo_empty_said = false
    show_toast(grace.profile.label .. ": spare rounds refilled", t_now)
end

-- where the player's camera points: the first wall / floor hit within 30 m (Go There spot)
function A.camera_aim_spot()
    if player.cam_pos == nil or player.cam_dir == nil then return nil end
    local far = player.cam_pos + player.cam_dir * 30.0
    local hit = cast_ray(player.cam_pos, far, true)
    local pt = hit or (player.cam_pos + player.cam_dir * 12.0)
    -- back off the wall/floor it hit by 0.7 m on the ground plane (looking down, the ray itself barely moves away)
    local hx, hz = player.cam_dir.x, player.cam_dir.z
    local hl = math.sqrt(hx * hx + hz * hz)
    if hl > 0.05 then pt = Vector3f.new(pt.x - hx / hl * 0.7, pt.y, pt.z - hz / hl * 0.7) end
    local gy = snap_ground_near_player(pt.x, pt.z, math.min(pt.y, player.pos.y + 1.0))
    return Vector3f.new(pt.x, gy, pt.z)
end

function A.order_go_there(t_now)
    local spot = A.camera_aim_spot()
    if spot == nil then return end
    grace.order_move, grace.hold_kind, grace.focus_addr = 2, "goto", 0
    grace.hold_pos = spot
    show_toast("Partner Order: Go There", t_now)
    speak_partner_line("goto", t_now, true)
end

function A.order_guard(t_now)
    if player.pos == nil then return end
    grace.order_move, grace.hold_kind, grace.focus_addr = 2, "guard", 0
    grace.hold_pos = Vector3f.new(player.pos.x, player.pos.y, player.pos.z)
    show_toast("Partner Order: Guard This Area", t_now)
    speak_partner_line("guard", t_now, true)
end

-- Time scale for the command wheel (via.Application GlobalSpeed); always put back to what it was
A.T_APP_SPEED = sdk.find_type_definition("via.Application")
A.saved_speed = nil
function A.set_wheel_slow(on)
    local app = sdk.get_native_singleton("via.Application")
    if app == nil or A.T_APP_SPEED == nil then return end
    if on and A.saved_speed == nil then
        local ok, cur = pcall(sdk.call_native_func, app, A.T_APP_SPEED, "get_GlobalSpeed")
        if not ok or type(cur) ~= "number" or cur <= 0.05 then return end
        A.saved_speed = cur
        pcall(sdk.call_native_func, app, A.T_APP_SPEED, "set_GlobalSpeed", cur * 0.3)
        grace.time_scale = 0.3
    elseif not on and A.saved_speed ~= nil then
        pcall(sdk.call_native_func, app, A.T_APP_SPEED, "set_GlobalSpeed", A.saved_speed)
        A.saved_speed = nil
        grace.time_scale = 1.0
    end
end
re.on_script_reset(function() A.set_wheel_slow(false) end)

-- The 8 wheel orders, clockwise from the top (right stick direction / keys 1-8)
A.WHEEL_ORDERS = {
    { key = "follow", lbl = "Follow" },       -- up
    { key = "goto",   lbl = "Go There" },     -- up-right
    { key = "attack", lbl = "Attack" },       -- right
    { key = "guard",  lbl = "Guard Area" },   -- down-right
    { key = "hold",   lbl = "Hold" },         -- down
    { key = "ammo",   lbl = "Reload Me" },    -- down-left
    { key = "fire",   lbl = "Hold/Free Fire" }, -- left
    { key = "heal",   lbl = "Heal Me" },      -- up-left
}
A.KEY_TO_WHEEL = { 1, 5, 3, 7, 8, 6, 2, 4 } -- keys 1..8 -> follow, hold, attack, fire, heal, ammo, goto, guard

function A.update_healing(t_now)
    if grace.heal_pending_until > 0 then
        if t_now >= grace.heal_pending_until then
            grace.heal_pending_until = 0
            show_toast(grace.profile.label .. " couldn't reach you to heal", t_now)
        elseif A.partner_can_heal() and (grace.pos - player.pos):length() <= A.HEAL_RANGE then
            if not A.give_heal(t_now) then grace.heal_pending_until = 0 end
        end
        return
    end
    if not (cfg.heal_player and cfg.heal_auto) or t_now < grace.heal_ready_at or t_now < grace.heal_auto_check then return end
    grace.heal_auto_check = t_now + 0.5
    local hp, cur, max = A.player_hit_point()
    if hp and cur > 0 and cur < max and (cur * 100 / max) <= cfg.heal_threshold then
        A.request_heal(t_now, false)
    end
end

local function kb_merged_device()
    local kb = sdk.get_native_singleton("via.hid.Keyboard")
    if kb == nil or X.t_kb == nil then return nil end
    return sdk.call_native_func(kb, X.t_kb, "get_MergedDevice")
end

local function gp_merged_device()
    local gp = sdk.get_native_singleton("via.hid.GamePad")
    if gp == nil or X.t_gp == nil then return nil end
    return sdk.call_native_func(gp, X.t_gp, "get_MergedDevice")
end

function A.run_wheel_order(idx, t_now)
    local o = A.WHEEL_ORDERS[idx]
    if o == nil then return end
    if o.key == "follow" then set_order_move(1, t_now)
    elseif o.key == "hold" then set_order_move(2, t_now)
    elseif o.key == "attack" then set_order_move(3, t_now)
    elseif o.key == "fire" then toggle_hold_fire(t_now)
    elseif o.key == "heal" then A.request_heal(t_now, true)
    elseif o.key == "ammo" then A.request_ammo(t_now, true)
    elseif o.key == "goto" then A.order_go_there(t_now)
    elseif o.key == "guard" then A.order_guard(t_now)
    end
end

-- right stick -> wheel sector 1..8 (1 = up, clockwise), 0 near the middle
function A.stick_sector(gdev)
    local ok, ax = pcall(gdev.call, gdev, "get_AxisR")
    if not ok or ax == nil then return nil end
    local x, y = ax.x or 0, ax.y or 0
    if cfg.wheel_invert_y then y = -y end
    local mag = math.sqrt(x * x + y * y)
    if mag < 0.3 then return 0 end
    if mag < 0.6 then return nil end -- in between: keep the last pick
    local ang = math.atan(x, y) -- 0 = up, clockwise
    return (math.floor((ang + math.pi / 8) / (math.pi / 4)) % 8) + 1
end

local function poll_order_hotkeys(t_now)
    if grace.state ~= "ready" or player.in_cutscene or player.in_menu_pause then
        grace.wheel_open = false
        grace.wheel_pick = 0
        if grace.wheel_was_open then A.set_wheel_slow(false); grace.wheel_was_open = false end
        return
    end

    local kb_wheel = false
    if cfg.command_hotkeys then
        local dev = kb_merged_device()
        if dev then
            local ok_g, g_val = pcall(dev.call, dev, "isDown", KEY_WHEEL)
            kb_wheel = (ok_g and g_val == true)
            local pressed = {}
            for _, vk in ipairs(KEY_HOTKEYS) do
                local ok_k, kv = pcall(dev.call, dev, "isDown", vk)
                local down = ok_k and kv == true
                if down and not grace.key_prev[vk] then pressed[vk] = true end
                grace.key_prev[vk] = down
            end
            if pressed[0x74] then set_order_move(1, t_now) end   -- F5 Follow
            if pressed[0x75] then set_order_move(2, t_now) end   -- F6 Hold
            if pressed[0x76] then set_order_move(3, t_now) end   -- F7 Attack
            if pressed[0x77] then toggle_hold_fire(t_now) end    -- F8 Hold / Free Fire
            if pressed[0x78] then A.request_heal(t_now, true) end  -- F9 Heal Me
            if pressed[0x79] then A.request_ammo(t_now, true) end  -- F10 Reload Me
            if kb_wheel then
                for k = 1, 8 do
                    if pressed[0x30 + k] then A.run_wheel_order(A.KEY_TO_WHEEL[k], t_now) end -- G + 1..8
                end
            end
        end
    end

    local gp_wheel = false
    if cfg.gamepad_commands then
        local gdev = gp_merged_device()
        local b_up, b_dn, b_lt, b_rt = X.gp_bits.LUp, X.gp_bits.LDown, X.gp_bits.LLeft, X.gp_bits.LRight
        if gdev and b_up and b_dn and b_lt and b_rt then
            local okb, btns = pcall(gdev.call, gdev, "get_Button")
            if okb and type(btns) == "number" then
                local b_lb, b_rb = X.gp_bits.LTrigTop, X.gp_bits.RTrigTop
                if b_lb and b_rb then
                    local both = (btns & b_lb) ~= 0 and (btns & b_rb) ~= 0
                    if both and not grace.gp_heal_prev then A.request_heal(t_now, true); grace.wheel_pick = 0 end
                    grace.gp_heal_prev = both
                end
                local mod_bit = (cfg.gamepad_combo == 1 and X.gp_bits.LTrigTop)
                    or (cfg.gamepad_combo == 2 and X.gp_bits.LStickPush) or 0
                local mod_held = (mod_bit == 0) or ((btns & mod_bit) ~= 0)
                if cfg.gamepad_combo == 1 or cfg.gamepad_combo == 2 then
                    gp_wheel = mod_held
                end
                local dpad_mask = b_up | b_dn | b_lt | b_rt
                local cur_dpad = btns & dpad_mask
                local prev_dpad = grace.gp_prev or 0
                local issued = false
                if cfg.gamepad_combo == 3 then
                    -- Hold D-Pad (0.35s) mode
                    if cur_dpad ~= 0 and mod_held then
                        if cur_dpad ~= prev_dpad then
                            grace.gp_hold_t = t_now
                        elseif grace.gp_hold_t > 0 and (t_now - grace.gp_hold_t) >= 0.35 then
                            grace.gp_hold_t = -1
                            issued = true
                            if (cur_dpad & b_up) ~= 0 then set_order_move(1, t_now)
                            elseif (cur_dpad & b_dn) ~= 0 then set_order_move(2, t_now)
                            elseif (cur_dpad & b_rt) ~= 0 then set_order_move(3, t_now)
                            elseif (cur_dpad & b_lt) ~= 0 then toggle_hold_fire(t_now)
                            end
                        end
                    else
                        grace.gp_hold_t = 0
                    end
                elseif mod_held then
                    local newly = cur_dpad & (~prev_dpad)
                    issued = newly ~= 0
                    if (newly & b_up) ~= 0 then set_order_move(1, t_now)
                    elseif (newly & b_dn) ~= 0 then set_order_move(2, t_now)
                    elseif (newly & b_rt) ~= 0 then set_order_move(3, t_now)
                    elseif (newly & b_lt) ~= 0 then toggle_hold_fire(t_now)
                    end
                end
                grace.gp_prev = cur_dpad
                -- Right stick picks one of the 8 wheel orders while the modifier is held; letting go confirms it
                if gp_wheel then
                    local sec = A.stick_sector(gdev)
                    if sec ~= nil then grace.wheel_pick = sec end
                    if issued then grace.wheel_pick = 0 end
                elseif grace.gp_wheel_prev and grace.wheel_pick ~= 0 then
                    A.run_wheel_order(grace.wheel_pick, t_now)
                    grace.wheel_pick = 0
                else
                    grace.wheel_pick = 0
                end
                grace.gp_wheel_prev = gp_wheel
            end
        end
    end
    grace.wheel_open = kb_wheel or gp_wheel
    if grace.wheel_open ~= grace.wheel_was_open then
        A.set_wheel_slow(grace.wheel_open and cfg.wheel_slow)
        grace.wheel_was_open = grace.wheel_open
    end
end

-- Partner down: the player holds Interact (F / E, or A) next to them to help them up
function A.interact_held()
    local dev = kb_merged_device()
    if dev then
        for _, vk in ipairs({ 0x46, 0x45 }) do
            local ok, v = pcall(dev.call, dev, "isDown", vk)
            if ok and v == true then return true end
        end
    end
    local gdev, bit = gp_merged_device(), X.gp_bits.RDown
    if gdev and bit then
        local ok, b = pcall(gdev.call, gdev, "get_Button")
        if ok and type(b) == "number" and (b & bit) ~= 0 then return true end
    end
    return false
end

function A.revive_partner_to(pct, t_now, alone)
    revive_grace()
    grace.hp = math.max(1, math.floor(cfg.max_hp * pct / 100))
    grace.down_since, grace.revive_t = 0, 0
    show_toast(alone and (grace.profile.label .. " got back up") or ("You helped " .. grace.profile.label .. " up"), t_now)
    speak_partner_line("revived", t_now, true)
    crumb(alone and "partner got up alone" or "player helped the partner up")
end

function A.update_partner_revive(t_now, dt)
    if not grace.dead or cfg.invincible then
        grace.revive_t = 0
        return
    end
    if cfg.self_revive > 0 and grace.down_since > 0 and t_now - grace.down_since >= cfg.self_revive then
        A.revive_partner_to(25, t_now, true)
        return
    end
    local near = player.pos ~= nil and grace.pos ~= nil and (player.pos - grace.pos):length() <= 1.9
    if near and A.interact_held() then
        grace.revive_t = grace.revive_t + dt
        if grace.revive_t >= cfg.revive_hold then A.revive_partner_to(cfg.revive_hp_pct, t_now, false) end
    else
        grace.revive_t = math.max(0, grace.revive_t - dt * 2.0)
    end
end

-- Catch-up / unstuck teleports: only to a spot the camera can't see, from a spot it can't see
function A.point_on_screen(pt)
    local cp, cd = player.cam_pos, player.cam_dir
    if cp == nil or cd == nil then return false end
    local v = pt - cp
    local len = v:length()
    if len < 0.5 then return true end
    if (v.x * cd.x + v.y * cd.y + v.z * cd.z) / len < 0.45 then return false end -- outside the view cone
    return wall_ray(cp, pt) == nil
end

function A.body_on_screen(pos)
    return A.point_on_screen(Vector3f.new(pos.x, pos.y + 1.2, pos.z)) or A.point_on_screen(Vector3f.new(pos.x, pos.y + 0.3, pos.z))
end

function A.hidden_warp_spot()
    local cands = { compute_follow_spot() }
    local tr = player.trail
    for i = #tr, 1, -1 do
        local p = tr[i]
        local d = math.sqrt((p.x - player.pos.x) ^ 2 + (p.z - player.pos.z) ^ 2)
        if d >= 2.5 and d <= 9.0 and math.abs(p.y - player.pos.y) < 1.5 then
            cands[#cands + 1] = Vector3f.new(p.x, p.y, p.z)
            if #cands >= 7 then break end
        end
    end
    local f, r = player.rot * Vector3f.new(0, 0, 1), player.rot * Vector3f.new(1, 0, 0)
    cands[#cands + 1] = player.pos - f * 2.2
    cands[#cands + 1] = player.pos - f * 1.6 + r * 1.6
    cands[#cands + 1] = player.pos - f * 1.6 - r * 1.6
    for _, c in ipairs(cands) do
        local gy, ok = snap_ground_near_player(c.x, c.z, player.pos.y)
        if ok then
            local spot = Vector3f.new(c.x, gy, c.z)
            if not A.body_on_screen(spot) then return spot end
        end
    end
    return nil
end

function A.do_warp(pos, why)
    grace.pos = pos
    grace.ground_checked = true
    grace.vel = Vector3f.new(0, 0, 0)
    grace.strand_reset = 3
    grace.moving = false
    grace.running = false
    grace.nav_path = nil
    grace.warps = grace.warps + 1
    crumb("partner teleported (" .. tostring(why) .. ")")
end

-- force: warp even if the camera would see it (after trying long enough)
function A.try_warp(t_now, force, why)
    if not cfg.smart_warp or force then
        local spot = (cfg.smart_warp and A.hidden_warp_spot()) or compute_follow_spot()
        spot = Vector3f.new(spot.x, snap_ground_near_player(spot.x, spot.z, player.pos.y), spot.z)
        A.do_warp(spot, why)
        return true
    end
    if A.body_on_screen(grace.pos) then return false end
    local spot = A.hidden_warp_spot()
    if spot == nil then return false end
    A.do_warp(spot, why)
    return true
end

local function set_partner_mot_paused(paused)
    if grace.mot_paused == paused then return end
    grace.mot_paused = paused
    local spd = paused and 0.0 or 1.0
    if grace.mot then pcall(grace.mot.call, grace.mot, "set_Speed", spd) end
    if grace.face_mot then pcall(grace.face_mot.call, grace.face_mot, "set_Speed", spd) end
    if paused and grace.muzzle and grace.muzzle.point then
        pcall(grace.muzzle.point.call, grace.muzzle.point, "set_Enabled", false)
    end
end

local function update_grace_ai(t_now)
    if grace.state ~= "ready" or grace.root == nil then return end
    local t_start = now()
    init_motion_layers()

    if player.in_menu_pause and not player.in_cutscene then
        set_partner_mot_paused(true)
        grace.last_tick = t_now
        grace.tick_ms = (now() - t_start) * 1000.0
        return
    end
    set_partner_mot_paused(false)

    local dt = math.max(0.001, math.min(0.1, t_now - grace.last_tick)) * grace.time_scale
    grace.last_tick = t_now

    attach_weapons()
    if grace.muzzle and grace.flash_until > 0 and t_now >= grace.flash_until then
        grace.flash_until = 0
        if grace.muzzle.point then grace.muzzle.point:call("set_Enabled", false) end
    end

    if player.in_cutscene then
        set_partner_visible(false)
        grace.vel = Vector3f.new(0, 0, 0)
        grace.moving = false
        grace.running = false
        grace.on_stairs = 0
        grace.strand_reset = 3
        grace.tick_ms = (now() - t_start) * 1000.0
        return
    elseif not grace.visible then
        grace.pos = compute_follow_spot()
        grace.ground_checked = false
        grace.strand_reset = 3
        set_partner_visible(true)
    end

    A.update_healing(t_now)
    A.update_ammo_assist(t_now)

    -- Vertical Ladder Climb / Descend Traversal: when player climbs a ladder (> 1.45 m vertical gap within 5 m horizontally), animate & traverse smoothly
    if cfg.partner_ladders and grace.order_move ~= 2 and grace.grab_state == "none" then
        local pdx, pdz = player.pos.x - grace.pos.x, player.pos.z - grace.pos.z
        local pxz = math.sqrt(pdx * pdx + pdz * pdz)
        local pdy = player.pos.y - grace.pos.y
        if not grace.climbing_ladder and math.abs(pdy) > 1.55 and pxz < 5.5 and player.speed < 1.5 then
            grace.climbing_ladder = true
            grace.ladder_until = t_now + math.min(6.0, math.max(1.2, math.abs(pdy) / 1.7 + 0.6))
        end
        if grace.climbing_ladder then
            set_active_weapon_visual(false)
            local going_up = (pdy >= 0)
            local ny = grace.pos.y + (going_up and 1 or -1) * math.min(math.abs(pdy), 1.95 * dt)
            grace.pos = Vector3f.new(
                grace.pos.x + (player.pos.x - grace.pos.x) * math.min(1.0, dt * 1.4),
                ny,
                grace.pos.z + (player.pos.z - grace.pos.z) * math.min(1.0, dt * 1.4))
            grace.moving = true
            grace.vel = Vector3f.new(0, 0, 0)
            if grace.profile_key == "grace" then
                set_layer0_motion(0, X.bank_gim, going_up and X.lad_up or X.lad_dn, 2, 6.0, 1.35, t_now, true)
            else
                set_layer0_motion(BT_HANDGUN, BANK_HG_MOVE, going_up and MOT_HG_RUN_F or MOT_HG_WALK_F, 2, 6.0, 1.0, t_now, true)
            end
            update_upper_layer(t_now, dt, false)
            local rtr = grace.root:call("get_Transform")
            rtr:call("set_Position", grace.pos)
            rtr:call("set_Rotation", quat_yaw(grace.yaw))
            if grace.cc then pcall(grace.cc.call, grace.cc, "warp") end
            if math.abs(player.pos.y - grace.pos.y) < 0.35 or t_now >= grace.ladder_until then
                grace.climbing_ladder = false
                local gy, gok = snap_ground_near_player(grace.pos.x, grace.pos.z, player.pos.y)
                if gok then grace.pos = Vector3f.new(grace.pos.x, gy, grace.pos.z) end
                grace.ground_checked = true
                grace.moving = false
            end
            grace.tick_ms = grace.tick_ms * 0.8 + ((now() - t_start) * 1000.0) * 0.2
            return
        end
    else
        grace.climbing_ladder = false
    end

    local enemies = collect_nearby_enemies(t_now, false)
    if (t_now - grace.aggro_at) >= 0.25 then
        active_aggro_enemies = {}
        for _, e in ipairs(enemies) do
            if e.td then active_aggro_enemies[#active_aggro_enemies + 1] = e.td end
        end
        refresh_enemy_aggro(t_now)
    end

    A.update_partner_revive(t_now, dt)
    local locked_in_action = update_grab_and_melee(enemies, t_now, dt)
    if not locked_in_action then
        local to_player = (player.pos - grace.pos):length()
        local spot, urgent_leash, move_note = pick_goal_point(enemies, t_now)
        local warped = false
        if grace.order_move ~= 2 and to_player > cfg.teleport_dist then
            if grace.separated_since == 0 then grace.separated_since = t_now end
            -- out of view at once; if no hidden spot turns up within 5 s, warp anyway
            warped = A.try_warp(t_now, t_now - grace.separated_since > 5.0, "too far")
            if warped then grace.separated_since = 0 end
        else
            grace.separated_since = 0
        end
        if not warped then
            local move_wp = nav_query_next(spot, t_now, enemies)
            if move_wp == nil and grace.order_move ~= 2 and to_player > 1.6 then
                local g_eye = Vector3f.new(grace.pos.x, grace.pos.y + 1.25, grace.pos.z)
                local p_eye = Vector3f.new(player.pos.x, player.pos.y + 1.25, player.pos.z)
                if urgent_leash or to_player > 4.2 or wall_ray(g_eye, p_eye) ~= nil then
                    move_wp = trail_next_point(grace.pos)
                end
            end
            local steer_target = move_wp or spot
            local to_spot = steer_target - grace.pos
            local horiz_dist = math.sqrt(to_spot.x * to_spot.x + to_spot.z * to_spot.z)
            local desired_vel = Vector3f.new(0, 0, 0)
            local stop_thresh = grace.moving and 0.42 or 0.65
            local want_run = false
            if horiz_dist > stop_thresh then
                want_run = urgent_leash or horiz_dist > 2.6 or to_player > 3.5 or (player.speed > 2.6 and to_player > 2.2)
                local max_spd = want_run and cfg.move_speed or (cfg.move_speed * 0.42)
                -- Proportional arrival braking eliminates target overshoot and spinning orbits
                local spd = (horiz_dist < 1.6) and math.min(max_spd, math.max(1.2, horiz_dist * 2.5)) or max_spd
                local dir = steer_around_obstacles(to_spot, t_now)
                desired_vel = Vector3f.new(dir.x * spd, 0, dir.z * spd)
            end

            local accel = (horiz_dist <= stop_thresh) and math.min(1.0, dt * 18.0) or math.min(1.0, dt * 8.5)
            grace.vel = Vector3f.new(
                grace.vel.x + (desired_vel.x - grace.vel.x) * accel,
                0,
                grace.vel.z + (desired_vel.z - grace.vel.z) * accel)

            local speed_xz = math.sqrt(grace.vel.x * grace.vel.x + grace.vel.z * grace.vel.z)
            local move_active = (horiz_dist > stop_thresh) and (grace.moving and (speed_xz > 0.32) or (speed_xz > 0.45))
            if not move_active then
                grace.vel = Vector3f.new(0, 0, 0)
                speed_xz = 0
            end
            if move_active and speed_xz > 0.30 then
                local step = speed_xz * dt
                local vx_n, vz_n = grace.vel.x / speed_xz, grace.vel.z / speed_xz
                local hit_w, norm_w = is_step_blocked(grace.pos.x, grace.pos.y, grace.pos.z, vx_n, vz_n, step + 0.30)
                if hit_w then
                    local nx_w, nz_w = norm_w and norm_w.x or 0, norm_w and norm_w.z or 0
                    local dot_n = vx_n * nx_w + vz_n * nz_w
                    local tx, tz = vx_n - dot_n * nx_w, vz_n - dot_n * nz_w
                    local tlen = math.sqrt(tx * tx + tz * tz)
                    if tlen > 0.15 and not is_step_blocked(grace.pos.x, grace.pos.y, grace.pos.z, tx / tlen, tz / tlen, step + 0.30) then
                        grace.vel = Vector3f.new((tx / tlen) * speed_xz, 0, (tz / tlen) * speed_xz)
                    else
                        grace.vel = Vector3f.new(0, 0, 0)
                        step = 0
                    end
                end
                if step > 0.004 then
                    local np_x = grace.pos.x + grace.vel.x * dt
                    local np_z = grace.pos.z + grace.vel.z * dt
                    local target_y, ground_ok = snap_ground_near_player(np_x, np_z, grace.pos.y)
                    -- Refuse horizontal movement off an ungrounded cliff / void edge to prevent air floating
                    if not ground_ok then
                        grace.vel = Vector3f.new(0, 0, 0)
                        grace.moving = false
                        grace.running = false
                        grace.on_stairs = 0
                    else
                        grace.ground_checked = true
                        local prev_y = grace.pos.y
                        local y_rate = (target_y > prev_y) and math.min(1.0, dt * 32.0) or math.min(1.0, dt * 28.0)
                        local next_y = prev_y + (target_y - prev_y) * y_rate
                        local inst_vy = (target_y - prev_y) / dt
                        grace.vert_speed = grace.vert_speed * 0.72 + math.max(-4.0, math.min(4.0, inst_vy)) * 0.28
                        grace.on_stairs = (grace.vert_speed > 0.28) and 1 or ((grace.vert_speed < -0.28) and -1 or 0)
                        grace.pos = Vector3f.new(np_x, next_y, np_z)
                        grace.moving = true
                        grace.running = want_run or speed_xz > (cfg.move_speed * 0.60)
                        grace.walk_phase = grace.walk_phase + dt * (grace.running and 11.5 or 7.5)
                        -- One footstep per stride actually walked; slow creeping / position nudges make no sound
                        local stride = grace.running and 1.05 or 0.72
                        grace.step_dist = grace.step_dist + step
                        if speed_xz < 0.9 then
                            grace.step_dist = math.min(grace.step_dist, stride * 0.5)
                        elseif grace.step_dist >= stride then
                            grace.step_dist = 0
                            grace.last_step_idx = grace.last_step_idx + 1
                            A.trigger_footstep(SND_FOOTSTEPS[1 + (grace.last_step_idx % #SND_FOOTSTEPS)])
                        end
                    end
                else
                    grace.moving = false
                    grace.running = false
                    grace.on_stairs = 0
                    grace.vert_speed = 0.0
                end
            else
                if not grace.ground_checked or math.abs(grace.pos.y - player.pos.y) > 0.45 then
                    local target_y, ground_ok = snap_ground_near_player(grace.pos.x, grace.pos.z, grace.pos.y)
                    if ground_ok then
                        grace.pos = Vector3f.new(grace.pos.x, grace.pos.y + (target_y - grace.pos.y) * math.min(1.0, dt * 24.0), grace.pos.z)
                    end
                    grace.ground_checked = true
                end
                grace.moving = false
                grace.running = false
                grace.on_stairs = 0
                grace.vert_speed = 0.0
            end

            if grace.last_check_pos == nil then grace.last_check_pos = grace.pos end
            if horiz_dist > 0.75 and (grace.pos - grace.last_check_pos):length() < 0.06 then
                grace.stuck_timer = grace.stuck_timer + dt
                if grace.stuck_timer > 1.2 and grace.stuck_timer < 1.35 then
                    grace.nav_path = nil
                    grace.steer_vec = nil
                    grace.roam_pos = compute_follow_spot()
                elseif grace.stuck_timer > (cfg.smart_warp and 3.5 or 8.5) and grace.order_move ~= 2
                        and to_player > (cfg.smart_warp and 3.0 or 10.0) then
                    -- stuck: hop out of view (forced after 10 s)
                    if A.try_warp(t_now, grace.stuck_timer > 10.0, "stuck") then grace.stuck_timer = 0 end
                end
            else
                grace.stuck_timer = 0
                grace.last_check_pos = grace.pos
            end
        end

        local threat = (cfg.combat_enabled and grace.order_fire ~= 2 and enemies[1] and enemies[1].alerted) and enemies[1] or nil
        local shoot_tgt = threat and find_shoot_target(enemies, t_now) or nil
        local lof_blocked, lof_dodge = false, nil
        if shoot_tgt and shoot_tgt.aim_pos then
            lof_blocked, lof_dodge = is_player_in_line_of_fire(shoot_tgt.aim_pos)
            if lof_blocked and lof_dodge then
                local sd = lof_dodge - grace.pos
                local sdl = math.sqrt(sd.x * sd.x + sd.z * sd.z)
                if sdl > 0.1 and not is_step_blocked(grace.pos.x, grace.pos.y, grace.pos.z, sd.x / sdl, sd.z / sdl, 0.75) then
                    grace.pos = Vector3f.new(
                        grace.pos.x + (sd.x / sdl) * cfg.move_speed * 0.55 * dt,
                        grace.pos.y,
                        grace.pos.z + (sd.z / sdl) * cfg.move_speed * 0.55 * dt)
                end
            end
        end
        local track = shoot_tgt or threat
        local desired_yaw = grace.yaw
        local want_aim = false

        if track then
            local aim_pt = track.aim_pos or track.pos
            local td = aim_pt - grace.pos
            desired_yaw = math.atan(td.x, td.z)
            local hd = math.max(0.5, math.sqrt(td.x * td.x + td.z * td.z))
            local ey = aim_pt.y - (grace.pos.y + 1.38)
            grace.aim_pitch = math.max(-0.48, math.min(0.48, math.atan(ey, hd)))
            grace.target_id = lof_blocked and "player in line of fire"
                or (move_note or string.format("%s (%d HP%s)", track.kind, track.cur, track.down and ", down" or ""))
            grace.target_hp = track.cur
            if shoot_tgt then
                grace.last_target_addr = shoot_tgt.addr
                grace.last_target_until = t_now + 1.5
            end
            grace.vigilance_pos = aim_pt
            grace.vigilance_until = t_now + 2.5
            want_aim = true

            if shoot_tgt and not lof_blocked and grace.l1_mode ~= "reload" and t_now >= grace.burst_pause_until
                    and math.abs(wrap_angle(desired_yaw - grace.yaw)) < 0.35 then
                if grace.burst_left <= 0 then
                    grace.burst_left = 2 + (math.floor(t_now * 10) % 3)
                end
                local burst_gap = math.max(0.26, cfg.fire_interval * 0.42)
                if t_now - grace.last_shot >= burst_gap then
                    shoot_enemy(shoot_tgt, t_now)
                    grace.burst_left = grace.burst_left - 1
                    if grace.burst_left <= 0 then
                        grace.burst_pause_until = t_now + cfg.fire_interval
                    end
                end
            end
        elseif cfg.ai_mirror and player.aiming and player.cam_dir then
            -- the player aims: raise the gun and cover the same direction
            desired_yaw = math.atan(player.cam_dir.x, player.cam_dir.z)
            grace.aim_pitch = math.max(-0.48, math.min(0.48, math.asin(math.max(-1.0, math.min(1.0, player.cam_dir.y)))))
            grace.target_id = "covering your aim"
            grace.target_hp = 0
            want_aim = true
        elseif t_now < grace.vigilance_until and grace.vigilance_pos then
            local td = grace.vigilance_pos - grace.pos
            if (td.x * td.x + td.z * td.z) > 0.25 then
                desired_yaw = math.atan(td.x, td.z)
            end
            grace.target_id = "vigilance"
            grace.target_hp = 0
            grace.aim_pitch = 0
            want_aim = true
        else
            grace.target_id = grace.order_fire == 2 and "hold fire (order)"
                or ((enemies[1] and not enemies[1].alerted) and "stealth (holding fire)" or (move_note or "none"))
            grace.target_hp = 0
            grace.aim_pitch = 0
            grace.burst_left = 0
            if grace.moving and (grace.vel.x * grace.vel.x + grace.vel.z * grace.vel.z) > 0.12 then
                desired_yaw = math.atan(grace.vel.x, grace.vel.z)
            else
                local to_p = player.pos - grace.pos
                local to_p_len = math.sqrt(to_p.x * to_p.x + to_p.z * to_p.z)
                if to_p_len > 3.4 then
                    desired_yaw = math.atan(to_p.x, to_p.z)
                elseif cfg.no_orbit then
                    -- Face toward player gently when player walks close to look at partner; otherwise keep calm natural stance
                    if to_p_len > 0.5 and to_p_len <= 3.0 then
                        desired_yaw = math.atan(to_p.x, to_p.z)
                    end
                else
                    local lf = player.rot * Vector3f.new(0, 0, 1)
                    desired_yaw = math.atan(lf.x, lf.z)
                end
            end
        end

        grace.yaw = lerp_angle(grace.yaw, desired_yaw, math.min(1.0, dt * ((track or grace.moving) and 12.5 or 7.5)))
        grace.smooth_pitch = grace.smooth_pitch + (grace.aim_pitch - grace.smooth_pitch) * math.min(1.0, dt * 9.0)
        grace.recoil = math.max(0.0, grace.recoil - dt * 6.0)

        local speed_now = math.sqrt(grace.vel.x * grace.vel.x + grace.vel.z * grace.vel.z)
        local anim_spd = 1.0
        if grace.moving then
            if grace.on_stairs ~= 0 then
                anim_spd = grace.running and math.max(0.85, math.min(1.35, speed_now / 3.8)) or math.max(0.85, math.min(1.40, speed_now / 1.50))
            elseif grace.running then
                anim_spd = math.max(0.75, math.min(1.30, speed_now / 4.2))
            else
                anim_spd = math.max(0.75, math.min(1.40, speed_now / 1.65))
            end
        end
        local upper_aim = want_aim and not urgent_leash
        local mot_id = pick_locomotion_motion(upper_aim)
        local was_idle = (grace.l0_key == string.format("%d:%d:%d", BT_HANDGUN, BANK_HG_MOVE, MOT_HG_IDLE_CAUTION)
            or grace.l0_key == string.format("%d:%d:%d", BT_HANDGUN, BANK_HG_MOVE, MOT_HG_COMBAT_IDLE)
            or grace.l0_key == "")
        local was_run = grace.l0_key:find(":510", 1, true) ~= nil
        local was_stair = (grace.l0_key:find(":515", 1, true) ~= nil or grace.l0_key:find(":2302", 1, true) ~= nil)
        local instant_switch = (grace.moving == was_idle)
            or (grace.moving and grace.running ~= was_run)
            or (grace.moving and (grace.on_stairs ~= 0) ~= was_stair)
        set_layer0_motion(BT_HANDGUN, BANK_HG_MOVE, mot_id, 2, grace.moving and 6.0 or 10.0, anim_spd, t_now, instant_switch)
        update_upper_layer(t_now, dt, upper_aim)
        update_facial_animation(t_now, upper_aim, enemies)
    else
        update_upper_layer(t_now, dt, false)
        update_facial_animation(t_now, false, enemies)
    end

    apply_actor_separation(enemies)
    local rtr = grace.root:call("get_Transform")
    rtr:call("set_Position", grace.pos)
    rtr:call("set_Rotation", quat_yaw(grace.yaw))
    if grace.cc then pcall(grace.cc.call, grace.cc, "warp") end
    grace.tick_ms = grace.tick_ms * 0.8 + ((now() - t_start) * 1000.0) * 0.2
end

local function pose_joint_from_rest(name, delta_q)
    local j = grace.joints[name]
    local base = grace.rest_rot[name]
    if j and base then j:call("set_LocalRotation", base * delta_q) end
end

local function pose_joint_additive(name, delta_q)
    local j = grace.joints[name]
    if j == nil then return end
    local cur = j:call("get_LocalRotation")
    if cur then j:call("set_LocalRotation", cur * delta_q) end
end

local function apply_grace_pose()
    if grace.state ~= "ready" or grace.root == nil or not grace.visible then return end
    if grace.strand_reset > 0 then
        grace.strand_reset = grace.strand_reset - 1
        if grace.strand_reset == 0 then
            for _, d in ipairs(grace.strands) do pcall(d.call, d, "ResetSimulation") end
        end
    end

    local animated = cfg.use_motion and grace.mot_ready
    if animated then
        -- Only apply additive Spine/Head pitch when Motion actually stepped a new frame this tick (prevents accumulation spin on pause)
        local mf = grace.layer0 and grace.layer0:call("get_Frame") or -1.0
        local mot_ticked = (mf ~= grace.l0_last_frame)
        grace.l0_last_frame = mf
        if mot_ticked and grace.grab_state == "none" and grace.l1_blend > 0.25 and math.abs(grace.smooth_pitch) > 0.04 then
            pose_joint_additive("Spine_1", euler_quat(-grace.smooth_pitch * 0.42, 0, 0))
            pose_joint_additive(grace.joints["Head_0"] and "Head_0" or "Head", euler_quat(-grace.smooth_pitch * 0.25, 0, 0))
        end
        return
    end

    local stride = grace.moving and math.sin(grace.walk_phase) * 0.42 or 0.0
    local knee_r = grace.moving and math.max(0.0, -math.cos(grace.walk_phase)) * 0.55 or 0.05
    local knee_l = grace.moving and math.max(0.0, math.cos(grace.walk_phase)) * 0.55 or 0.05
    pose_joint_from_rest("R_Thigh", euler_quat(stride, 0, 0))
    pose_joint_from_rest("L_Thigh", euler_quat(-stride, 0, 0))
    pose_joint_from_rest("R_Calf", euler_quat(knee_r, 0, 0))
    pose_joint_from_rest("L_Calf", euler_quat(knee_l, 0, 0))
    if grace.target_hp > 0 then
        local pitch = -grace.aim_pitch - grace.recoil * 0.18
        pose_joint_from_rest("R_UpperArm", euler_quat(-1.25 + pitch, 0, 0.15))
        pose_joint_from_rest("R_Forearm", euler_quat(-0.15, 0, 0))
        pose_joint_from_rest("L_UpperArm", euler_quat(-0.55, 0.25, -0.15))
        pose_joint_from_rest("L_Forearm", euler_quat(-0.65, 0, 0))
    else
        pose_joint_from_rest("R_UpperArm", euler_quat(-stride * 0.6 + 0.1, 0, 0.12))
        pose_joint_from_rest("R_Forearm", euler_quat(-0.25, 0, 0))
        pose_joint_from_rest("L_UpperArm", euler_quat(stride * 0.6 + 0.1, 0, -0.12))
        pose_joint_from_rest("L_Forearm", euler_quat(-0.25, 0, 0))
    end
end

-------------------------------------------------------------------------------------------------
-- Safe LMD launcher (works from Title screen or mid-game)
-------------------------------------------------------------------------------------------------
local pending_lmd_scene = nil
local gui_lifecycle_hooked = false

local function request_respawn()
    grace.respawn_requested = true
end

local function execute_lmd_jump(sc)
    local st = sdk.get_managed_singleton("app.SceneTransitionManager")
    local mg = sdk.get_managed_singleton("app.MainGameFlowManager")
    if mg == nil or st == nil then return end
    if st:call("get_IsRunningTransition") then return end

    pcall(mg.call, mg, "setEnableOneSideLMode")
    if player.go ~= nil then
        local sb = sdk.get_managed_singleton("app.SubGame1Manager")
        local lf = sdk.get_managed_singleton("app.LevelFlowManager")
        pcall(mg.call, mg, "setNewGameSceneName", sc)
        pcall(mg.call, mg, "setOverrideNextJumpScene", sc)
        if sb then pcall(sb.call, sb, "setupNormalJump") end
        if lf then pcall(lf.call, lf, "requestGameJump") end
    else
        pcall(mg.call, mg, "setNewGameSceneName", sc)
        local t_arg = sdk.find_type_definition("app.NewgameSetupRequestArgs")
        local def = t_arg and t_arg:get_field("Default"):get_data()
        if def then
            pcall(st.call, st, "requestMainGameJump(app.NewgameSetupRequestArgs)", def)
        end
    end
end

local function schedule_lmd_launch(scene_name)
    pending_lmd_scene = scene_name or LMD_STAGES[cfg.lmd_stage] or "Chap1_10"
end

local function gui_lifecycle_tick()
    flush_pending_damage()
    if grace.state == "ready" then pcall(A.process_ammo_drop) end
    if pending_lmd_scene ~= nil then
        local target_sc = pending_lmd_scene
        pending_lmd_scene = nil
        pcall(execute_lmd_jump, target_sc)
        return
    end
    if not should_be_active() then
        grace.respawn_requested = false
        if grace.state ~= "idle" then destroy_grace() end
        return
    end
    local want_key = desired_partner_key()
    if grace.respawn_requested or grace.state == "idle"
        or grace.costume ~= cfg.costume
        or grace.hair_strands ~= cfg.hair_strands
        or grace.profile_key ~= want_key then
        grace.respawn_requested = false
        begin_spawn_grace()
    elseif grace.state == "loading" then
        spawn_step()
    elseif grace.state == "ready" then
        attach_weapons()
    end
end

do
    local t_gas = sdk.find_type_definition("app.GuiAutoSaveFlowController")
    local m_upd = t_gas and t_gas:get_method("update")
    if m_upd then
        gui_lifecycle_hooked = true
        sdk.hook(m_upd, function()
            pcall(gui_lifecycle_tick)
        end, nil)
    end
end

-------------------------------------------------------------------------------------------------
-- REFramework lifecycle hooks & UI
-------------------------------------------------------------------------------------------------
re.on_pre_application_entry("UpdateBehavior", function()
    local t_now = now()
    update_player_state()
    A.update_player_grab(t_now)
    poll_order_hotkeys(t_now)
    if t_now >= A.crumbs.status_at then
        A.crumbs.status_at = t_now + 10.0
        crumb(string.format("status: player=%s chapter=%s lmd=%s cutscene=%s partner=%s/%s order=%d/%s fire=%d hp=%s dist=%s target=%s grab=%s %.2fms",
            player.kind, player.chapter, tostring(player.is_lmd), tostring(player.in_cutscene), grace.state,
            grace.profile_key or "?", grace.order_move, grace.order_move == 2 and grace.hold_kind or "-", grace.order_fire,
            cfg.invincible and "inv" or tostring(math.floor(grace.hp)),
            (grace.pos and player.pos) and string.format("%.1f", (grace.pos - player.pos):length()) or "-",
            tostring(grace.target_id), tostring(A.player_grab ~= nil), grace.tick_ms or 0))
    end
    A.flush_crumbs(t_now)
    if not gui_lifecycle_hooked then
        gui_lifecycle_tick()
    end
    if should_be_active() and grace.state == "ready"
        and not grace.respawn_requested
        and grace.costume == cfg.costume
        and grace.hair_strands == cfg.hair_strands
        and grace.profile_key == desired_partner_key() then
        update_grace_ai(t_now)
    end
end)

re.on_application_entry("LateUpdateBehavior", function()
    apply_grace_pose()
end)

local function draw_world_hp_bar(anchor_3d, ratio)
    local ok_scr, scr = pcall(draw.world_to_screen, anchor_3d)
    if not ok_scr or scr == nil then return end
    local w, h = 84, 8
    local x = scr.x - w * 0.5
    local y = scr.y + 18
    local fill = math.max(0, math.min(1, ratio))
    local col = fill > 0.55 and 0xEE44DD66 or (fill > 0.25 and 0xEE33CCFF or 0xEE3344FF)
    pcall(draw.filled_rect, x - 1, y - 1, w + 2, h + 2, 0xCC000000)
    if fill > 0 then
        pcall(draw.filled_rect, x, y, w * fill, h, col)
    end
    pcall(draw.outline_rect, x - 1, y - 1, w + 2, h + 2, 0xCCFFFFFF)
end

A.WHEEL_KEY_OF = {} -- wheel slot -> keyboard number
for k, idx in ipairs(A.KEY_TO_WHEEL) do A.WHEEL_KEY_OF[idx] = k end
A.WHEEL_DPAD = { [1] = "D-Up", [3] = "D-Rt", [5] = "D-Dn", [7] = "D-Lt" }

local function draw_command_wheel()
    if not grace.wheel_open or grace.state ~= "ready" then return end
    local ok_ds, ds = pcall(imgui.get_display_size)
    local cx = (ok_ds and ds) and (ds.x * 0.5) or 960
    local cy = (ok_ds and ds) and (ds.y * 0.5) or 540
    pcall(draw.filled_circle, cx, cy, 170, 0xCC10141A, 48)
    pcall(draw.outline_circle, cx, cy, 170, 0xEECCCCCC, 48)
    pcall(draw.filled_circle, cx, cy, 44, 0xEE182028, 28)
    pcall(draw.text, "ORDERS\nG+1-8 / stick", cx - 46, cy - 16, 0xFFFFFFFF)
    for idx, o in ipairs(A.WHEEL_ORDERS) do
        local ang = (idx - 1) * math.pi / 4
        local px, py = cx + math.sin(ang) * 116, cy - math.cos(ang) * 116
        local lbl = o.lbl
        if o.key == "fire" then lbl = grace.order_fire == 2 and "Free Fire" or "Hold Fire" end
        if o.key == "heal" and grace.heal_ready_at > now() then lbl = string.format("Heal Me %ds", math.ceil(grace.heal_ready_at - now())) end
        if o.key == "ammo" and grace.ammo_ready_at > now() then lbl = string.format("Reload Me %ds", math.ceil(grace.ammo_ready_at - now())) end
        local hint = "[" .. tostring(A.WHEEL_KEY_OF[idx]) .. (A.WHEEL_DPAD[idx] and (" / " .. A.WHEEL_DPAD[idx]) or "") .. "]"
        local active = (o.key == "follow" and grace.order_move == 1)
            or (o.key == "hold" and grace.order_move == 2 and grace.hold_kind == "hold")
            or (o.key == "goto" and grace.order_move == 2 and grace.hold_kind == "goto")
            or (o.key == "guard" and grace.order_move == 2 and grace.hold_kind == "guard")
            or (o.key == "attack" and grace.order_move == 3)
            or (o.key == "fire" and grace.order_fire == 2)
        local col = (grace.wheel_pick == idx) and 0xFF33DDFF or (active and 0xFF66FF88 or 0xFFEEEEEE)
        if grace.wheel_pick == idx then pcall(draw.filled_circle, px, py + 6, 30, 0x5533DDFF, 20) end
        pcall(draw.text, hint .. "\n" .. lbl, px - 40, py - 10, col)
    end
end

function A.draw_floor_ring(center, radius, color)
    local prev = nil
    for i = 0, 24 do
        local a = i / 24 * 2 * math.pi
        local okp, sp = pcall(draw.world_to_screen, Vector3f.new(center.x + math.cos(a) * radius, center.y + 0.05, center.z + math.sin(a) * radius))
        if okp and sp and prev then pcall(draw.line, prev.x, prev.y, sp.x, sp.y, color) end
        prev = (okp and sp) or nil
    end
end

re.on_frame(function()
    local t_now = now()
    if cfg.show_tag and grace.state == "ready" and grace.pos and grace.visible then
        local pname = grace.profile.label
        local ord = grace.order_fire == 2 and " | Hold Fire"
            or (grace.order_move == 2 and (grace.hold_kind == "goto" and " | Go There"
                or (grace.hold_kind == "guard" and " | Guard" or " | Hold")) or (grace.order_move == 3 and " | Attack" or ""))
        local head = (grace.joints["Head_0"] or grace.joints["Head"]) and (grace.joints["Head_0"] or grace.joints["Head"]):call("get_Position")
            or (grace.pos + Vector3f.new(0, 1.72, 0))
        local anchor = head + Vector3f.new(0, 0.25, 0)
        if cfg.invincible then
            local status = grace.grab_state == "struggle" and "Grabbed - Invincible"
                or (grace.grab_state == "cancel" and "Breaking Free"
                or ((grace.grab_state == "melee" or grace.grab_state == "melee_upper") and "Melee" or "Invincible"))
            pcall(draw.world_text, string.format("%s [%s%s]", pname, status, ord), anchor, 0xFF88FFAA)
        else
            local ratio = math.max(0, math.min(1, grace.hp / math.max(1, cfg.max_hp)))
            local bars = math.floor(ratio * 10 + 0.5)
            local bar_str = string.rep("|", bars) .. string.rep(".", 10 - bars)
            local label = grace.dead and string.format("%s [DOWN] hold F / A next to them to help up%s", pname,
                    grace.revive_t > 0 and string.format(" (%d%%)", math.floor(100 * grace.revive_t / math.max(0.1, cfg.revive_hold))) or "")
                or string.format("%s [%d/%d HP] [%s]%s", pname, math.floor(grace.hp), cfg.max_hp, bar_str, ord)
            local col = grace.dead and 0xFF4444FF or (ratio > 0.55 and 0xFF66FF88 or (ratio > 0.25 and 0xFF44CCFF or 0xFF4455FF))
            pcall(draw.world_text, label, anchor, col)
            draw_world_hp_bar(anchor, ratio)
        end
    end
    draw_command_wheel()
    if cfg.order_markers and grace.state == "ready" and grace.order_move == 2 and grace.hold_pos and not player.in_cutscene then
        local col = grace.hold_kind == "guard" and 0xFF33CCFF or 0xFF66FF88
        A.draw_floor_ring(grace.hold_pos, grace.hold_kind == "guard" and 4.0 or 0.6, col)
        local lbl = grace.hold_kind == "guard" and "GUARD" or (grace.hold_kind == "goto" and "GO THERE" or "HOLD")
        pcall(draw.world_text, lbl, grace.hold_pos + Vector3f.new(0, 0.35, 0), col)
    end
    if t_now < grace.voice_until and grace.voice_text ~= "" then
        if grace.pos and grace.visible then
            local head = (grace.joints["Head_0"] or grace.joints["Head"]) and (grace.joints["Head_0"] or grace.joints["Head"]):call("get_Position")
                or (grace.pos + Vector3f.new(0, 1.72, 0))
            pcall(draw.world_text, grace.voice_text, head + Vector3f.new(0, 0.42, 0), 0xFF66EEFF)
        end
    end
    if t_now < grace.toast_until and grace.toast_text ~= "" then
        local ok_ds, ds = pcall(imgui.get_display_size)
        local cx = (ok_ds and ds) and (ds.x * 0.5 - 95) or 860
        pcall(draw.filled_rect, cx - 10, 48, 250, 28, 0xCC11161E)
        pcall(draw.outline_rect, cx - 10, 48, 250, 28, 0xEE88FFAA)
        pcall(draw.text, grace.toast_text, cx, 55, 0xFF88FFAA)
    end
end)

re.on_script_reset(function()
    destroy_grace()
end)

re.on_draw_ui(function()
    if not imgui.tree_node("AI Partner: Grace & Leon (Campaign + LMD)") then return end
    local changed = false
    local c

    c, cfg.lmd_stage = imgui.combo("LMD Stage", cfg.lmd_stage, LMD_STAGES); changed = changed or c
    if imgui.button("Launch Leon Must Die (LMD)") then
        schedule_lmd_launch(LMD_STAGES[cfg.lmd_stage] or "Chap1_10")
    end
    imgui.same_line()
    local inv_btn = cfg.invincible and "Disable Invincibility (Show HP)" or "Enable Invincibility"
    if imgui.button(inv_btn) then
        cfg.invincible = not cfg.invincible
        if cfg.invincible then
            revive_grace()
        else
            grace.hp = cfg.max_hp
            grace.dead = false
        end
        changed = true
    end
    if not cfg.invincible then
        imgui.same_line()
        if imgui.button("Revive / Heal Partner") then
            revive_grace()
        end
        local ratio = math.max(0, math.min(1, grace.hp / math.max(1, cfg.max_hp)))
        pcall(imgui.progress_bar, ratio, Vector3f.new(-1, 16, 0),
            string.format("%s HP: %d / %d%s", grace.profile.label, math.floor(grace.hp), cfg.max_hp, grace.dead and " (DOWN)" or ""))
    end
    imgui.separator()

    c, cfg.enabled = imgui.checkbox("Enabled", cfg.enabled); changed = changed or c
    c, cfg.mode_scope = imgui.combo("Active Modes", cfg.mode_scope, MODE_SCOPE_LABELS); changed = changed or c
    c, cfg.partner_mode = imgui.combo("Partner Character", cfg.partner_mode, PARTNER_MODE_LABELS); changed = changed or c
    c, cfg.ai_personality = imgui.combo("AI Personality", cfg.ai_personality, PERSONALITY_LABELS); changed = changed or c
    local t_ui = now()
    if imgui.button("Follow [F5]") then set_order_move(1, t_ui) end
    imgui.same_line()
    if imgui.button("Hold Pos [F6]") then set_order_move(2, t_ui) end
    imgui.same_line()
    if imgui.button("Attack Target [F7]") then set_order_move(3, t_ui) end
    imgui.same_line()
    if imgui.button((grace.order_fire == 2 and "Free Fire [F8]" or "Hold Fire [F8]")) then toggle_hold_fire(t_ui) end
    imgui.same_line()
    if imgui.button("Heal Me [F9]") then A.request_heal(t_ui, true) end
    if imgui.button("Reload Me [F10]") then A.request_ammo(t_ui, true) end
    imgui.same_line()
    if imgui.button("Go There [G+7]") then A.order_go_there(t_ui) end
    imgui.same_line()
    if imgui.button("Guard Area [G+8]") then A.order_guard(t_ui) end
    imgui.separator()
    local prev_inv = cfg.invincible
    c, cfg.invincible = imgui.checkbox("Invincible Partner (no death)", cfg.invincible)
    if c then
        changed = true
        if cfg.invincible then
            revive_grace()
        elseif prev_inv then
            grace.hp = cfg.max_hp
            grace.dead = false
        end
    end
    c, cfg.max_hp = imgui.slider_int("Partner Max HP (when mortal)", cfg.max_hp, 200, 3000)
    if c then
        changed = true
        if cfg.invincible or grace.hp > cfg.max_hp then grace.hp = cfg.max_hp end
    end
    c, cfg.combat_enabled = imgui.checkbox("Combat (aim, shoot & melee)", cfg.combat_enabled); changed = changed or c
    c, cfg.melee_enabled = imgui.checkbox("Close-range melee & stagger finishers", cfg.melee_enabled); changed = changed or c
    c, cfg.stealth_assist = imgui.checkbox("Stealth respect in Campaign (hold fire if undetected)", cfg.stealth_assist); changed = changed or c
    local aggro_idx = math.max(0, math.min(4, cfg.aggro_level)) + 1
    c, aggro_idx = imgui.combo("Enemy attention on Partner", aggro_idx, A.AGGRO_LABELS)
    if c then cfg.aggro_level = aggro_idx - 1; changed = true end
    c, cfg.zombies_can_grab = imgui.checkbox("Zombies can grab Partner", cfg.zombies_can_grab); changed = changed or c
    c, cfg.use_motion = imgui.checkbox("Native RE9 3-layer & facial animations", cfg.use_motion); changed = changed or c
    c, cfg.use_navmesh = imgui.checkbox("NavMesh pathfinding (via.navigation)", cfg.use_navmesh); changed = changed or c
    c, cfg.use_trail = imgui.checkbox("Follow player footsteps trail fallback", cfg.use_trail); changed = changed or c
    c, cfg.dodge_player_fire = imgui.checkbox("Dodge player's line of fire", cfg.dodge_player_fire); changed = changed or c
    c, cfg.no_orbit = imgui.checkbox("Stay calm nearby (don't revolve behind player)", cfg.no_orbit); changed = changed or c
    c, cfg.partner_ladders = imgui.checkbox("Enable ladder climbing / descending", cfg.partner_ladders); changed = changed or c
    c, cfg.smart_warp = imgui.checkbox("Teleport only out of view (catch-up & unstuck)", cfg.smart_warp); changed = changed or c
    c, cfg.rescue_player = imgui.checkbox("Rescue you from grabs", cfg.rescue_player); changed = changed or c
    c, cfg.ai_mirror = imgui.checkbox("Raise gun when you aim", cfg.ai_mirror); changed = changed or c
    c, cfg.strong_tactics = imgui.checkbox("Strong enemy tactics (headshots, back off until staggered)", cfg.strong_tactics); changed = changed or c
    if cfg.strong_tactics then
        c, cfg.strong_hp = imgui.slider_int("Strong enemy: max HP at least", cfg.strong_hp, 1000, 20000); changed = changed or c
    end
    c, cfg.partner_ammo = imgui.combo("Partner ammo", cfg.partner_ammo, { "Infinite", "Limited (knife when empty)" }); changed = changed or c
    if cfg.partner_ammo == 2 then
        c, cfg.partner_ammo_max = imgui.slider_int("Partner spare rounds", cfg.partner_ammo_max, 12, 300); changed = changed or c
        imgui.text(string.format("Spare rounds now: %d", grace.ammo_reserve))
        imgui.same_line()
        if imgui.button("Give Partner Ammo") then A.give_partner_ammo(t_ui) end
    end
    c, cfg.ammo_player = imgui.checkbox("Partner drops ammo for you (Reload Me: F10 / G+6)", cfg.ammo_player); changed = changed or c
    if cfg.ammo_player then
        c, cfg.ammo_cooldown = imgui.slider_int("Ammo drop cooldown (s)", cfg.ammo_cooldown, 15, 300); changed = changed or c
    end
    if not cfg.invincible then
        c, cfg.revive_hold = imgui.slider_float("Help up: hold Interact (s)", cfg.revive_hold, 0.3, 4.0, "%.1f"); changed = changed or c
        c, cfg.revive_hp_pct = imgui.slider_int("Partner HP after help up (%)", cfg.revive_hp_pct, 10, 100); changed = changed or c
        c, cfg.self_revive = imgui.slider_int("Partner gets up alone after (s, 0 = never)", cfg.self_revive, 0, 180); changed = changed or c
    end
    c, cfg.command_hotkeys = imgui.checkbox("Keyboard Orders (Hold G + 1-8 & F5-F10)", cfg.command_hotkeys); changed = changed or c
    c, cfg.wheel_slow = imgui.checkbox("Slow time while the command wheel is open", cfg.wheel_slow); changed = changed or c
    c, cfg.wheel_invert_y = imgui.checkbox("Command wheel: flip right stick up / down", cfg.wheel_invert_y); changed = changed or c
    c, cfg.order_markers = imgui.checkbox("Order markers on the floor (Hold / Go There / Guard)", cfg.order_markers); changed = changed or c
    c, cfg.gamepad_commands = imgui.checkbox("Controller Orders (RE5/RE6 D-Pad style)", cfg.gamepad_commands); changed = changed or c
    if cfg.gamepad_commands then
        c, cfg.gamepad_combo = imgui.combo("Controller Order Binding", cfg.gamepad_combo, {
            "LB + D-Pad (Up/Down/Right/Left)",
            "L3 (Left Stick) + D-Pad",
            "Hold D-Pad (0.35s)",
            "D-Pad Instant Tap",
        }); changed = changed or c
    end
    c, cfg.sound_fx = imgui.checkbox("Combat, footstep & response audio FX", cfg.sound_fx); changed = changed or c
    c, cfg.footstep_sounds = imgui.checkbox("Partner footstep sounds", cfg.footstep_sounds); changed = changed or c
    c, cfg.heal_player = imgui.checkbox("Partner heals you (Heal Me: F9 / G+5 / LB+RB)", cfg.heal_player); changed = changed or c
    if cfg.heal_player then
        c, cfg.heal_auto = imgui.checkbox("Auto-heal when your HP is low", cfg.heal_auto); changed = changed or c
        c, cfg.heal_threshold = imgui.slider_int("Auto-heal at HP (%)", cfg.heal_threshold, 10, 80); changed = changed or c
        c, cfg.heal_amount = imgui.slider_int("Heal amount (% of max HP)", cfg.heal_amount, 10, 100); changed = changed or c
        c, cfg.heal_cooldown = imgui.slider_int("Heal cooldown (s)", cfg.heal_cooldown, 10, 180); changed = changed or c
    end
    c, cfg.los_check = imgui.checkbox("Line-of-sight check", cfg.los_check); changed = changed or c
    c, cfg.show_tag = imgui.checkbox("Show world name / HP tag", cfg.show_tag); changed = changed or c
    local cat_ui = get_costume_catalog(grace.profile)
    if cfg.costume > #cat_ui.labels then cfg.costume = 1 end
    c, cfg.costume = imgui.combo("Partner costume", cfg.costume, cat_ui.labels); changed = changed or c
    if grace.profile_key == "grace" then
        c, cfg.hair_strands = imgui.checkbox("Enable Hair Strands across Grace outfits", cfg.hair_strands); changed = changed or c
    end
    local _, wlist = get_weapon_choice(grace.profile)
    local wlabels = {}
    for wi, we in ipairs(wlist) do wlabels[wi] = we.label end
    if grace.profile_key == "grace" then
        if cfg.grace_weapon > #wlabels then cfg.grace_weapon = 1 end
        c, cfg.grace_weapon = imgui.combo("Grace Weapon", cfg.grace_weapon, wlabels); changed = changed or c
    else
        if cfg.leon_weapon > #wlabels then cfg.leon_weapon = 1 end
        c, cfg.leon_weapon = imgui.combo("Leon Weapon", cfg.leon_weapon, wlabels); changed = changed or c
    end
    c, cfg.muzzle_flash_scale = imgui.slider_float("Muzzle flash brightness", cfg.muzzle_flash_scale, 0.0, 1.0, "%.2f"); changed = changed or c
    c, cfg.leash_radius = imgui.slider_float("Max roam radius from player (m)", cfg.leash_radius, 5.0, 22.0, "%.1f"); changed = changed or c
    c, cfg.lead_distance = imgui.slider_float("Scout distance ahead (m)", cfg.lead_distance, 1.0, 8.0, "%.1f"); changed = changed or c
    c, cfg.engage_range = imgui.slider_float("Engage range (m)", cfg.engage_range, 5.0, 30.0, "%.1f"); changed = changed or c
    c, cfg.fire_interval = imgui.slider_float("Burst pause interval (s)", cfg.fire_interval, 0.25, 3.0, "%.2f"); changed = changed or c
    c, cfg.shot_damage = imgui.slider_int("Shot damage", cfg.shot_damage, 25, 1000); changed = changed or c
    c, cfg.melee_damage = imgui.slider_int("Melee / finisher damage", cfg.melee_damage, 50, 1500); changed = changed or c

    if changed then save_cfg() end

    if imgui.button("Respawn Partner") then
        if should_be_active() then request_respawn() end
    end
    imgui.same_line()
    if imgui.button("Teleport Partner to Player") and grace.state == "ready" and player.pos then
        grace.pos = compute_vanguard_spot()
        grace.strand_reset = 3
    end

    imgui.separator()
    imgui.text(string.format("Player: %s | Partner: %s | Chapter: %s | LMD: %s | Cutscene: %s",
        player.kind ~= "" and player.kind or "none",
        grace.profile.label,
        player.chapter ~= "" and player.chapter or "none",
        tostring(player.is_lmd),
        tostring(player.in_cutscene)))
    imgui.text(string.format("State: %s (%d parts, mot=%s, nav=%s, trail=%d, %.2f ms/f)",
        grace.state, #grace.parts, tostring(grace.mot_ready), tostring(grace.nav_active), #player.trail, grace.tick_ms))
    imgui.text(string.format("Order: %s (%s) | Target: %s | Action: %s | Grabs: %d",
        (grace.order_move == 2 and grace.hold_kind == "goto" and "Go There")
            or (grace.order_move == 2 and grace.hold_kind == "guard" and "Guard Area")
            or ORDER_LABELS[grace.order_move] or "Follow",
        grace.order_fire == 2 and "Hold Fire" or "Free Fire",
        grace.target_id, grace.grab_state, grace.grabs_survived))
    imgui.text(string.format("Assist: %d heals | %d ammo drops | %d rescues | %d teleports | crumbs: reframework/data/%s",
        grace.heals_given, grace.ammo_given, grace.rescues, grace.warps, A.CRUMBS_FILE))
    imgui.text(string.format("Stats: %d shots (%d/%d clip) | %d melee | %d kills | %s",
        grace.shots_fired, grace.shots_in_clip, cfg.clip_size, grace.melee_hits, grace.kills,
        cfg.invincible and "Invincible: ON" or string.format("HP: %d/%d", math.floor(grace.hp), cfg.max_hp)))
    imgui.tree_pop()
end)

_G.grace_partner_lmd = {
    cfg = cfg,
    player = player,
    grace = grace,
    respawn = request_respawn,
    destroy = destroy_grace,
    launch_lmd = schedule_lmd_launch,
    revive = revive_grace,
    damage = apply_grace_damage,
    set_order = set_order_move,
    toggle_hold_fire = toggle_hold_fire,
    heal = A.request_heal,
    ammo = A.request_ammo,
    go_there = A.order_go_there,
    guard = A.order_guard,
    version = MOD_VERSION,
    crumb = crumb,
}
_G.re9_ai_partner = _G.grace_partner_lmd
