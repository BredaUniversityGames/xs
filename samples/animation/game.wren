// Animation sample
//
// A hero that walks, runs, jumps, falls, lands and attacks, with all of the
// animations coming from one sprite sheet, described in animation.xsanim
// (made with the animation editor in the xs VS Code extension).
//
// Things to look at:
//   hero.wren     - a state machine that picks the animation, and sets how
//                   fast it plays to match the movement (no sliding feet)
//   hud.wren      - reads back what the animated sprite is doing
//   game.json     - speeds, gravity and colors you can tweak while it runs
//
// Controls: arrows/A D walk, hold Z run, space jump, X attack,
//           T slow motion (a gamepad works too)

import "xs/math" for Vec2
import "xs/ec" for Entity
import "xs/components" for Transform, Renderable, AnimatedSprite
import "stage" for Stage
import "dust" for Dust
import "hero" for Hero
import "hud" for Hud
import "controls" for Controls

class Game {
    static initialize() {
        Entity.initialize()
        Stage.initialize()
        Dust.initialize()
        Hud.initialize()

        // The hero is an entity with three components: where it is,
        // the animated sprite that draws it, and the logic that drives both.
        // It starts above the screen and drops in.
        var hero = Entity.new()
        hero.name = "Hero"
        hero.add(Transform.new(Vec2.new(-270, 200)))
        hero.add(AnimatedSprite.new("[game]/animation.xsanim"))
        __hero = hero.add(Hero.new())

        __timeScale = 1
    }

    static update(dt) {
        if(Controls.slowMotionPressed) {
            __timeScale = __timeScale == 1 ? 0.5 : (__timeScale == 0.5 ? 0.2 : 1)
        }

        // Slow motion is just a smaller dt; the animations follow along
        dt = dt * __timeScale
        Entity.update(dt)
        Dust.update(dt)
    }

    static render() {
        Stage.render()
        __hero.renderShadow()
        Renderable.render()
        Dust.render()
        Hud.render(__hero, __timeScale)
    }
}
