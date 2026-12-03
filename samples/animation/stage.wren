import "xs/core" for Render, Data
import "xs/math" for Color
import "pixels" for Pixels

// The level is a grid of 20x20 tiles that fills the screen exactly (32 x 18),
// drawn as text below: # is ground, B is a platform and . is empty.
// Platforms are one-way: you jump up through them and land on top.
//
// Everything, sky included, is drawn with one image: texture_10 from Kenney's
// Prototype Textures shrunk to a 20x20 grey tile (see
// tools/images_gen/prototype_shrink.py) and tinted with the colors in game.json.
class Stage {
    static map {
        return [
            "................................",
            "................................",
            "................................",
            "................................",
            "................................",
            "................................",
            "................................",
            "................................",
            "................................",
            "................................",
            "............BBBB................",
            "................................",
            "................................",
            "......BBBB........BBBB..........",
            "................................",
            "................................",
            "################################",
            "################################"
        ]
    }

    static tile { 20 }
    static originX { -320 }   // left edge of the first column
    static originY { -180 }   // bottom edge of the last row
    static left { originX }
    static right { originX + __columns * tile }

    static initialize() {
        // Rows are stored bottom up, so row 0 is the lowest one
        __rows = []
        for(line in map) __rows.insert(0, line)
        __columns = __rows[0].count

        var image = Render.loadImage("[game]/assets/pixel/tile_10.png")
        __tile = Render.createSprite(image, 0, 0, 1, 1)
        // Platforms are drawn as the top half of a tile, a thin slab,
        // so they read as something you can jump through
        __slab = Render.createSprite(image, 0, 0, 1, 0.5)
        // The sky is the same tile repeated over the whole screen: texture
        // coordinates past 1 repeat the image (Render.TextureRepeat in project.json)
        __sky = Render.createSprite(image, 0, 0, 640 / tile, 360 / tile)

        // Every solid tile, as [x, y, type, open above]
        __tiles = []
        for(row in 0...__rows.count) {
            for(col in 0...__columns) {
                var type = __rows[row][col]
                if(type != ".") {
                    __tiles.add([originX + col * tile, originY + row * tile, type, !isSolid(col, row + 1)])
                }
            }
        }
    }

    // Is there ground or a platform in this tile? Outside the level there is nothing.
    static isSolid(col, row) {
        if(col < 0 || col >= __columns || row < 0 || row >= __rows.count) return false
        return __rows[row][col] != "."
    }

    static column(x) { ((x - originX) / tile).floor }
    static row(y) { ((y - originY) / tile).floor }

    // The top a tile that can be stood on: solid, with nothing on top of it
    static isTop(col, row) { isSolid(col, row) && !isSolid(col, row + 1) }

    // The top the feet land on when moving down from prevFeet to feet (or null)
    static landing(x, halfWidth, prevFeet, feet) {
        // Tile tops are on the grid lines, check the ones crossed, highest first
        var r = row(prevFeet) - 1
        while(originY + (r + 1) * tile >= feet && r >= 0) {
            for(c in column(x - halfWidth)..column(x + halfWidth - 0.001)) {
                if(isTop(c, r)) return originY + (r + 1) * tile
            }
            r = r - 1
        }
        return null
    }

    // Is there a top to stand on right under the feet?
    static supports(x, halfWidth, feet) {
        var r = ((feet - originY) / tile).round - 1
        if((originY + (r + 1) * tile - feet).abs > 0.01) return false
        for(c in column(x - halfWidth)..column(x + halfWidth - 0.001)) {
            if(isTop(c, r)) return true
        }
        return false
    }

    // The top of the first solid tile below a point (used for the shadow)
    static groundBelow(x, y) {
        var c = column(x)
        var r = row(y - 0.001)
        while(r >= 0 && !isSolid(c, r)) r = r - 1
        return originY + (r + 1) * tile
    }

    static render() {
        // A solid sky color with the tile on top, half see-through,
        // so the sky's checker is softer than the one on the blocks
        var sky = Data.getColor("Sky")
        Render.sprite(Pixels.rect(640, 360), -320, -180, -101, 1, 0, sky, 0, 0)
        Render.sprite(__sky, -320, -180, -100, 1, 0, (sky & 0xFFFFFF00) | 0x80, 0, 0)

        var ground = Color.fromNum(Data.getColor("Ground"))
        var blocks = Color.fromNum(Data.getColor("Blocks"))
        var outline = Pixels.box(tile, tile / 2)
        var edge = Pixels.rect(tile, 2)
        for(t in __tiles) {
            if(t[2] == "B") {
                // A slab in the top half of the tile, with a dark outline
                var y = t[1] + tile / 2
                Render.sprite(__slab, t[0], y, -50, 1, 0, blocks.toNum, 0, 0)
                Render.sprite(outline, t[0], y, -49, 1, 0, Stage.shade_(blocks, 0.55), 0, 0)
                Render.sprite(edge, t[0], t[1] + tile - 2, -48, 1, 0, Stage.shade_(blocks, 1.2), 0, 0)
            } else {
                Render.sprite(__tile, t[0], t[1], -50, 1, 0, ground.toNum, 0, 0)
                if(t[3]) Render.sprite(edge, t[0], t[1] + tile - 2, -48, 1, 0, Stage.shade_(ground, 1.2), 0, 0)
            }
        }
    }

    static shade_(color, f) {
        var r = (color.r * f).min(255).floor
        var g = (color.g * f).min(255).floor
        var b = (color.b * f).min(255).floor
        return r << 24 | g << 16 | b << 8 | 255
    }
}
