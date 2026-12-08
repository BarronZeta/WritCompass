"""Build native TGA regions from the approved Expedition Seal proof and plates."""
import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

parser = argparse.ArgumentParser()
parser.add_argument("media", type=Path)
out = parser.parse_args().media
art = Path(__file__).resolve().parents[1] / "design" / "expedition"
ref = Image.open(art / "reference.png").convert("RGBA")
resample = Image.Resampling.LANCZOS
out.mkdir(parents=True, exist_ok=True)


def save(name, image, size):
    image.resize(size, resample).save(out / ("HUD" + name + ".tga"))


def tile_fill(target, rect, sample):
    """Reflect the blank painted material at each seam."""
    left, top, right, bottom = rect
    patch = Image.new("RGBA", (right-left, bottom-top))
    for y in range(0, patch.height, sample.height):
        for x in range(0, patch.width, sample.width):
            piece = ImageOps.mirror(sample) if x // sample.width % 2 else sample
            patch.paste(ImageOps.flip(piece) if y // sample.height % 2 else piece, (x, y))
    target.paste(patch, (left, top))


def cutout(rect, radius):
    image = ref.crop(rect)
    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, image.width-1, image.height-1),
                                          radius=radius, fill=255)
    image.putalpha(mask)
    return image


# Separate header and body maintain the badge inset when the body grows for long names.
frame = cutout((333, 159, 1453, 635), 24)
tile_fill(frame, (67, 26, 768, 95), ref.crop((1112, 187, 1270, 256)))
paper = ref.crop((1015, 281, 1110, 327)).convert("RGB")
# Remove the gradient baked into this small swatch before repeating its fibers.
grain = ImageChops.subtract(paper, paper.filter(ImageFilter.GaussianBlur(8)), offset=128)
paper = ImageChops.add(Image.new("RGB",paper.size,(248,218,159)),grain,offset=-128)
tile_fill(frame, (29, 119, 1090, 435), paper)
tile_fill(frame, (52, 435, 1065, 451), paper)
save("Header", frame.crop((0, 0, 1120, 112)), (1024, 128))
save("Body", frame.crop((0, 112, 1120, 476)), (1024, 256))
badge = cutout((422, 192, 527, 253), 9)
tile_fill(badge, (15, 13, 88, 48), ref.crop((442, 205, 448, 229)))
save("Badge", badge, (128, 64))
save("Compass", cutout((1333, 24, 1456, 145), 30), (128, 128))
for name, left, right in (("Button",390,621), ("Planner",1153,1404)):
    face = cutout((left, 507, right, 587), 10)
    tile_fill(face, (18, 14, face.width-18, 65), face.crop((17, 14, 32, 65)))
    save(name, face, (256, 64))

# The approved needle points northeast. Rotate the artwork to true north once,
# so the native bearing calculation stays identical for all four compass points.
needle = ref.crop((812, 648, 978, 792))
mask = Image.new("L", needle.size)
ImageDraw.Draw(mask).polygon([(8,138),(56,66),(18,51),(158,3),(107,135),(92,95)],fill=255)
needle.putalpha(mask)
needle = needle.rotate(47, Image.Resampling.BICUBIC, expand=True)
needle = needle.crop(needle.getbbox())
square = Image.new("RGBA",(192,192))
needle.thumbnail((173,173),resample)
square.paste(needle,((192-needle.width)//2,(192-needle.height)//2))
save("Needle", square, (128,128))

# Stable catalog hub IDs. Each approved six-cell plate reads left-to-right.
plates = [
    [32,34,36,49,40,47], [45,52,31,41,38,42], [48,30,26,35,8,7],
    [11,15,6,13,1,53], [22,9,17,16,19,2],
    [33,56,37,27,10,12], [46,14,24,23,25,5], [39,50,21,43,44,29],
    [28,18,20,55,54,51], [4,3],
]
assert sorted(sum(plates, [])) == list(range(1, 57))
atlas = Image.new("RGBA", (1024,1024))
for index, hubs in enumerate(plates):
    sheet = Image.open(art / f"plate-{index}.jpg").convert("L")
    for cell, hub in enumerate(hubs):
        col, row = cell % 3, cell // 3
        bounds = (col*sheet.width//3, row*sheet.height//2,
                  (col+1)*sheet.width//3, (row+1)*sheet.height//2)
        tone = ImageOps.invert(sheet.crop(bounds).resize((126,126),resample))
        # Feather the ink toward the text side; transparent paper lets the native vellum show.
        feather = Image.new("L",tone.size)
        feather.putdata([int(255*min(1,x/34,(125-x)/6,y/6,(125-y)/6))
                         for y in range(126) for x in range(126)])
        vignette = Image.new("RGBA",tone.size,(98,57,20))
        vignette.putalpha(ImageChops.multiply(tone,feather))
        atlas.paste(vignette,(((hub-1)%8)*128+1,((hub-1)//8)*128+1))
save("Destinations", atlas, atlas.size)
