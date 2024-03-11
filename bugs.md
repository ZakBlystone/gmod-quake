## General Game Bugs
- fall damage not routed through T_Damage
- bullet traces can hit bolts
- dead enemies will randomly impulse after animation plays impulse seems based on last velocity vector from T_Damage
- "door opened elsewhere" messages showing up when pressing buttons
- dropping boxes on enemies doesn't kill them, no 'blocking' functionality
- func_train hitches on each path_corner
- conveyor belts hitch when moving
- explosions do damage through walls
- some on-screen messages aren't showing up, but sound plays
- possible bug? mutant clips through ceilings on jump (seen in jail5), might happen in vanilla q2 tho
- dead enemies do not persist, when returning to map they all respawn
- moving brush entities phase through blocking entities (player / monsters)
  - monsters that need to be pushed up into position by brushes affected by this (ex. flyers in fact2)
- newline character (\n) appears in some messages (seen in fact2)
- explosive damage does not propagate to other explosives sometimes
- doors are not "teamed" properly (ex. left door does not auto-open right door)
- enemy AI path-finding doesn't work correctly
- enemies aren't always alerted to player when they should be
- enemies can walk in-air sometimes (move code not finished)
- enemies can sight player through walls
- parasite not playing sight sound sometimes

### Multiplayer
- entities do not interpolate angles correctly


## Rendering Bugs
- flashlight does not illuminate some level surfaces
- monsters will sometimes teleport around as they enter PVS due to interpolation issues
- gibs will not settle sometimes and continue spinning in-place
- sometimes being underwater will cause above-water world to not render
- sometimes translucents do not sort properly against entities / world

## Level Specific Bugs
##### base3.bsp
- initial computer (F1) text is malformed
##### bunk1.bsp
- floater should come down to attack player but doesn't
##### ware2.bsp
- powercubes are spawned in sockets when they shouldn't be
- spiral-stair does not do step interpolation when player walks on it
##### cool1.bsp
- grating should not be passable, but player bounds small enough to fall through
##### lab.bsp
- first forcefield is not translucent and seems to not be UV'd properly
##### mine1.bsp
- able to use elevator when machinery is off
- whatever texture the ground is, it's translucent
##### mine4.bsp
- floaters immediately fall into the lava
##### train.bsp
- water rendering issues
##### city1.bsp
- crash when opening mission computer on city1, perhaps a infinite loop?
##### hangar2.bsp
- **PROGRESSION BLOCKER:** wind tunnel not implemented yet
##### strike.bsp
- **PROGRESSION BLOCKER:** airstrike logic not implemented yet
##### fact2.bsp
- a lot of the theatrics rely on spawning logic that is not implemented yet
- soldiers not being moved by func doors in the processing machine

## Door Collision Bug Roundup
- base2.bsp (x4): all doors work (doors are playerclip / monsterclip / detail)
- base3.bsp (x1): all doors work
- train.bsp (x3): all doors are BROKEN [NO COLLISION WITH PLAYER] (probe fails because monsterclip / detail)
- bunk1.bsp (x2): all doors work
- ware1.bsp (x4): all doors work
- ware2.bsp (x1): all doors work
- jail3.bsp (x1): all doors are BROKEN [NO COLLISION WITH PLAYER] (probe fails all mask)
- jail4.bsp (x13): all doors work
- jail5.bsp (x3): all doors work (doors are playerclip / detail)
- mine3.bsp (x9): all doors work
- mine4.bsp (x6): all doors work
- fact1.bsp (x9): all doors work
- power2.bsp (x1): all doors work (doors are playerclip / monsterclip / detail)
- cool1.bsp (x1): all doors work (doors are playerclip / monsterclip / detail)
- waste1.bsp (x2): all doors work (doors are playerclip / monsterclip / detail)
- waste2.bsp (x1): all doors are BROKEN [NO COLLISION WITH PLAYER] (probe fails all mask)
- space.bsp (x4): all doors work
- lab.bsp (x4): all doors work
- hangar2.bsp (x4): all doors are BROKEN [NO COLLISION WITH PLAYER] (probe fails because monsterclip / detail)
- command.bsp (x4): all doors work (doors are playerclip / monsterclip / detail)
- city1.bsp (x3): all doors work
- city3.bsp (x1): all doors work
- boss1.bsp (x12): all doors work
- boss2.bsp (x2): all doors work (doors are playerclip / monsterclip / detail)

```
for some reason, remapping contents of some brushes in the 
root model affects door collision contents???

could this be some runtime ivp thing?
maybe brushes aren't indexed properly from leafs?
perhaps something wrong with the leafbrushes array?
this bug seems to affect the entire map, not just particular doors
```

## Not Implemented Yet
### Powerups:
- quad damage
- silencer
- enviro-suit
- rebreather
- power screen
- invulnerability

### Weapons:
- chaingun
- grenade
- grenade launcher
- hyperblaster
- railgun
- BFG10k

### Misc Entities
- insane
- earthquake

### Enemies
- jorg
- makron

## Fixed Stuff
- bandolier cannot be picked up [FIXED]
- medic gets way too close to heal targets (stands on top) [FIXED]
- buttons can be pressed multiple times when they shouldn't [FIXED]
- enemies shoot eachother a lot [FIXED]
- key in base3 does not rise with platform [FIXED]
- beams stick after map cleanup [FIXED]
- really weird bug in base3 where gunner is in one place but shooting from another [FIXED]
- same thing with flyers, some of them would not render even [FIXED]
  - this might be specific to late-spawning monsters [FIXED]
- all buttons are shootable? [FIXED]
- spiral-stair on ware2 doesn't line up [FIXED]
- trigger_elevator, needed for mine2 [DONE]
- func_door_rotating, needed for fact1 [DONE]
- exploding box puzzle in ware2 is non-solid [FIXED]
- Grenades pickup doesn't remove properly [FIXED]
- rotating door on ware1 is broken again [FIXED]
- explosions on grenades + flyers need to be updated [FIXED]
- rotating doors freeze player when stood on [FIXED]
 - turns out this is because SENTs don't like being brushes, need an analog to make this work [FIXED]
 - FUNC_DOOR HACK!
- moving lava on fact1 does not exist, need q2_func_water to work for this [FIXED]
- grenade damage not working? [FIXED]
- misc_deadsoldier pop-in on jail3 in the cave area, some weird PVS issue [FIXED]
- brush entities do not have physics meshes [FIXED]
- weird BSP visleaf? issue on mine2 near drill [FIXED]
- physics impulses from q2 weapons are insane [FIXED]
- trigger on plat in fact2 is not working properly [FIXED]
- areaportals seem to break randomly, works fine on first transcode, then breaks on changelevel to same map??? [FIXED]
- blaster bolt have wierd trajectories when fired close to a wall or floor [FIXED]
- shooting tank too close causes shots to go through it [FIXED]
  - turns out this is THE SAME as the blaster bug [FIXED]
- rotation on tank machinegun attack is sometimes incorrect [FIXED]
- forcefield buttons in jail2 don't seem to work [FIXED]
 - turns out this is because player bounding box is colliding with sloped walls [FIXED]
 - items block weapon traces (shotgun) [FIXED]
 - assert failed on base3 at key area, gunner was shooting at glass while parasite started to attack [FIXED]
 - in city1, there is a secret explodable which errors due to nil delay (q2_target_explosion) [FIXED]
 - texture misalignment on wall next to lava bridge in bunk1 [FIXED]
 - bolts not interpolated correctly [FIXED]
 - func_walls make player stutter when walked on [FIXED]
 - Machinegun when held down will not stop if ammo runs out [FIXED]