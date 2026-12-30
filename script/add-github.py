"""Adds Lucide's old `github`, with the look of the others, at U+F600 of assets/icons/lucide.ttf. Lucide took the brands out of its font.
Also gives every icon its real left margin: the font says 0, and macOS draws them all too far left by what is missing.
Usage: uv run --with fonttools --with skia-pathops script/add-github.py"""
import pathops
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont

FONT, CODE = "assets/icons/lucide.ttf", 0xF600
LINES = [
    "M15 22v-4a4.8 4.8 0 0 0-1-3.5c3 0 6-2 6-5.5.08-1.25-.27-2.48-1-3.5.28-1.15.28-2.35 0-3.5 0 0-1 0-3 1.5-2.64-.5-5.36-.5-8 0C6 2 5 2 5 2c-.3 1.15-.3 2.35 0 3.5A5.403 5.403 0 0 0 4 9c0 3.5 3 5.5 6 5.5-.39.49-.68 1.05-.85 1.65-.17.6-.22 1.23-.15 1.85v4",
    "M9 18c-4.51 2-5-2-7-2",
]
font = TTFont(FONT)
shape = pathops.Path()
for line in LINES:
    path = pathops.Path()
    parse_path(line, path.getPen())
    path.stroke(2, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
    path.convertConicsToQuads()
    shape = pathops.op(shape, path, pathops.PathOp.UNION)
em = font["head"].unitsPerEm
pen = TTGlyphPen(None)
left, _, right, _ = shape.bounds
shape.draw(TransformPen(Cu2QuPen(pen, 1.0, all_quadratic=True), (em / 24, 0, 0, -em / 24, (em - (left + right) * em / 24) / 2, em)))
glyph = pen.glyph()
if "github" not in font.getGlyphOrder():
    font.setGlyphOrder(font.getGlyphOrder() + ["github"])
font["glyf"]["github"] = glyph
glyph.recalcBounds(font["glyf"])
font["hmtx"]["github"] = (em, glyph.xMin)
for table in font["cmap"].tables:
    if table.isUnicode():
        table.cmap[CODE] = "github"
for name, (width, _) in list(font["hmtx"].metrics.items()):
    font["hmtx"][name] = (width, getattr(font["glyf"][name], "xMin", 0))
font.save(FONT)
