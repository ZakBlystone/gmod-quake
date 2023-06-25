module("quake2", package.seeall)

current_session = {
    skill = SKILL_HARD,--SKILL_HARDPLUS,
    deathmatch = 0,
    coop = 1,
    singleplayer = 0,
    dmflags = 0,
    coop_pickup_weapons = 1,
    disable_computer = true,
    serverflags = 0xFF,
}

function session_get()

    return current_session

end