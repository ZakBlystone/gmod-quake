module("gmod", package.seeall)

function ConvertBrushesToPhysCollide( 
    collision_list, 
    shrink,
    merge, 
    mask )

end

function ConvertWaterModelToPhysCollide(
    collision_list, 
    shrink,
    merge)

end

function BuildWorldPhysModel( 
    collision_list, 
    shrink, 
    merge)

    ConvertBrushesToPhysCollide(collision_list, shrink, merge, MASK_SOLID)
    ConvertBrushesToPhysCollide(collision_list, shrink, merge, CONTENTS_PLAYERCLIP)
    ConvertBrushesToPhysCollide(collision_list, shrink, merge, CONTENTS_MONSTERCLIP)

    ConvertWaterModelToPhysCollide(collision_list, 0, shrink, merge)

end