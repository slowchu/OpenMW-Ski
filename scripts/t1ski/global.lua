local world = require('openmw.world')

return {
    eventHandlers = {
        t1ski_teleport = function(payload)
            local player = world.players[1]
            if not player or not payload or not payload.pos or not payload.cell then
                return
            end
            player:teleport(payload.cell, payload.pos, { onGround = false })
        end,
    },
    engineHandlers = {
        onPlayerAdded = function()
            print('T1Ski loaded (global)')
        end,
    },
}
