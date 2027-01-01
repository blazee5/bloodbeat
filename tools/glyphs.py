import sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
import pathops

ICONS = {
    "play": "M7 4.5v15a1 1 0 0 0 1.5.86l12.5-7.5a1 1 0 0 0 0-1.72L8.5 3.64A1 1 0 0 0 7 4.5z",
    "random": "M16 3l5 4-5 4V8.4h-1.6c-1.3 0-2.4.6-3.2 1.7l-3 4.2A6.4 6.4 0 0 1 3 17H2v-2.8h1c1.3 0 2.2-.6 3-1.6l3-4.2A6.4 6.4 0 0 1 14.4 5.6H16V3zM2 5.6h1c1.8 0 3.5.8 4.7 2.1L6 10C5.2 9 4.2 8.4 3 8.4H2V5.6zM16 16v-2.6l5 4-5 4v-2.6h-1.6a6.3 6.3 0 0 1-4.7-2.2l1.7-2.3c.8.9 1.8 1.5 3 1.5H16z",
    "folder": "M3 5.5A1.5 1.5 0 0 1 4.5 4h5l2 2.5h8A1.5 1.5 0 0 1 21 8v10.5a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 18.5v-13zM12 9.5l-4 4h2.7V17h2.6v-3.5H16l-4-4z",
    "close": "M5.6 4L4 5.6 10.4 12 4 18.4 5.6 20 12 13.6 18.4 20l1.6-1.6L13.6 12 20 5.6 18.4 4 12 10.4z",
    "gear": "M10 2h4l.6 2.7 1.7.9 2.6-.9 2 3.5-2 1.9v1.9l2 1.9-2 3.5-2.6-.9-1.7.9L14 22h-4l-.6-2.7-1.7-.9-2.6.9-2-3.5 2-1.9v-1.9l-2-1.9 2-3.5 2.6.9 1.7-.9L10 2zM12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z",
    "home": "M12 3L2.5 11.5H5V20h5.2v-5.5h3.6V20H19v-8.5h2.5z",
    "note": "M9 4.5v10.2A3.3 3.3 0 1 0 11 18V8.5l8-2v6.2a3.3 3.3 0 1 0 2 3V2L9 4.5z",
    "clock": "M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zM10.8 6.5h2.4v5l3.5 2.1-1.2 2-4.7-2.9V6.5z",
    "tempo": "M9 3h6l3.5 18h-13L9 3zM11 5.5L8.6 18h6.9l-1.3-6.7-2.7 3.6-1.5-1.1 3.6-4.9-.6-3.4h-2z",
    "search": "M10.5 3a7.5 7.5 0 1 0 4.5 13.5l4.7 4.7 1.7-1.7-4.7-4.7A7.5 7.5 0 0 0 10.5 3zM10.5 5.5a5 5 0 1 1 0 10 5 5 0 0 1 0-10z",
    "right": "M8 4l8 8-8 8-2-2 6-6-6-6z",
    "down": "M4 8l8 8 8-8-2-2-6 6-6-6z",
    "left": "M16 4l-8 8 8 8 2-2-6-6 6-6z",
    "star": "M12 2.5l2.9 6.2 6.7.9-4.9 4.7 1.2 6.7L12 17.7 6.1 21l1.2-6.7-4.9-4.7 6.7-.9z",
    "mods": "M12 2l8.7 5v10L12 22l-8.7-5V7L12 2zM12 6.5L7.2 9.2v5.6L12 17.5l4.8-2.7V9.2L12 6.5z",
    "sliders": "M3 5h7v2.6H3zM15 5h6v2.6h-6zM11 3.5h3v5.6h-3zM3 11h3v2.6H3zM11 11h10v2.6H11zM7 9.5h3v5.6H7zM3 17h9v2.6H3zM17 17h4v2.6h-4zM13 15.5h3v5.6h-3z",
    "pause": "M6 4h4v16H6zM14 4h4v16h-4z",
    "next": "M5 4.5v15l10-7.5zM16 4.5h3v15h-3z",
    "back": "M19 4.5v15L9 12zM5 4.5h3v15H5z",
    "circle": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z",
    "slider": "M7 6h10a6 6 0 0 1 0 12H7A6 6 0 0 1 7 6zM7 9a3 3 0 0 0 0 6h10a3 3 0 0 0 0-6z",
    "spinner": "M12 3a9 9 0 1 0 9 9h-3a6 6 0 1 1-6-6V3z",
    "retry": "M12 4a8 8 0 1 0 8 8h-2.8a5.2 5.2 0 1 1-5.2-5.2c1.3 0 2.5.5 3.4 1.3L12.5 11H21V2.5l-3.6 3.6A8 8 0 0 0 12 4z",
    "eye": "M12 5C6.5 5 2.6 9.3 1.5 12c1.1 2.7 5 7 10.5 7s9.4-4.3 10.5-7C21.4 9.3 17.5 5 12 5zM12 7.8a4.2 4.2 0 1 1 0 8.4 4.2 4.2 0 0 1 0-8.4zM12 10a2 2 0 1 0 0 4 2 2 0 0 0 0-4z",
    "sound": "M3 9v6h4l5.5 4.5v-15L7 9H3zM15 8.2v7.6a4.3 4.3 0 0 0 0-7.6zM15 4v2.3a6.2 6.2 0 0 1 0 11.4V20a8.4 8.4 0 0 0 0-16z",
    "mouse": "M12 2a6.5 6.5 0 0 0-6.5 6.5v7a6.5 6.5 0 0 0 13 0v-7A6.5 6.5 0 0 0 12 2zM10.9 5.5h2.2v5h-2.2z",
    "brush": "M20.5 2.5c-1-.9-2.4-.7-3.3.3L9.3 11.7l3 3 8.7-8.1c1-.9 1.3-3.1-.5-4.1zM8 13.3c-2.2 0-3.6 1.5-3.8 3.5-.1 1.5-.9 2.5-2.2 3 1.3 1.1 3 1.7 4.7 1.7 2.9 0 4.9-1.9 4.9-4.6L8 13.3z",
    "check": "M4 12.5l2.2-2.2 3.6 3.6L17.8 5.9 20 8.1 9.8 18.3z",
    "ring": "M12 2.5a9.5 9.5 0 1 0 0 19 9.5 9.5 0 0 0 0-19zM12 6.5a5.5 5.5 0 1 1 0 11 5.5 5.5 0 0 1 0-11z",
    "lanes": "M2.5 3.5h4v10h-4zM7.5 9h4v11.5h-4zM12.5 3.5h4v7h-4zM17.5 7h4v10h-4z",
    "forward": "M3 5v14l9-7zM12 5v14l9-7z",
    "backward": "M21 5v14l-9-7zM12 5v14l-9-7z",
    "fast": "M2 5.5v13l8-6.5zM10 5.5v13l8-6.5zM18.5 5h3v14h-3z",
    "first": "M22 5.5v13l-8-6.5zM14 5.5v13l-8-6.5zM2.5 5h3v14h-3z",
    "ticks": "M2 2h10v10H2zM3.8 3.8v6.4h6.4V3.8zM5.6 5.6L4.4 6.9l2.3 2.6 7-7.2-1.2-1.1-5.8 6zM12.5 12.5h9.5v9.5h-9.5zM14.9 13.8l-1.1 1.1 2.4 2.4-2.4 2.4 1.1 1.1 2.4-2.4 2.4 2.4 1.1-1.1-2.4-2.4 2.4-2.4-1.1-1.1-2.4 2.4z",
    "door": "M4.5 1.5h15v21h-15zM5.8 2.8v18.4h12.4V2.8zM6.6 3.6h10.8v16.8H6.6zM15 11a1.2 1.2 0 1 0 0 2.4 1.2 1.2 0 0 0 0-2.4z",
    "monitor": "M2 4h20v13H2zM4 6v9h16V6zM9.5 17.8h5v1.4H18V21H6v-1.8h3.5z",
    "pad": "M7 6.5h10a5.5 5.5 0 0 1 0 11c-1.7 0-2.8-.9-3.6-2.2h-2.8c-.8 1.3-1.9 2.2-3.6 2.2a5.5 5.5 0 0 1 0-11zM6.1 9.2v1.7H4.4v2.2h1.7v1.7h2.2v-1.7H10v-2.2H8.3V9.2zM16.2 8.9a1.4 1.4 0 1 0 0 2.8 1.4 1.4 0 0 0 0-2.8zM18.4 12a1.4 1.4 0 1 0 0 2.8 1.4 1.4 0 0 0 0-2.8z",
    "wrench": "M21.4 5.7a5.8 5.8 0 0 1-7.7 6.6l-6.9 7.4a2.4 2.4 0 0 1-3.5-3.4l7.3-7a5.8 5.8 0 0 1 6.8-7.4L13.9 5.2l.6 3.3 3.4.7z",
    "drum": "M12 2.5a9.5 9.5 0 1 0 0 19 9.5 9.5 0 0 0 0-19zM12 5a7 7 0 1 1 0 14 7 7 0 0 1 0-14zM10.9 6.5h2.2v11h-2.2z",
    "fruit": "M12 7.2c1.6-1.1 3.4-1.4 5-.7 2.6 1.1 3.6 4 3 7.2-.7 3.9-3 7.8-5.5 7.8-1 0-1.5-.5-2.5-.5s-1.5.5-2.5.5C7 21.5 4.7 17.6 4 13.7c-.6-3.2.4-6.1 3-7.2 1.6-.7 3.4-.4 5 .7zM11.3 6c-.2-2.2 1-4 3.7-4.5.3 2.5-1.2 4.3-3.7 4.5z",
}

