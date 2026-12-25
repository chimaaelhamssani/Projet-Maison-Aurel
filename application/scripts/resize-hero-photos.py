from PIL import Image
import os

files = {
    "public/images/hero-unsplash-haussmann-building-paris-tr-yrOS24bU.jpg": "Photo 2 - Haussmann",
    "public/images/hero-unsplash-paris-hotel-facade-pAsb9B4HTPI.jpg": "Photo 1 - Batiments blancs",
    "public/images/hero-unsplash-paris-rooftops-zinc-PEMcqBV5L7Q.jpg": "Photo 5 - Vue toit",
    "public/images/hero-unsplash-paris-rooftops-zinc-YGH2qAQIbCc.jpg": "Poster - Sacre-Cœur",
}

for path, label in files.items():
    if not os.path.exists(path):
        print(label, "MANQUE", path)
        continue
    im = Image.open(path).convert("RGB")
    w, h = im.size
    if w != 1920:
        im = im.resize((1920, round(h * 1920 / w)), Image.LANCZOS)
    for q in (70, 68, 65, 60, 55):
        im.save(path, "JPEG", quality=q, optimize=True, progressive=True)
        kb = os.path.getsize(path) / 1024
        if kb < 350:
            print(f"{label} | {im.size[0]}x{im.size[1]} | q{q} | {kb:.0f} Ko | OK <350")
            break
        print(f"{label} | {im.size[0]}x{im.size[1]} | q{q} | {kb:.0f} Ko (trop)")
    else:
        print(label, "encore trop lourd même q55")
