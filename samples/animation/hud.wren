import "xs/core" for Render
import "xs/components" for AnimatedSprite

// Text on screen: what the hero's animation is doing, and the controls
class Hud {
    static initialize() {
        // monogram is a pixel font made for 16px, so use whole multiples of that
        __font = Render.loadFont("[shared]/fonts/monogram.ttf", 16)
        __big = Render.loadFont("[shared]/fonts/monogram.ttf", 32)
    }

    static font { __font }
    static big { __big }

    static ink { 0x1F2A44FF }
    static dim { 0x4A5F84FF }
    static warm { 0xC2492CFF }

    // Text fixed to the screen
    static text(font, string, x, y, color) {
        Render.text(font, string, x, y, 60, color, 0, Render.spriteFixed)
    }

    static text(string, x, y, color) { text(__font, string, x, y, color) }

    static render(hero, timeScale) {
        var sprite = hero.sprite

        // What is playing
        text(__big, sprite.animation, -308, 152, ink)
        var mode = sprite.mode == AnimatedSprite.loop ? "loop" : "once"
        var index = sprite.frames(sprite.animation)[sprite.frame]
        text("frame %(sprite.frame + 1)/%(sprite.frameCount)   sheet #%(index)", -308, 136, dim)
        text("%(mode)   speed %(Hud.number(sprite.speed))x", -308, 124, dim)
        if(sprite.isDone) text("done", -308, 112, warm)

        // Controls
        var x = 140
        text("arrows", x, 164, ink)
        text("walk", x + 52, 164, dim)
        text("z", x + 100, 164, ink)
        text("run", x + 112, 164, dim)
        text("space", x, 152, ink)
        text("jump", x + 52, 152, dim)
        text("x", x + 100, 152, ink)
        text("attack", x + 112, 152, dim)
        text("t", x, 140, ink)
        text("slow-mo", x + 12, 140, dim)
        if(timeScale != 1) text("time %(Hud.number(timeScale))x", x + 100, 140, warm)
    }

    // Rounds to two decimals for display
    static number(n) { (n * 100).round / 100 }
}
