local T = require("vise_test")
local Lead = require("keep-it-professional/lead")
local Profile = require("keep-it-professional/profile")
local GET, SET = "PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_VALUE", "PLAYER::_SET_STORY_CHARACTER_TEMPERAMENT_VALUE"

-- A game that keeps one number, takes or refuses what it is told, and knows the condition.
local function world(value: number, deaf: boolean?)
    local g = { value = value, sets = 0, cond = 0 }
    local lead = Lead.new("Jason", 1, Profile, {
        read = function()
            return g.value
        end,
        set = function(_, v)
            g.sets += 1
            if not deaf then
                g.value = v
            end
        end,
        condition = function()
            return g.cond
        end,
        log = function() end,
    })
    lead:watch()
    return g, function(change: number)
        g.value = math.clamp(g.value + change, -100, 10)
        lead:watch()
        lead:watch() -- a second look must not weigh it again
    end, lead
end
local function near(a: number, b: number)
    assert(math.abs(a - b) < 0.05, `{a} is not {b}`)
end
-- How many deeds of 2 points until the number is reached.
local function deeds(from: number, goal: number): number
    local g, deed = world(from)
    local n = 0
    while g.value > goal + 0.001 and n < 2000 do
        deed(-2)
        n += 1
    end
    return n
end

T.test("a good deed counts double, never above the best", function()
    local g, deed = world(-25)
    deed(3)
    near(g.value, -19)
    g, deed = world(8)
    deed(2)
    near(g.value, 10)
end)

T.test("a bad deed costs half while Professional", function()
    local g, deed = world(0)
    deed(-5)
    near(g.value, -2.5)
end)

T.test("a fall by a whole level becomes a bad deed", function()
    local g, deed = world(5)
    deed(-30)
    near(g.value, 0)
end)

T.test("a rise by a whole level is left alone", function()
    local g, deed = world(-55)
    deed(30)
    near(g.value, -25)
    assert(g.sets == 0)
end)

T.test("a loss that crosses a level is weighed in both", function()
    local g, deed = world(-40)
    deed(-5)
    near(g.value, -41.6) -- 2 points lead to -41, the other 3 count a fifth
end)

T.test("how long it takes to fall", function()
    local hardened, psycho, edge = deeds(0, -11), deeds(0, -71), deeds(-71, -90)
    assert(hardened == 11, `{hardened} deeds to Hardened, the game alone needs 6`)
    assert(psycho >= 115 and psycho <= 118, `{psycho} deeds to Psycho, the game alone needs 36`)
    assert(edge >= 94 and edge <= 97, `{edge} deeds to the edge of Irredeemable, the game alone needs 10`)
end)

T.test("small deeds are not lost", function()
    local g, deed = world(-75)
    for _ = 1, 20 do
        deed(-0.5)
    end
    near(g.value, -76)
end)

T.test("another save is not a deed", function()
    local g, _, lead = world(0)
    lead:forget()
    g.value = -60
    lead:watch()
    assert(g.sets == 0 and g.value == -60)
end)

T.test("Irredeemable stays", function()
    local g, deed = world(-95)
    g.cond = 3
    deed(5)
    assert(g.sets == 0 and g.value == -90)
end)

T.test("a game that refuses is left alone after three tries", function()
    local g, deed = world(0, true)
    for _ = 1, 8 do
        deed(-1)
    end
    assert(g.sets == 3 and g.value == -8)
end)

T.test("the script asks for both leads and waits for loading", function()
    T.reset()
    T.fake("PLAYER::PLAYER_PED_ID", "h", 1)
    T.fake("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_CONDITION", "i32", 0)
    T.fake("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "b", true)
    T.fake(GET, "f32", -60)
    T.wait(200)
    T.fake("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "b", false)
    T.wait(1000)
    T.fake(GET, "f32", 0)
    T.wait(5000)
    T.assert_not_called(SET)
    T.fake(GET, "f32", -4)
    T.wait(200)
    local calls = T.calls(SET, "u32,f32")
    assert(#calls == 2 and calls[1][1] == vise.joaat("jason") and calls[2][1] == vise.joaat("lucia"))
    near(calls[1][2], -2)
end)
