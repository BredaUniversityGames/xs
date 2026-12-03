"""Turn Kenney Prototype Textures (1024x1024) into pixel art sized images.

Two ways to shrink:

  python prototype_shrink.py <input.png> <output.png>
      8x smaller (128x128) while keeping the thin lines. Each 8x8 block becomes
      the pixel that stands out most from the block's median color. A 1px line
      survives as a 1px line instead of fading away, so you get a 16px grid.

  python prototype_shrink.py <input.png> <output.png> --tile 20
      One whole texture becomes one tile of the given size, in light greys so
      it can be tinted in the game (multiply color). Uses a box filter: at this
      scale the thin lines can't survive, but the big shapes (like the checker
      of texture_10) come out clean.
"""
import sys
from PIL import Image, ImageOps


def shrink(src, dst, factor=8, threshold=6):
    im = Image.open(src).convert("RGB")
    w, h = im.size
    px = im.load()
    out = Image.new("RGB", (w // factor, h // factor))
    op = out.load()
    for by in range(h // factor):
        for bx in range(w // factor):
            block = [px[bx * factor + x, by * factor + y] for y in range(factor) for x in range(factor)]
            lum = sorted(block, key=lambda c: c[0] + c[1] + c[2])
            median = lum[len(lum) // 2]
            m = sum(median)
            best = max(block, key=lambda c: abs(sum(c) - m))
            op[bx, by] = best if abs(sum(best) - m) > threshold else median
    out.save(dst)


def tile(src, dst, size, low=200, high=255):
    im = ImageOps.grayscale(Image.open(src).convert("RGB"))
    im = im.resize((size, size), Image.BOX)
    # Stretch to light greys, so tinting keeps the colors bright
    lo, hi = im.getextrema()
    im = im.point(lambda v: round(low + (v - lo) * (high - low) / max(1, hi - lo)))
    im.convert("RGB").save(dst)


if __name__ == "__main__":
    if len(sys.argv) == 5 and sys.argv[3] == "--tile":
        tile(sys.argv[1], sys.argv[2], int(sys.argv[4]))
    else:
        shrink(sys.argv[1], sys.argv[2])
