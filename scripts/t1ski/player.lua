local core = require('openmw.core')
local util = require('openmw.util')
local nearby = require('openmw.nearby')
local input = require('openmw.input')
local I = require('openmw.interfaces')
local types = require('openmw.types')
local ui = require('openmw.ui')

-- Tunables (spike defaults)
local GRAVITY = 627.2
local FLAT_EPSILON = 50
local START_THRESHOLD = 50
local ATTACH_DIST = 30
local DETACH_DIST = 60
local WIND_DOWN_TIME = 0.5
local SPEED_INFLATE = 5000
local ATHLETICS_INFLATE = 200
local DEBUG_EVERY_N_FRAMES = 10
local TOGGLE_KEY = input.KEY.F8

local SKI_ACTION = 't1ski:ski'
local CAM_TAG = 't1ski'

local state = {
    active = false,
    skiHeld = false,
    strategy = 'A',
    velocity = util.vector3(0, 0, 0),
    grounded = false,
    windDownRemaining = 0,
    frameCounter = 0,
    didNormalProbeLog = false,
}

local function resetInflation(self)
    types.Actor.stats.attributes.speed(self).modifier = 0
    types.NPC.stats.skills.athletics(self).modifier = 0
end

local function applyInflation(self)
    types.Actor.stats.attributes.speed(self).modifier = SPEED_INFLATE
    types.NPC.stats.skills.athletics(self).modifier = ATHLETICS_INFLATE
end

local function disableCamera()
    I.Camera.disableHeadBobbing(CAM_TAG)
    I.Camera.disableZoom(CAM_TAG)
end

local function enableCamera()
    I.Camera.enableHeadBobbing(CAM_TAG)
    I.Camera.enableZoom(CAM_TAG)
end

local function cleanup(self)
    I.Controls.overrideMovementControls(false)
    enableCamera()
    resetInflation(self)
    state.active = false
    state.skiHeld = false
    state.velocity = util.vector3(0, 0, 0)
    state.grounded = false
    state.windDownRemaining = 0
end

local function enterSki(self)
    state.active = true
    I.Controls.overrideMovementControls(true)
    disableCamera()
    print('t1ski: ski pressed')
end

local function exitSki(self)
    I.Controls.overrideMovementControls(false)
    enableCamera()
    resetInflation(self)
    state.active = false
    print('t1ski: ski released')
end

local function applyViaControls(self, vel)
    applyInflation(self)
    local rot = self.rotation
    local yaw = rot.z
    local forward = util.vector3(math.sin(yaw), math.cos(yaw), 0)
    local right = util.vector3(forward.y, -forward.x, 0)
    local movement = vel:dot(forward)
    local sideMovement = vel:dot(right)
    self.controls.movement = movement
    self.controls.sideMovement = sideMovement
end

local function debugOverlay(strategy, velMag, grounded, slopeAngle, delta)
    local msg = string.format('t1ski [%s] v=%.1f grounded=%s slope=%.1f', strategy, velMag, grounded and 'yes' or 'no', slopeAngle)
    if strategy == 'B' then
        msg = msg .. string.format(' d=%.2f', delta)
    end
    print(msg)
    ui.showMessage(msg)
end

local function integrate(self, dt)
    local pos = self.position
    local rayTo = pos - util.vector3(0, 0, DETACH_DIST)
    local hit = nearby.castRay(pos, rayTo, {
        collisionType = nearby.COLLISION_TYPE.HeightMap + nearby.COLLISION_TYPE.World,
        ignore = self,
    })

    local groundedNow = hit.hit and hit.hitPos.z >= pos.z - (state.grounded and DETACH_DIST or ATTACH_DIST)
    local normal = util.vector3(0, 0, 1)
    local slopeAngle = 0

    if groundedNow then
        normal = hit.hitNormal
        if not state.didNormalProbeLog then
            state.didNormalProbeLog = true
            print(string.format('t1ski: hitNormal probe=(%.3f, %.3f, %.3f), len=%.3f', normal.x, normal.y, normal.z, normal:length()))
        end

        local g = util.vector3(0, 0, -GRAVITY)
        local aSlope = g - normal * g:dot(normal)
        state.velocity = state.velocity + aSlope * dt

        local intoGround = math.min(state.velocity:dot(normal), 0)
        state.velocity = state.velocity - normal * intoGround

        local tangentVelocity = state.velocity - normal * state.velocity:dot(normal)
        if aSlope:length() < FLAT_EPSILON and tangentVelocity:length() < START_THRESHOLD then
            state.velocity = util.vector3(0, 0, 0)
        end

        slopeAngle = math.deg(math.acos(math.max(-1, math.min(1, normal.z))))
    else
        state.velocity = state.velocity + util.vector3(0, 0, -GRAVITY) * dt
    end

    state.grounded = groundedNow
    return slopeAngle
end

input.registerAction({
    key = SKI_ACTION,
    l10n = 'T1Ski',
    name = 'Ski',
    description = 'Hold to engage skiing',
    type = input.ACTION_TYPE.Boolean,
    defaultValue = false,
})

return {
    engineHandlers = {
        onActive = function()
            print('T1Ski loaded (player)')
        end,
        onLoad = function(data)
            cleanup(data.object)
        end,
        onSave = function(data)
            cleanup(data.object)
            return {}
        end,
        onInactive = function(data)
            cleanup(data.object)
        end,
        onKeyPress = function(key)
            if key.symbol == TOGGLE_KEY then
                state.strategy = (state.strategy == 'A') and 'B' or 'A'
                print('t1ski: strategy ' .. state.strategy)
                ui.showMessage('t1ski strategy ' .. state.strategy)
            end
        end,
        onFrame = function(dt)
            local self = require('openmw.self')
            local held = input.getBooleanActionValue(SKI_ACTION)
            if held and not state.skiHeld then
                state.skiHeld = true
                enterSki(self)
            elseif not held and state.skiHeld then
                state.skiHeld = false
                state.windDownRemaining = WIND_DOWN_TIME
            end

            if not state.skiHeld then
                if state.windDownRemaining > 0 and state.velocity:length() > 1 then
                    state.windDownRemaining = math.max(0, state.windDownRemaining - dt)
                    state.velocity = state.velocity * 0.94
                else
                    if state.active then
                        exitSki(self)
                    end
                    return
                end
            end

            local slopeAngle = integrate(self, dt)
            local velMag = state.velocity:length()

            if state.strategy == 'A' then
                applyViaControls(self, state.velocity)
            else
                local newPos = self.position + state.velocity * dt
                local delta = (newPos - self.position):length()
                core.sendGlobalEvent('t1ski_teleport', { pos = newPos, cell = self.cell.name })
                if state.frameCounter % DEBUG_EVERY_N_FRAMES == 0 then
                    debugOverlay(state.strategy, velMag, state.grounded, slopeAngle, delta)
                end
            end

            if state.strategy == 'A' and state.frameCounter % DEBUG_EVERY_N_FRAMES == 0 then
                debugOverlay(state.strategy, velMag, state.grounded, slopeAngle, 0)
            end

            state.frameCounter = state.frameCounter + 1
        end,
    },
}
