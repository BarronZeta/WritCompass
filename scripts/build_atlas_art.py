"""Encode the Atlas frame and its reusable native control textures (Pillow, offline)."""
import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps, ImageFilter

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("out", type=Path)
out = parser.parse_args().out
out.mkdir(exist_ok=True, parents=True)
frame = Image.open(root / "design/atlas-frame.png").convert("RGB")
concept = Image.open(root / "docs/planner-concepts/survey-atlas.png").convert("RGB")
assert frame.size == concept.size == (1536, 1024)
# The rounded leather binding has clear outside corners at game scale.
frame = frame.convert("RGBA")
silhouette = Image.new("L", frame.size)
ImageDraw.Draw(silhouette).rounded_rectangle((0, 0, 1535, 1023), radius=17, fill=255)
frame.putalpha(silhouette)
# Use the original illustrated masthead and leave the control sockets clear.
# The minus and cross are separate, mouse-owned regions in the client.
mast = concept.crop((185, 2, 1519, 99))
mast.paste(frame.crop((1421, 12, 1519, 67)), (1421-185, 10))
frame.paste(mast, (185, 2))
for name, box in [("Minimize", (1425, 14, 1471, 60)), ("Close", (1472, 14, 1518, 60))]:
    glyph = concept.crop(box).convert("RGBA")
    mask = Image.new("L", glyph.size)
    ImageDraw.Draw(mask).rounded_rectangle((1, 1, 44, 44), radius=6, fill=255)
    glyph.putalpha(mask)
    glyph.resize((64,64), Image.Resampling.LANCZOS).save(out / (name+".tga"))

# Two engraved strokes define the top of the page, below the navigation hitboxes.
pen = ImageDraw.Draw(frame)
for y, color in [(164, "#98764c"), (166, "#f7deb0")]:
    pen.line((186, y, 1507, y), fill=color, width=1)

for name, box in [("FrameLeft", (0, 0, 1024, 1024)), ("FrameRight", (1024, 0, 1536, 1024))]:
    frame.crop(box).save(out / (name + ".tga"))

# Bake light, bevel and drop shadow at the aspect ratios used by the native
# panels. Transparent centres preserve the underlying folio grain.
def section(name, size, encoded):
    w,h = size
    bounds = (3,3,w-7,h-7)
    shadow = Image.new("RGBA", size)
    ImageDraw.Draw(shadow).rounded_rectangle((5,6,w-4,h-3),radius=6,fill=(54,31,11,135))
    image = shadow.filter(ImageFilter.GaussianBlur(2))
    face = Image.new("RGBA", size)
    draw = ImageDraw.Draw(face)
    x,y,r,b = bounds
    draw.rounded_rectangle(bounds,radius=5,fill=(250,233,197,37),outline=(92,60,28,225),width=2)
    draw.line([(x+2,b-5),(x+2,y+4),(x+5,y+2),(r-5,y+2)],fill=(255,239,192,255),width=2)
    draw.line([(x+5,b-2),(r-5,b-2),(r-2,b-5),(r-2,y+5)],fill=(145,101,53,235),width=2)
    # Erase the inner footprint of the shadow before laying the translucent sheet on it.
    ImageDraw.Draw(image).rounded_rectangle(bounds,radius=5,fill=(0,0,0,0))
    image.alpha_composite(face)
    image.resize(encoded,Image.Resampling.LANCZOS).save(out/(name+".tga"))

section("FolioBand",(836,82),(1024,128))
section("FolioLedger",(836,340),(1024,512))
section("FolioChart",(354,523),(512,512))

# Full swatches retain the hand-painted grain between the fixed brass end caps.
swatch = frame.crop((420, 322, 932, 450)).convert("L")
grain = ImageOps.autocontrast(swatch)
def plaque(name, shadows, highlights, metal):
    size = (512, 128)
    points = lambda d: [(d+12,d), (511-d-12,d), (511-d,d+12), (511-d,127-d-12),
                        (511-d-12,127-d), (d+12,127-d), (d,127-d-12), (d,d+12)]
    image = Image.new("RGBA", size)
    pen = ImageDraw.Draw(image)
    for inset, color in [(0,"#392613"), (2,metal), (5,"#74512c"), (7,"#392c1c")]:
        pen.polygon(points(inset), fill=color)
    mask = Image.new("L",size)
    ImageDraw.Draw(mask).polygon(points(9),fill=255)
    image.paste(ImageOps.colorize(grain, shadows, highlights), (0,0), mask)
    pen.line([(13,9),(498,9)],fill=metal,width=2)
    pen.line([(13,118),(498,118)],fill="#755832",width=2)
    image.resize((256,64),Image.Resampling.LANCZOS).save(out / (name+".tga"))

