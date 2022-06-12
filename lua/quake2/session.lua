module("quake2", package.seeall)

current_session = {
    skill = SKILL_HARDPLUS,
    deathmatch = 1,
    coop = 0,
    singleplayer = 0,
    dmflags = 0,
    coop_pickup_weapons = 1,
}

function session_get()

    return current_session

end