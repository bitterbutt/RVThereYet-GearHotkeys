-- GearHotkeys mod for RV There Yet?

local LOG_PREFIX = "[GearHotkeys] "
local function Log(msg)
    print(LOG_PREFIX .. tostring(msg) .. "\n")
end

-- Verbose debug logging toggle (set to true for detailed logs)
local VerboseLogging = false
local function VLog(msg)
    if VerboseLogging then Log(msg) end
end

-- Constants
local SHIFT_PARK = 0
local SHIFT_REVERSE = 1
local SHIFT_NEUTRAL = 2
local SHIFT_DRIVE = 3

-- Cached context (auto-refresh on invalid)
local Ctx = {
    Player = nil,
    Vehicle = nil,
    GearBox = nil,
}

local function RefreshContext()
    local PC = FindFirstOf("PlayerController")
    if PC and PC:IsValid() then Ctx.Player = PC end

    local Veh = nil
    if Ctx.Player and Ctx.Player:IsValid() then
        local ok, pawn = pcall(function() return Ctx.Player.AcknowledgedPawn end)
        if ok and pawn and pawn:IsValid() then Veh = pawn end
        if not Veh then
            ok, pawn = pcall(function() return Ctx.Player.Pawn end)
            if ok and pawn and pawn:IsValid() then Veh = pawn end
        end
        if Veh and Veh:IsValid() then
            if Veh:IsA("AVS_Vehicle_C") or Veh:IsA("AVehicleSystemBase") then
                Ctx.Vehicle = Veh
            end
        end
    end
    if not (Ctx.Vehicle and Ctx.Vehicle:IsValid()) then
        Veh = FindFirstOf("AVS_Vehicle_C")
        if Veh and Veh:IsValid() then Ctx.Vehicle = Veh end
    end

    -- Gearbox
    local GB = FindFirstOf("RGGearBox")
    if GB and GB:IsValid() then Ctx.GearBox = GB end
end

local function GetPlayerVehicle()
    if not (Ctx.Vehicle and Ctx.Vehicle:IsValid()) then RefreshContext() end
    return (Ctx.Vehicle and Ctx.Vehicle:IsValid()) and Ctx.Vehicle or nil
end

local function GetGearBoxFromVehicle(Veh)
    if not (Ctx.GearBox and Ctx.GearBox:IsValid()) then RefreshContext() end
    return (Ctx.GearBox and Ctx.GearBox:IsValid()) and Ctx.GearBox or nil
end

-- Utils
local function IsClutchDownGame()
    local Veh = GetPlayerVehicle()
    if not (Veh and Veh:IsValid()) then return nil end
    local GB = GetGearBoxFromVehicle(Veh)
    if not GB then return nil end
    local ok, result = pcall(function() return GB:IsClutchDown() end)
    if ok then
        -- Some UE4SS bindings may wrap booleans; coerce to Lua boolean
        return not not result
    else
        -- If direct call failed, try via ProcessEvent path
        local ok2, res2 = pcall(function()
            return GB:Call("/Script/Ride.RGGearBox:IsClutchDown")
        end)
        if ok2 then return not not res2 end
    end
    return nil
end

-- Update the HUD to display the current gear
local function UpdateShifterHUD(gearNum)
    local Veh = GetPlayerVehicle()
    if not (Veh and Veh:IsValid()) then return end
    local GB = GetGearBoxFromVehicle(Veh)
    if not GB then return end

    local okUpdate, errUpdate = pcall(function()
        GB:Server_SetCurrentGear(gearNum)
    end)
    if okUpdate then
        VLog("Updated HUD to display gear " .. tostring(gearNum))
    else
        VLog("Failed to update HUD: " .. tostring(errUpdate))
    end
end

