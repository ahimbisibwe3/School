#!/usr/bin/env python3
"""Builds the school's logo and every icon from schools/<school>/badge.png.

    python3 tool/make_icons_from_badge.py <school>

badge.png: a square PNG, ideally with a transparent background.
logo.png (optional, same folder): the wide or square logo for PDFs and letters;
without it the badge is used. Needs Pillow (pip install pillow). Changes the
working copy only (see tool/configure_school.js)."""
import os
import sys

from PIL import Image

if len(sys.argv) != 2:
    sys.exit(__doc__)
folder = os.path.join('schools', sys.argv[1])
badge_path = os.path.join(folder, 'badge.png')
if not os.path.exists(badge_path):
    sys.exit(f'Missing {badge_path}')


def load(path):
    img = Image.open(path).convert('RGBA')
    box = img.getbbox()
    return img.crop(box) if box else img


badge = load(badge_path)
logo = badge
for name in ('logo.png', 'logo.jpg', 'logo.jpeg'):
    p = os.path.join(folder, name)
    if os.path.exists(p):
        logo = load(p)
        break


def fit(src, size, scale=1.0, bg=None):
    canvas = Image.new('RGBA', (size, size), bg or (0, 0, 0, 0))
    b = src.copy()
    b.thumbnail((int(size * scale), int(size * scale)), Image.LANCZOS)
    canvas.alpha_composite(b, ((size - b.width) // 2, (size - b.height) // 2))
    return canvas


def save(img, path, fmt=None, **kw):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, fmt, **kw)


WHITE = (255, 255, 255, 255)
save(fit(logo, 360, 0.96, WHITE).convert('RGB'), 'assets/images/school_logo.jpg', 'JPEG', quality=92)
save(fit(badge, 1000, 1.0), 'assets/icons/app_icon.png')
save(fit(badge, 1024, 0.62), 'assets/icons/app_icon_foreground.png')
save(fit(badge, 1024, 0.86, WHITE), 'assets/icons/app_icon_legacy.png')
save(fit(badge, 512, 0.9, WHITE).convert('RGB'), 'assets/icons/play_store_512.png')
for d, s in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    save(fit(badge, s, 0.9, WHITE), f'android/app/src/main/res/mipmap-{d}/ic_launcher.png')
for d, s in {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}.items():
    save(fit(badge, s, 0.62), f'android/app/src/main/res/drawable-{d}/ic_launcher_foreground.png')
sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
for p in ('packaging/windows/app_icon.ico', 'windows/runner/resources/app_icon.ico'):
    save(fit(badge, 256, 0.96), p, 'ICO', sizes=sizes)
print(f'logo and icons written from schools/{sys.argv[1]}')
