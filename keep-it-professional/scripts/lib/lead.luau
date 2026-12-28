--!strict
-- One of the two leads: notices when the game moved the number and puts it where the mod wants it.

local TRIES = 3 -- a game that never takes a number is left alone
local IRREDEEMABLE = 3

export type Game = {
    read: (key: number) -> number?,
    set: (key: number, value: number) -> (),
    condition: (key: number) -> number?,
    log: (text: string) -> (),
}

local Lead = {}
Lead.__index = Lead

export type Lead = typeof(setmetatable({} :: { name: string, key: number, value: number?, refused: number, profile: any, game: Game }, Lead))

function Lead.new(name: string, key: number, profile: any, game: Game): Lead
    return setmetatable({ name = name, key = key, value = nil, refused = 0, profile = profile, game = game }, Lead) :: any
end

-- Another save, a loading screen: the next number is a new beginning, not a deed.
function Lead.forget(self: Lead)
    self.value = nil
end

function Lead.watch(self: Lead)
    local game, profile = self.game, self.profile
    local now, before = game.read(self.key), self.value
    self.value = now
    if not now or now == before then
        return
    end
    if not before then
        game.log(string.format("%s: %.1f, %s", self.name, now, profile.level(now)))
        return
    end
    local want = profile.weigh(before, now)
    -- Irredeemable is for good, the game says so, and that stays.
    if math.abs(want - now) < 0.01 or self.refused >= TRIES or game.condition(self.key) == IRREDEEMABLE then
        game.log(string.format("%s: %.1f to %.1f, %s", self.name, before, now, profile.level(now)))
        return
    end
    game.set(self.key, want)
    local got = game.read(self.key)
    self.value = got
    if got and math.abs(got - want) < 0.05 then
        self.refused = 0
        game.log(string.format("%s: %.1f, the game says %.1f, now %.1f, %s", self.name, before, now, want, profile.level(want)))
    else
        self.refused += 1
        game.log(string.format("%s: the game kept %.1f instead of %.1f", self.name, got or now, want))
    end
end

return Lead