local function SetManualGearSafe(gearNum)
    local Veh = GetPlayerVehicle()
    if not (Veh and Veh:IsValid()) then
        VLog("No player vehicle found; cannot set gear")
        return
    end
    -- Ensure shifter is in Drive/CurrentGear mode (value 3) before setting a manual gear
    local okShift, errShift = pcall(function() Veh:RPC_Server_Shifter(SHIFT_DRIVE) end)
    if not okShift then
        VLog("RPC_Server_Shifter(3) failed before SetManualGear: " .. tostring(errShift))
        local okSet, errSet = pcall(function() Veh:SetShifterPosition(SHIFT_DRIVE) end)
        if not okSet then
            VLog("SetShifterPosition(3) failed before SetManualGear: " .. tostring(errSet))
        else
            VLog("Shifter set to Drive/CurrentGear (3) via SetShifterPosition")
        end
    else
        VLog("Shifter set to Drive/CurrentGear (3) via RPC")
    end
    local ok, err = pcall(function()
        Veh:SetManualGear(gearNum)
    end)
    if not ok then
        Log("SetManualGear failed: " .. tostring(err))
    else
        VLog("Set gear to " .. tostring(gearNum))
        UpdateShifterHUD(gearNum)
    end
end

local function SetReverseSafe()
    local Veh = GetPlayerVehicle()
    if not (Veh and Veh:IsValid()) then
        VLog("No player vehicle found; cannot set reverse")
        return
    end
    VLog("Attempting to shift to reverse with pre-gear...")

    -- Step 1: Ensure we're in Drive/CurrentGear (3) so SetManualGear applies
    local okShiftDrive, errShiftDrive = pcall(function() Veh:RPC_Server_Shifter(3) end)
    if not okShiftDrive then
        VLog("RPC_Server_Shifter(3) before pre-gear failed: " .. tostring(errShiftDrive))
        local okSetDrive, errSetDrive = pcall(function() Veh:SetShifterPosition(3) end)
        if not okSetDrive then
            VLog("SetShifterPosition(3) before pre-gear failed: " .. tostring(errSetDrive))
        else
            VLog("Shifter set to Drive/CurrentGear (3) via SetShifterPosition prior to pre-gear")
        end
    else
        VLog("Shifter set to Drive/CurrentGear (3) via RPC prior to pre-gear")
    end

    -- Step 2: Pre-select first gear to maximize reverse torque (game seems to use prior gear)
    local okPreGear, errPreGear = pcall(function() Veh:SetManualGear(1) end)
    if not okPreGear then
        VLog("Pre-selecting gear 1 before reverse failed: " .. tostring(errPreGear))
    else
        VLog("Pre-selected manual gear 1 before reverse")
    end

    -- Step 3: Shift to Reverse
    local reverseValue = SHIFT_REVERSE
    VLog("Shifting to Reverse with ShifterPositions value " .. tostring(reverseValue))
    local okRev, errRev = pcall(function() Veh:RPC_Server_Shifter(reverseValue) end)
    if not okRev then
        VLog("RPC_Server_Shifter(" .. tostring(reverseValue) .. ") failed: " .. tostring(errRev))
        local okSetRev, errSetRev = pcall(function() Veh:SetShifterPosition(reverseValue) end)
        if not okSetRev then
            Log("SetShifterPosition(" .. tostring(reverseValue) .. ") failed: " .. tostring(errSetRev))
        else
            VLog("Set shifter position to Reverse (" .. tostring(reverseValue) .. ")")
            UpdateShifterHUD(-1)
        end
    else
        VLog("Shifted to Reverse via RPC")
        UpdateShifterHUD(-1)
    end
end

local function SetNeutralSafe()
    local Veh = GetPlayerVehicle()
    if not (Veh and Veh:IsValid()) then
        Log("No player vehicle found; cannot set neutral")
        return
    end
    local neutralValue = SHIFT_NEUTRAL
    VLog("Attempting to shift to neutral (value " .. tostring(neutralValue) .. ")...")
    local ok, err = pcall(function() Veh:RPC_Server_Shifter(neutralValue) end)
    if not ok then
        VLog("RPC_Server_Shifter(" .. tostring(neutralValue) .. ") failed: " .. tostring(err))
        local ok2, err2 = pcall(function() Veh:SetShifterPosition(neutralValue) end)
        if not ok2 then
            Log("SetShifterPosition neutral failed: " .. tostring(err2))
        else
            VLog("Set shifter position to neutral")
            UpdateShifterHUD(0)
        end
    else
        VLog("Shifted to Neutral via RPC")
        UpdateShifterHUD(0)
    end
end

local function IsClutchActive()
    local clutch = IsClutchDownGame()
    if clutch == nil then
        VLog("Clutch state unavailable (no gearbox); blocking action")
        return false
    end
    return clutch
