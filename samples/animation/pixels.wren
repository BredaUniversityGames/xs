import "xs/core" for Render

// Small helpers that build white images in code (with Render.createImage)
// and cache a sprite for each. Tint them with the multiply color when drawing.
class Pixels {
    // A filled w x h rectangle
    static rect(w, h) {
        return cached_("rect %(w)x%(h)", w, h) {
            return List.filled(w * h, 0xFFFFFFFF)
        }
    }

    // A one pixel outline of a w x h rectangle
    static box(w, h) {
        return cached_("box %(w)x%(h)", w, h) {
            var pixels = List.filled(w * h, 0)
            for(x in 0...w) {
                pixels[x] = 0xFFFFFFFF
                pixels[(h - 1) * w + x] = 0xFFFFFFFF
            }
            for(y in 0...h) {
                pixels[y * w] = 0xFFFFFFFF
                pixels[y * w + w - 1] = 0xFFFFFFFF
            }
            return pixels
        }
    }

    // A filled ellipse that fits in a w x h rectangle
    static ellipse(w, h) {
        return cached_("ellipse %(w)x%(h)", w, h) {
            var pixels = List.filled(w * h, 0)
            var rx = w / 2
            var ry = h / 2
            for(y in 0...h) {
                for(x in 0...w) {
                    var dx = (x + 0.5 - rx) / rx
                    var dy = (y + 0.5 - ry) / ry
                    if(dx * dx + dy * dy <= 1) pixels[y * w + x] = 0xFFFFFFFF
                }
            }
            return pixels
        }
    }

    static cached_(key, w, h, generator) {
        if(__cache == null) __cache = {}
        if(!__cache.containsKey(key)) {
            var image = Render.createImage(w, h, generator.call())
            __cache[key] = Render.createSprite(image, 0, 0, 1, 1)
        }
        return __cache[key]
    }
}
