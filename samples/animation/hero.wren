import "xs/core" for Render, Data
import "xs/math" for Math, Vec2
import "xs/ec" for Component
import "xs/components" for Transform, AnimatedSprite
import "stage" for Stage
import "dust" for Dust
import "controls" for Controls
import "pixels" for Pixels

// The hero is a small state machine. Every state has an animation with the
// same name in animation.xsanim, and the state decides three things:
//   - when to switch to another state (and so another animation)
//   - whether the animation loops or plays once
//   - how fast it plays (AnimatedSprite.speed)
class Hero is Component {
    // The sprite sheet is drawn at its own size
    static scale { 1 }
    // The feet are 16 pixels below the center of a frame in the sheet
    static footOffset { 16 * scale }
    // Half the width of the body, for standing on platforms
    static halfWidth { 6 * scale }

    // The speeds (pixels per second) at which the feet don't slide when the
    // walk and run animations play at the fps from the .xsanim file.
    // Measured by checking how far a planted foot moves between frames.
    static walkSyncSpeed { 32.5 * scale }
    static runSyncSpeed { 63.5 * scale }

    // Frames where a foot hits the ground, to kick up some dust
    static footsteps {
        if(__footsteps == null) __footsteps = { "walk": [0, 5], "run": [1, 6] }
        return __footsteps
    }

    construct new() {
        super()
        _vel = Vec2.new(0, 0)
        _facing = 1
        _grounded = true
        _coyote = 0         // a little time to still jump after walking off a ledge
        _jumpBuffer = 0     // a jump pressed just before landing still counts
        _jumpCut = false
        _hardLanding = false
        _state = ""
        _lastFrame = -1
    }

    initialize() {
        _transform = owner.get(Transform)
        _sprite = owner.get(AnimatedSprite)
        _sprite.scale = Hero.scale
        _pos = Vec2.new(_transform.position.x, _transform.position.y)
        _grounded = false
        enter_(_grounded ? "idle" : "fall")
    }

    update(dt) {
        var walkSpeed = Data.getNumber("Walk Speed")
        var runSpeed = Data.getNumber("Run Speed")
        var jumpSpeed = Data.getNumber("Jump Speed")
        var gravity = Data.getNumber("Gravity")
        var move = Controls.move

        // 1. Horizontal movement. Attacks and hard landings plant the feet.
        var planted = _state == "attack" || (_state == "land" && _hardLanding)
        var target = planted ? 0 : move * (Controls.run ? runSpeed : walkSpeed)
        var accel = _grounded ? (target == 0 ? 550 : 400) : 250
        _vel.x = approach_(_vel.x, target, accel * dt)
        if(!planted && move != 0) _facing = move.sign

        // 2. Jumping, with a jump buffer and coyote time to make it feel fair
        _jumpBuffer = Controls.jumpPressed ? 0.12 : _jumpBuffer - dt
        _coyote = _grounded ? 0.1 : _coyote - dt
        if(_jumpBuffer > 0 && _coyote > 0 && _state != "attack") {
            _vel.y = jumpSpeed
            _grounded = false
            _coyote = 0
            _jumpBuffer = 0
            _jumpCut = false
            Dust.puff(_pos.x, feet, 6, 0, 1)
            enter_("jump")
        }
        // Let go of jump early for a shorter hop
        if(!_grounded && !_jumpCut && _vel.y > 0 && !Controls.jumpHeld) {
            _vel.y = _vel.y * 0.5
            _jumpCut = true
        }

        // 3. Gravity and moving
        if(!_grounded) _vel.y = (_vel.y - gravity * dt).max(-450)
        var prevFeet = feet
        _pos.x = _pos.x + _vel.x * dt
        _pos.y = _pos.y + _vel.y * dt
        var minX = Stage.left + Hero.halfWidth
        var maxX = Stage.right - Hero.halfWidth
        if(_pos.x < minX || _pos.x > maxX) {
            _pos.x = _pos.x.clamp(minX, maxX)
            _vel.x = 0
        }

        // Platforms are one-way: you jump up through them and only land on top
        if(_grounded) {
            if(!Stage.supports(_pos.x, Hero.halfWidth, feet)) _grounded = false   // walked off
        } else if(_vel.y <= 0) {
            var ground = Stage.landing(_pos.x, Hero.halfWidth, prevFeet, feet)
            if(ground != null) land_(ground)
        }

        // 4. Attack
        if(Controls.attackPressed && _grounded && _state != "attack") {
            enter_("attack")
        }

        // 5. Pick the state (and with it the animation)
        updateState_(move, walkSpeed)

        // 6. Playback speed of the animation
        _sprite.speed = playbackSpeed_(jumpSpeed, gravity)

        // 7. Events on specific frames
        if(_sprite.frame != _lastFrame) {
            _lastFrame = _sprite.frame
            onFrame_(_sprite.animation, _sprite.frame)
        }

        // Snap to whole pixels so the pixel art stays crisp
        _transform.position = Vec2.new(_pos.x.round, _pos.y.round)
        _sprite.flags = Render.spriteCenter | (_facing < 0 ? Render.spriteFlipX : 0)
    }