end

local function GetCurrentGear()
    local Veh = GetPlayerVehicle()
    if not (Veh and Veh:IsValid()) then return nil end
    local GB = GetGearBoxFromVehicle(Veh)
    if not GB then return nil end
    local ok, gear = pcall(function() return GB.CurrentGear end)
    if ok and gear then return gear end
    return nil
end

local function ShiftUp()
    local current = GetCurrentGear()
    if not current then
        VLog("Cannot shift up: no current gear available")
        return
    end
    local next = current + 1
    if next > 5 then next = 5 end
    VLog("Shift up: " .. tostring(current) .. " -> " .. tostring(next))
    SetManualGearSafe(next)
end

local function ShiftDown()
    local current = GetCurrentGear()
    if not current then
        VLog("Cannot shift down: no current gear available")
        return
    end
    local next = current - 1
    if next < 1 then next = 1 end
    VLog("Shift down: " .. tostring(current) .. " -> " .. tostring(next))
    SetManualGearSafe(next)
end

-- Register gear hotkeys
local function RegisterGearHotkeys()
    -- Load config from GearHotkeys/config.lua
    local configPath =
    "../config.lua"
    local cfg = nil
    do
        local ok, res = pcall(function()
            local f = loadfile(configPath)
            return f and f() or nil
        end)
        if ok and res then cfg = res else cfg = nil end
    end

    if cfg and type(cfg.verbose) == "boolean" then
        VerboseLogging = cfg.verbose
    end

    local keyMap = setmetatable({}, {
        __index = function(t, k)
            local ok, v = pcall(function() return Key[k] end)
            if ok then return v end
            return nil
        end
    })

    local bindsCfg = cfg and cfg.binds or {}
    local function keyFrom(name, default)
        local chosen = bindsCfg[name] or default
        local kc = keyMap[chosen]
        if not kc then
            Log(string.format("Invalid key '%s' for %s; falling back to %s", tostring(chosen), tostring(name),
                tostring(default)))
            kc = keyMap[default]
        end
        return kc
    end

    local binds = {
        { keyFrom("gear1", "F1"),     function()
            VLog("Attempt gear 1"); SetManualGearSafe(1)
        end },
        { keyFrom("gear2", "F2"),     function()
            VLog("Attempt gear 2"); SetManualGearSafe(2)
        end },
        { keyFrom("gear3", "F3"),   function()
            VLog("Attempt gear 3"); SetManualGearSafe(3)
        end },
        { keyFrom("gear4", "F4"),    function()
            VLog("Attempt gear 4"); SetManualGearSafe(4)
        end },
        { keyFrom("gear5", "F5"),    function()
            VLog("Attempt gear 5"); SetManualGearSafe(5)
        end },
        { keyFrom("reverse", "FOUR"),   function()
            VLog("Attempt reverse"); SetReverseSafe()
        end },
        { keyFrom("neutral", "FIVE"), function()
            VLog("Attempt neutral"); SetNeutralSafe()
        end },
        { keyFrom("shift_up", "LEFT_MOUSE_BUTTON"), function()
            VLog("Attempt shift up"); ShiftUp()
        end },
        { keyFrom("shift_down", "RIGHT_MOUSE_BUTTON"), function()
            VLog("Attempt shift down"); ShiftDown()
        end },
    }

    for _, entry in ipairs(binds) do
        local keyConst, func = entry[1], entry[2]
        local ok, err = pcall(function()
            RegisterKeyBind(keyConst, function()
                local clutchNow = IsClutchDownGame()
                VLog(string.format("Key hit: %s (clutch=%s)", tostring(keyConst), tostring(clutchNow)))
                if IsClutchActive() then
                    func()
                else
                    VLog("Clutch gating prevented action")
                end
            end)
        end)
        if not ok then Log("RegisterKeyBind failed: " .. tostring(err)) end
    end

    Log("Registered gear hotkeys (hold clutch + F1-F5 / 4=Reverse / 5=Neutral / Left Click=Up / Right Click=Down)")
    if VerboseLogging then VLog("Verbose logging enabled via config") end
end

-- Initialize context then keybinds
RefreshContext()
RegisterGearHotkeys()
