--!strict
-- What a deed is worth. The game keeps a number for Jason and one for Lucia, 10 at best and -100 at worst:
-- above -11 Professional, above -41 Hardened, above -71 Violent, below that Psycho. At -90 Irredeemable comes near.

local Profile = {}

Profile.GAIN = 2 -- good deeds count double

-- How much of a bad deed stays, from the best profile to the worst. Each holds down to its number.
Profile.LOSS = {
    { to = -11, share = 0.5 }, -- Professional
    { to = -41, share = 0.5 }, -- Hardened
    { to = -71, share = 0.2 }, -- Violent
    { to = -100, share = 0.1 }, -- Psycho
}

local BEST, WORST = 10, -100
local DEED = 10 -- the most a single deed is worth. More at once is a fall by a whole level.
local SAME = 0.01

-- Where a number ends up after a loss, level by level.
local function lose(from: number, loss: number): number
    local at = from
    for _, band in Profile.LOSS do
        if at > band.to then
            local room = (at - band.to) / band.share -- what it takes to fall through the rest of this level
            if loss < room then
                return at - loss * band.share
            end
            at, loss = band.to, loss - room
        end
    end
    return WORST
end

-- What the number should be, when the game moved it.
function Profile.weigh(before: number, after: number): number
    local change = after - before
    if math.abs(change) < SAME then
        return after
    elseif change < 0 then
        return math.max(after, lose(before, math.min(-change, DEED)))
    elseif change > DEED then
        return after -- up by a whole level, that is good enough
    end
    return math.min(BEST, before + change * Profile.GAIN)
end

function Profile.level(value: number): string
    return if value > -11 then "Professional" elseif value > -41 then "Hardened" elseif value > -71 then "Violent" else "Psycho"
end

return Profile
