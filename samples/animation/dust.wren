import "xs/core" for Render
import "random" for Random
import "pixels" for Pixels

// Little puffs of dust for footsteps, jumps and landings.
// A plain list of particles is all this needs, no entities required.
class Dust {
    static initialize() {
        __particles = []
        __random = Random.new()
    }

    // Spawns count particles at (x, y) moving roughly in direction dir (-1, 0 or 1)
    static puff(x, y, count, dir, strength) {
        for(i in 0...count) {
            var spread = dir == 0 ? __random.float(-1, 1) : dir * __random.float(0.2, 1)
            __particles.add(Particle.new(
                x + __random.float(-4, 4),
                y + __random.float(0, 3),
                spread * __random.float(20, 50) * strength,
                __random.float(8, 30) * strength,
                __random.float(0.25, 0.5) * strength.sqrt,
                __random.int(1, 3)))
        }
    }

    static update(dt) {
        var i = 0
        while(i < __particles.count) {
            var p = __particles[i]
            p.update(dt)
            if(p.life <= 0) {
                __particles.removeAt(i)
            } else {
                i = i + 1
            }
        }
    }

    static render() {
        var dot = Pixels.rect(1, 1)
        for(p in __particles) {
            var alpha = (p.life / p.maxLife * 200).floor
            Render.sprite(dot, p.x.round, p.y.round, 5, p.size, 0, 0xFFFFFF << 8 | alpha, 0, Render.spriteCenter)
        }
    }
}

class Particle {
    construct new(x, y, vx, vy, life, size) {
        _x = x
        _y = y
        _vx = vx
        _vy = vy
        _life = life
        _maxLife = life
        _size = size
    }

    update(dt) {
        _x = _x + _vx * dt
        _y = _y + _vy * dt
        _vx = _vx * (1 - 4 * dt)    // air drag
        _vy = _vy - 40 * dt         // a bit of gravity
        _life = _life - dt
    }

    x { _x }
    y { _y }
    life { _life }
    maxLife { _maxLife }
    size { _size }
}
