"""Crop the owner's four supplied fuel tank silhouettes to an export-safe atlas."""
import hashlib
import sys
from pathlib import Path
from PIL import Image, ImageDraw

src = Path(sys.argv[1])
assert hashlib.sha256(src.read_bytes()).hexdigest() == "9c9a35714896bf627e34f8ddfbab2d76ab72268794f49cb021e4ce87b4d73639"
im = Image.open(src).convert("RGBA")
assert im.size == (1254, 1254)
# Outlines are traced on a 720px reference; exclude the printed directions and backgrounds.
paths = [
 "52,227 52,83 59,74 76,66 76,44 88,34 115,26 154,24 178,25 215,30 250,38 253,24 253,13 260,9 273,8 280,16 281,29 273,34 272,48 287,64 301,68 306,82 306,176 311,209 309,218 294,219 289,239 293,270 292,288 252,291 227,282 207,291 164,291 146,282 108,289 70,293 66,275 73,252 67,235",
 "413,216 416,80 425,66 439,57 439,42 445,31 458,30 466,37 464,49 486,39 503,32 523,24 557,24 582,30 603,36 632,53 639,66 656,76 662,91 662,215 650,220 647,252 655,276 650,290 610,291 584,280 561,282 555,294 518,294 511,282 475,277 464,293 425,292 425,275 430,249 426,222",
 "49,598 55,566 56,402 65,395 76,394 76,373 83,362 97,359 107,369 111,386 142,380 151,372 170,369 213,372 244,380 270,396 284,420 286,483 286,502 304,503 318,514 325,536 326,560 333,576 332,607 297,611 284,601 269,616 274,640 233,642 212,631 178,635 167,627 130,628 118,646 79,645 78,629 83,607 69,596",
 "399,599 403,571 412,547 412,536 422,526 437,530 438,426 453,406 475,390 510,379 522,374 555,373 574,382 580,367 589,357 601,357 610,368 609,382 628,380 649,392 660,406 666,424 666,591 671,611 671,635 632,643 622,633 600,638 571,630 528,636 489,642 454,643 445,626 454,611 434,601",
]
cell = 208
atlas = Image.new("RGBA", (cell * 2, cell * 2))
for i,s in enumerate(paths):
    points = [tuple(round(int(a)*1254/720) for a in coord.split(',')) for coord in s.split()]
    mask = Image.new("L",im.size);ImageDraw.Draw(mask).polygon(points,fill=255)
    box = mask.getbbox(); part=im.crop(box); part.putalpha(mask.crop(box))
    height=192; width=round(part.width*height/part.height)
    part=part.resize((width,height),Image.Resampling.LANCZOS)
    atlas.alpha_composite(part,(cell*(i%2)+(cell-width)//2,cell*(i//2)+cell-height-2))
atlas.quantize(colors=240,method=Image.Quantize.FASTOCTREE).save(sys.argv[2],optimize=True)
