## General Game Bugs
- bullet traces can hit bolts
- some on-screen messages aren't showing up, but sound plays
- possible bug? mutant clips through ceilings on jump (seen in jail5), might happen in vanilla q2 tho
- explosive damage does not propagate to other explosives sometimes
- enemy AI path-finding doesn't work correctly
- enemies aren't always alerted to player when they should be
- enemies can sight player through walls
- 4x soldier trap on bunk1 doesn't work sometimes?
- when switching levels last active weapon doesn't deploy
- elevator inside pyramid stopped working after saveload
- p_trace tries to access player bounds before player is ready on map start
- soldiers sometimes go to "stand" state between shots
- mutant charge attack does way too much damage
- some intermission points are outside the map
- computer messages keep reverting when backtracking levels, don't save them for levelstates
- kill counter might be off
- player can use items while dead (and I think they persist across checkpoints?)
- activating items might need debounce
- airout time probably getting messed up by loads (player doesn't gasp breaching water surface)
- looping sounds don't reset on save-load

## Rendering Bugs
- gibs will not settle sometimes and continue spinning in-place
- sometimes being underwater will cause above-water world to not render
- sometimes translucents do not sort properly against entities / world

## Level Specific Bugs
##### bunk1.bsp
- floater should come down to attack player but doesn't
##### ware2.bsp
- spiral-stair does not do step interpolation when player walks on it
- flickering on explode door
##### jail5.bsp
- secret ramp pushes item down into floor
##### mine1.bsp
- check the rocket launcher spawn on mine1, it might be off
##### mine2.bsp
- mine elevator makes no sound
##### mine3.bsp
- gunner starts alerted on map start
- there is some kind of degenerate polygon on the first of 2 crusher doors
##### cool1.bsp
- grating should not be passable, but player bounds small enough to fall through
##### waste1.bsp
- some of the slime is not actually slime (secret area with body armor)
##### waste2.bsp
- flyers are stuck in upper-left hideout after secret area pipe
##### waste3.bsp
- floater comes flying out of envirosuit pipe trap for some reason
##### lab.bsp
- timing on chick trap (t256) causes chick to gib
##### fact1.bsp
- can get stuck on door_rotating in lava room if trying to ride it
##### fact2.bsp
- a lot of the theatrics rely on spawning logic that is not implemented yet
- soldiers not being moved by func doors in the processing machine
- soldier stuck under last oscilating platform causes blocker
##### fact3.bsp
- something's messed up with the lava
##### biggun.bsp
- double-check countdown (I think it went too fast)
##### strike.bsp
- monster_flipper keep suffocating because they go above water :/
- the damn flippers are stuck on eachother doubling-up maybe?

## Bugs in vanilla q2
- parasite not playing sight sound sometimes (first one on base3)
- conveyor belts hitch when moving
- func_train hitches on each path_corner

## Fixed Stuff
- monsters will sometimes teleport around as they enter PVS due to interpolation issues [FIXED]
- flashlight does not illuminate some level surfaces [FIXED]
- unlit ceilings on waste3.bsp (also contents_water???) [FIXED]
- item drops are spawning at origin sometimes (noticable on base2.bsp) [FIXED]
- double crusher doors are doing a LOT of damage, check this [FIXED]
- powercube showed up in co-op in ware2 entry area [FIXED]
- entities do not interpolate angles correctly [FIXED]
- enemies only target first player [FIXED]
- holdframe issue on machinegun soldier when shooting while running at player [FIXED]
- monsters are doing too much damage (mostly melee) [FIXED]
- exit still prints forcefield warning even through CPU is destroyed (double-check) [FIXED]
- a trigger_counter tries to send PF_Unicast to a non-player when you destroy the CPU
  - might be due to missing blackhole entity [FIXED]
- envirosuit (and possibly other usables) are stacking every tick if you have one already [FIXED]
- powercubes are spawned in sockets when they shouldn't be [FIXED]
- 'kills' counter on computer does not update [FIXED]
- objective computer counters don't reset when loading a game [FIXED]
- gibbing monster being heal target causes lua error [FIXED]
- picking up grenade gives 1 grenade on first go [FIXED]
- power armor implemented [FIXED]
- most of the logic here is a bit messed up on biggun.bsp [FIXED]
- explode door box sequence timing is way off [FIXED]
- explosions do damage through walls [FIXED]
- water rendering issues [FIXED]
- dead-monster on moving platform can "block" player and cause damage [FIXED]
- jail1: 2 of the security lasers are not visible but do activate [FIXED]
- enemies can walk in-air sometimes (move code not finished) [FIXED]
- some monster traps (like the tank trap in fact2) have a monster_clip around
  the rim. Monsters get pushed up into it and get stuck. [FIXED]
- chick trap at end of level doesn't move monsters into position [FIXED]
- lasers not working on lab tables [FIXED]
- lasers not active in starting area [FIXED]
- yellow lasers on jail3 are already disabled before disabling in jail2 [FIXED]
- pressing enter to load game persists and activates powerup on load [FIXED]
- main menu usable while console is open [FIXED]
- security pass is inside geo, but can still grab on city3 [FIXED]
- lava doesn't hurt monsters [FIXED]
- in ware1 the boxes on the conveyor flicker for a frame when teleporting [FIXED]
- crusher entities don't crush things [FIXED]
- moving brush entities phase through blocking entities (player / monsters) [FIXED]
- dropping boxes on enemies doesn't kill them, no 'blocking' functionality [FIXED]
- 17 speakers are playing berserk/attack.wav and probably shouldn't in city1.bsp [FIXED]
- secret passage is broken on city2.bsp [FIXED]
- doors are not "teamed" properly (ex. left door does not auto-open right door) [FIXED]
- degenerate surfaces via vphysics compiler improvements [FIXED]
- target_blaster has no sound and fails [FIXED]
- able to use elevator when machinery is off (func_wall 'k9' is not solid) [FIXED]
- hidden monsters become solid on saveload [FIXED]
- sometimes, items don't drop to floor on saveload [FIXED]
- after saveload, key in base3 doesn't collide with platform [FIXED]
- elevator on mine2 doesn't show up after saveload (spawns in other room due to some init state) [FIXED]
- grenades aren't rotated correctly [FIXED]
- player health not ticking down when exceeding max health [FIXED]
- newline character (\n) appears in some messages (seen in fact2) [FIXED]
- quake2 entities accept flashlight rendering [FIXED]
- dead enemies do not persist, when returning to map they all respawn [FIXED]
- dead enemies will randomly impulse after animation plays impulse seems based on last velocity vector from T_Damage [FIXED]
- crash when opening mission computer on city1 [FIXED]
- initial computer (F1) text is malformed on base3 [FIXED]
- fall damage not routed through T_Damage [FIXED]
- monsters have proper hitboxes now [FIXED]
- incorrect translucency on certain surfaces [FIXED]
- "door opened elsewhere" messages showing up when pressing buttons [FIXED]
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
 - All the broken doors have been fixed, notes below [FIXED]
```
for some reason, remapping contents of some brushes in the 
root model affects door collision contents???

could this be some runtime ivp thing?
maybe brushes aren't indexed properly from leafs?
perhaps something wrong with the leafbrushes array?
this bug seems to affect the entire map, not just particular doors
```

```
Dear Zak from 11 months ago, you were so close!!!
It was because compact ledges have a 'client-data' instead of ledge offset
when emitted as a leaf.
this client-data maps to the brush index in LUMP_BRUSHES for contents info.

Fondest regards,
-Future Zak

P.S. You're gonna have a seizure in the Wendy's parking-lot in March, 
just a heads up.
```
