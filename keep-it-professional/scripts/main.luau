--!strict
-- Keep It Professional: good deeds count double for the criminal profile, bad ones only in part, and the less the
-- deeper you are. What counts as good or bad, the messages and the story stay the game's.

local Lead = require("@/lead")
local Profile = require("@/profile")

local SETTLE = 3 -- seconds after loading in which numbers may still jump

local function try(name: string, signature: string, ...: any): any
    local ok, answer = pcall(vise.native.call, name, signature, ...)
    return if ok then answer else nil
end

local game = {
    read = function(key: number): number?
        local v = try("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_VALUE", "i32->f32", key)
        return if type(v) == "number" and v == v and v >= -100 and v <= 10 then v else nil
    end,
    set = function(key: number, value: number)
        try("PLAYER::_SET_STORY_CHARACTER_TEMPERAMENT_VALUE", "u32,f32->", key, value)
    end,
    condition = function(key: number): number?
        return try("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_CONDITION", "u32->i32", key)
    end,
    log = function(text: string)
        vise.log("[keep-it-professional] " .. text)
    end,
}

local leads = {
    Lead.new("Jason", vise.joaat("jason"), Profile, game),
    Lead.new("Lucia", vise.joaat("lucia"), Profile, game),
}

local function loading(): boolean
    return try("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "->b") == true or try("PLAYER::PLAYER_PED_ID", "->h") == nil
end

local settle = SETTLE
vise.on_tick(function(dt: number)
    settle = if loading() then SETTLE else math.max(0, settle - dt)
    for _, lead in leads do
        if settle > 0 then
            lead:forget()
        else
            lead:watch()
        end
    end
end)
