-- AI Partner: Grace & Leon - install check (separate script, so it still reports when the main script fails to start).
-- Shows a small window on the title screen if something in the install is known to cause trouble, once per game start.
-- Settings: REFramework menu (Insert) > Script Generated UI > "AI Partner: install check".

local CHECK_VERSION = "4.3.1" -- must match MOD_VERSION in grace_partner_lmd.lua
local CFG_PATH = "grace_partner_check.json"
local cfg = { popup = true }
-- only read the file once it exists: json.load_file logs an error for a missing file
local function file_exists(name)
    local ok, list = pcall(fs.glob, name:gsub("%.", "\\.") .. "$")
    return ok and type(list) == "table" and #list > 0
end
if file_exists(CFG_PATH) then
    local ok, data = pcall(json.load_file, CFG_PATH)
    if ok and type(data) == "table" and type(data.popup) == "boolean" then cfg.popup = data.popup end
end

local issues = nil      -- list of strings once checked
local started = os.clock()
local popup_open = false
local popup_shown = false

local function has_method(type_name, method_sig)
    local td = sdk.find_type_definition(type_name)
    if td == nil then return false end
    if method_sig == nil then return true end
    return td:get_method(method_sig) ~= nil
end

local function run_checks()
    local list = {}
    local main = _G.grace_partner_lmd
    if (_G.__grace_partner_lmd_duplicates or 0) > 0 then
        list[#list + 1] = "Two copies of the mod are in reframework\\autorun (an old file under another name?). Only one runs; delete the extra file."
    end
    if main == nil then
        list[#list + 1] = "The main script (grace_partner_lmd.lua) didn't start. Check re2_framework_log.txt for a Lua error, or reinstall."
    elseif main.version ~= CHECK_VERSION then
        list[#list + 1] = string.format("Mixed versions: main script %s, install check %s. Extract the whole archive again.",
            tostring(main.version), CHECK_VERSION)
    end
    if fs == nil or re.on_script_reset == nil or draw == nil or draw.world_to_screen == nil then
        list[#list + 1] = "REFramework is too old for this mod. Install the current nightly build."
    end
    local need = {
        { "app.CharacterManager", "get_PlayerContextFast" },
        { "app.HitPoint", "recovery(System.Int32, app.HitPoint.RecoveryFactor)" },
        { "app.MainGameFlowManager", "get_IsOneSideLMode" },
        { "app.GrappleFsmController", nil },
        { "soundlib.SoundContainer", nil },
        { "via.navigation.NavigationSurface", nil },
    }
    local missing = {}
    for _, n in ipairs(need) do
        if not has_method(n[1], n[2]) then missing[#missing + 1] = n[1] .. (n[2] and ("." .. n[2]:match("^[^(]+")) or "") end
    end
    if #missing > 0 then
        list[#list + 1] = "This game version isn't the one the mod was made for (missing: " .. table.concat(missing, ", ")
            .. "). Some features may not work."
    end
    return list
end

-- REFramework's imgui has no bullet_text / text_wrapped: wrap by hand at ~80 characters
local function bullet(msg)
    local line, first = "", true
    for word in msg:gmatch("%S+") do
        if #line > 0 and #line + #word + 1 > 80 then
            imgui.text((first and "- " or "  ") .. line)
            line, first = word, false
        else
            line = (#line > 0) and (line .. " " .. word) or word
        end
    end
    if #line > 0 then imgui.text((first and "- " or "  ") .. line) end
end

local function on_title_screen()
    local cm = sdk.get_managed_singleton("app.CharacterManager")
    local ok, pc = pcall(function() return cm and cm:call("get_PlayerContextFast") end)
    return not ok or pc == nil
end

re.on_frame(function()
    if issues == nil then
        if os.clock() - started < 6.0 then return end -- give the main script time to load
        local ok, res = pcall(run_checks)
        issues = ok and res or { "Install check failed: " .. tostring(res) }
        for _, msg in ipairs(issues) do log.info("[GracePartner check] " .. msg) end
    end
    if not popup_shown and cfg.popup and #issues > 0 and on_title_screen() then
        popup_shown, popup_open = true, true
    end
    if popup_open then
        local still = imgui.begin_window("AI Partner: install check", true, 64) -- 64 = AlwaysAutoResize
        -- end_window must run even if a line fails, or imgui reports "Missing End()"
        pcall(function()
            imgui.text("Found something in the install that can cause trouble:")
            for _, msg in ipairs(issues) do bullet(msg) end
            imgui.spacing()
            if imgui.button("Close") then popup_open = false end
            imgui.same_line()
            if imgui.button("Don't show again") then
                popup_open = false
                cfg.popup = false
                pcall(json.dump_file, CFG_PATH, cfg)
            end
        end)
        imgui.end_window()
        if still == false then popup_open = false end
    end
end)

re.on_draw_ui(function()
    if not imgui.tree_node("AI Partner: install check") then return end
    local c
    c, cfg.popup = imgui.checkbox("Pop-up on the title screen", cfg.popup)
    if c then pcall(json.dump_file, CFG_PATH, cfg) end
    if issues == nil then
        imgui.text("Checking...")
    elseif #issues == 0 then
        imgui.text("No problems found (v" .. CHECK_VERSION .. ").")
    else
        for _, msg in ipairs(issues) do bullet(msg) end
    end
    if imgui.button("Check again") then issues = nil; started = os.clock() - 6.0 end
    imgui.tree_pop()
end)