UNITS, CENTRE = 1000, 352
builder = FontBuilder(UNITS, isTTF=True)
order = [".notdef"] + list(ICONS)
glyphs = {".notdef": TTGlyphPen(None).glyph()}
for name, line in ICONS.items():
    path = pathops.Path()
    parse_path(line, path.getPen())
    path.fillType = pathops.FillType.EVEN_ODD
    path.simplify(fix_winding=True)
    pen = TTGlyphPen(None)
    k = UNITS / 24
    path.draw(TransformPen(Cu2QuPen(pen, 0.6, reverse_direction=False), (k, 0, 0, -k, 0, 12 * k + CENTRE)))
    glyphs[name] = pen.glyph()
builder.setupGlyphOrder(order)
builder.setupCharacterMap({0xE000 + i: name for i, name in enumerate(ICONS)})
builder.setupGlyf(glyphs)
builder.setupHorizontalMetrics({name: (UNITS, builder.font["glyf"][name].xMin if name in ICONS else 0) for name in order})
builder.setupHorizontalHeader(ascent=900, descent=-200)
builder.setupNameTable({"familyName": "Bloosu Icons", "styleName": "Regular"})
builder.setupOS2(sTypoAscender=900, sTypoDescender=-200, usWinAscent=900, usWinDescent=200)
builder.setupPost(keepGlyphNames=False)
builder.save(sys.argv[1])
print(", ".join(ICONS))