    updateState_(move, walkSpeed) {
        if(!_grounded) {
            if(_vel.y > 0) {
                if(_state != "jump") enter_("jump")
            } else if(_state == "fall") {
                if(_sprite.isDone) enter_("fall_more")   // falling for a while
            } else if(_state != "fall_more") {
                enter_("fall")
            }
            return
        }

        if(_state == "attack") {
            if(_sprite.isDone) enter_("attack_end")
            return
        }

        // Recovering from an attack or a landing: wait for it to finish,
        // unless the player wants to move (that cancels it)
        if((_state == "attack_end" || _state == "land") && !_sprite.isDone) {
            if(move == 0 || (_state == "land" && _hardLanding)) return
        }

        // Moving on the ground, with a little hysteresis so walk and run don't flicker
        var speed = _vel.x.abs
        var want = "walk"
        if(speed < 6 && move == 0) {
            want = "idle"
        } else if(speed > walkSpeed * (_state == "run" ? 1.05 : 1.15)) {
            want = "run"
        }
        if(_state != want) enter_(want)
    }

    playbackSpeed_(jumpSpeed, gravity) {
        var speed = _vel.x.abs
        if(_state == "walk") return (speed / Hero.walkSyncSpeed).clamp(0.5, 1.6)
        if(_state == "run") return (speed / Hero.runSyncSpeed).clamp(0.8, 2.0)
        if(_state == "jump") {
            // Stretch the jump animation so it lasts exactly as long as the way up
            var length = _sprite.frameCount / _sprite.fps
            var timeUp = jumpSpeed / gravity
            return (length / timeUp).clamp(0.5, 3)
        }
        // A bit slower, so only longer falls get to "fall_more"
        if(_state == "fall") return 0.8
        if(_state == "land") return _hardLanding ? 0.5 : 1.6
        if(_state == "attack") return 1.6
        if(_state == "attack_end") return 1.25
        return 1
    }

    onFrame_(animation, frame) {
        var steps = Hero.footsteps[animation]
        if(steps != null && steps.contains(frame)) {
            var strength = animation == "run" ? 1 : 0.6
            Dust.puff(_pos.x - _facing * 2, feet, animation == "run" ? 4 : 2, -_facing, strength)
        }
    }

    land_(ground) {
        var impact = -_vel.y
        _pos.y = ground + Hero.footOffset
        _vel.y = 0
        _grounded = true
        _hardLanding = impact > 400
        Dust.puff(_pos.x, ground, _hardLanding ? 14 : 5, 0, _hardLanding ? 1.6 : 1)
        enter_("land")
    }

    enter_(state) {
        _state = state
        var loops = ["idle", "walk", "run", "fall_more"].contains(state)
        _sprite.playAnimation(state, loops ? AnimatedSprite.loop : AnimatedSprite.once)
        _lastFrame = -1
    }

    approach_(value, target, step) {
        if(value < target) return (value + step).min(target)
        return (value - step).max(target)
    }

    // A soft shadow on whatever is below the hero
    renderShadow() {
        var ground = Stage.groundBelow(_pos.x, feet)
        var height = feet - ground
        var alpha = (120 - height * 0.8).max(40).floor
        var w = height > 24 ? 10 : 14
        Render.sprite(Pixels.ellipse(w, 3), _pos.x.round, ground - 1, -1, 1, 0, 0x1A1030 << 8 | alpha, 0, Render.spriteCenterX)
    }

    feet { _pos.y - Hero.footOffset }
    position { _pos }
    velocity { _vel }
    state { _state }
    grounded { _grounded }
    sprite { _sprite }
}