plaque("Tab", "#d2b17d", "#f3dfb5", "#c9a467")
plaque("Seal", "#25361f", "#455331", "#e4bf75")
plaque("Control", "#d9bf93", "#f5e5c4", "#b79967")

# Ink silhouettes from the six approved navigation engravings, dark and gilt.
icons = Image.new("RGBA", (256,64))
for index,(left,top,right,bottom) in enumerate([
    (219,116,263,155),(421,112,466,155),(674,114,722,157),
    (885,115,922,156),(1101,115,1142,155),(1338,115,1379,156)]):
    cut = concept.crop((left,top,right,bottom)).convert("L")
    mask = cut.point(lambda v: max(0,min(255,(v-93)*3.5 if index==1 else (157-v)*4)))
    mask.thumbnail((30,30),Image.Resampling.LANCZOS)
    for y,color in [(0,"#51371d"),(32,"#f4d89c")]:
        icons.paste(color,(index*32+(32-mask.width)//2,y+(32-mask.height)//2,
                           index*32+(32-mask.width)//2+mask.width,y+(32-mask.height)//2+mask.height),mask)
icons.save(out / "Symbols.tga")
# Etchings printed in the left margin beside a destination.
for name, box in [("Chapel", (110, 427, 211, 525)), ("Camp", (105, 540, 216, 623)),
                  ("Village", (108, 647, 211, 729)), ("Fort", (103, 752, 210, 837))]:
    # A transparent ink impression lets the row's vellum show through.
    image = concept.crop(box).convert("L").resize((64, 64), Image.Resampling.LANCZOS)
    stamp = Image.new("RGBA", (64, 64), (73, 49, 24))
    stamp.putalpha(image.point(lambda n: min(225, max(0, (210-n)*1.4))))
    stamp.save(out / (name + ".tga"))
for name, color in [("Pin", "#9b2c21"), ("Current", "#204a30")]:
    im = Image.new("RGBA", (128, 128))
    pen = ImageDraw.Draw(im)
    for bounds, fill in [(6, "#503620"), (10, "#e8bf70"), (17, "#ffedb9"), (21, color)]:
        pen.ellipse((bounds, bounds, 127-bounds, 127-bounds), fill=fill)
    im.resize((32, 32), Image.Resampling.LANCZOS).save(out / (name + ".tga"))


for name, box in [("Unchecked", (55, 382, 82, 409)), ("Checked", (51, 459, 87, 495))]:
    im = concept.crop(box).convert("RGBA").resize((32, 32), Image.Resampling.LANCZOS)
    mask = Image.new("L", (32, 32))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 31, 31), radius=5, fill=255)
    im.putalpha(mask)
    im.save(out / (name + ".tga"))

# Brass field glass for inspecting a writ without adding it to the route.
scope = Image.new("RGBA",(128,128))
pen = ImageDraw.Draw(scope)
pen.rounded_rectangle((9,53,43,75),radius=3,fill="#a4773e",outline="#4c3423",width=4)
pen.rounded_rectangle((33,48,69,79),radius=3,fill="#ddbd78",outline="#4c3423",width=4)
pen.rounded_rectangle((60,42,106,85),radius=5,fill="#b99255",outline="#4c3423",width=4)
pen.line((66,48,101,48),fill="#f4ddb0",width=5)
pen.ellipse((97,40,118,87),fill="#c5a065",outline="#4c3423",width=4)
pen.ellipse((103,46,114,80),fill="#557473",outline="#374b46",width=2)
pen.line((106,52,110,58),fill="#d1dfc5",width=3)
scope.rotate(32,Image.Resampling.BICUBIC).resize((64,64),Image.Resampling.LANCZOS).save(out/"Spyglass.tga")
