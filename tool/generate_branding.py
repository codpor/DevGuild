"""Regenerate DevGuild icons from Flutter's Material terminal glyph.

Requires Pillow and fonttools. Example:
  python tool/generate_branding.py --flutter C:/flutter
The source glyph is Icons.terminal (U+F0589), also used by DevGuildLogo.
"""
import argparse
import shutil
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--flutter', type=Path, required=True)
args = parser.parse_args()
font_dir = args.flutter / 'bin/cache/artifacts/material_fonts'
font_path = font_dir / 'materialicons-regular.otf'
font = TTFont(font_path)
glyphs = font.getGlyphSet()
glyph = glyphs[font.getBestCmap()[0xF0589]]
units = font['head'].unitsPerEm
res = ROOT / 'android/app/src/main/res'

def write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content + '\n', encoding='utf-8')

def mark_path(viewport, glyph_size):
    pen = SVGPathPen(glyphs)
    scale = glyph_size / units
    glyph.draw(TransformPen(pen, (scale, 0, 0, -scale,
                                 (viewport - glyph_size) / 2,
                                 (viewport + glyph_size) / 2)))
    return pen.getCommands()

def vector(viewport, tile, glyph_size, monochrome=False):
    start = (viewport - tile) / 2
    # Rounded tile is generated as a path to support all Android vector renderers.
    radius = tile * 24 / 88
    end = start + tile
    tile_path = (f'M{start+radius},{start} H{end-radius} '
                 f'Q{end},{start} {end},{start+radius} V{end-radius} '
                 f'Q{end},{end} {end-radius},{end} H{start+radius} '
                 f'Q{start},{end} {start},{end-radius} V{start+radius} '
                 f'Q{start},{start} {start+radius},{start} Z')
    background = '' if monochrome else f'<path android:fillColor="#33FFFFFF" android:pathData="{tile_path}"/>'
    return (f'<vector xmlns:android="http://schemas.android.com/apk/res/android" '
            f'android:width="{viewport}dp" android:height="{viewport}dp" '
            f'android:viewportWidth="{viewport}" android:viewportHeight="{viewport}">'
            f'{background}<path android:fillColor="#FFFFFFFF" '
            f'android:pathData="{mark_path(viewport, glyph_size)}"/></vector>')

def icon(size):
    # Render at 4x and downsample so even the mdpi icon has smooth edges.
    n = size * 4
    image = Image.new('RGB', (n, n))
    draw = ImageDraw.Draw(image)
    for y in range(n):
        # Diagonal gradient matching AppTheme.primaryGradient.
        for x in range(n):
            t = (x + y) / (2 * max(1, n - 1))
            image.putpixel((x, y), (round(108 + 48*t), 99, 255))
    overlay = Image.new('RGBA', (n, n))
    od = ImageDraw.Draw(overlay)
    start, end = n * 20 / 128, n * 108 / 128
    od.rounded_rectangle((start, start, end, end), radius=n*24/128,
                         fill=(255, 255, 255, 51))
    image = Image.alpha_composite(image.convert('RGBA'), overlay)
    draw = ImageDraw.Draw(image)
    raster_font = ImageFont.truetype(str(font_path), round(n * 52 / 128))
    char = chr(0xF0589)
    box = draw.textbbox((0, 0), char, font=raster_font)
    draw.text(((n-box[2]-box[0])/2, (n-box[3]-box[1])/2), char,
              font=raster_font, fill='white')
    return image.convert('RGB').resize((size, size), Image.Resampling.LANCZOS)

for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    icon(size).save(res / f'mipmap-{density}/ic_launcher.png')
write(res / 'drawable/devguild_splash.xml', vector(160, 88, 52))
write(res / 'drawable/ic_launcher_foreground.xml', vector(108, 59.4, 35.1))
write(res / 'drawable/ic_launcher_monochrome.xml', vector(108, 59.4, 35.1, True))
write(res / 'values/branding.xml', '<resources><color name="devguild_purple">#6C63FF</color></resources>')
for folder in ['mipmap-anydpi-v26', 'mipmap-anydpi-v33']:
    monochrome = '<monochrome android:drawable="@drawable/ic_launcher_monochrome"/>' if folder.endswith('33') else ''
    write(res / folder / 'ic_launcher.xml',
          '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">'
          '<background android:drawable="@color/devguild_purple"/>'
          '<foreground android:drawable="@drawable/ic_launcher_foreground"/>' + monochrome + '</adaptive-icon>')
for folder in ['drawable', 'drawable-v21']:
    write(res / folder / 'launch_background.xml',
          '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">'
          '<item android:drawable="@color/devguild_purple"/>'
          '<item android:drawable="@drawable/devguild_splash" android:gravity="center" '
          'android:width="160dp" android:height="160dp"/></layer-list>')
for folder in ['values', 'values-night', 'values-v31', 'values-night-v31']:
    extra = '' if not folder.endswith('31') else (
        '<item name="android:windowSplashScreenBackground">@color/devguild_purple</item>'
        '<item name="android:windowSplashScreenAnimatedIcon">@drawable/devguild_splash</item>')
    write(res / folder / 'styles.xml',
          '<resources><style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">'
          '<item name="android:windowBackground">@drawable/launch_background</item>' + extra +
          '<item name="android:windowLightStatusBar">false</item>'
          '<item name="android:statusBarColor">@color/devguild_purple</item>'
          '</style><style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">'
          '<item name="android:windowBackground">@color/devguild_purple</item>'
          '</style></resources>')

branding = ROOT / 'assets/branding'
branding.mkdir(parents=True, exist_ok=True)
icon(512).save(branding / 'devguild-icon.png')
write(branding / 'devguild-logo.svg',
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">'
      '<defs><linearGradient id="bg" x2="1" y2="1"><stop stop-color="#6C63FF"/>'
      '<stop offset="1" stop-color="#9C63FF"/></linearGradient></defs>'
      '<rect width="128" height="128" fill="url(#bg)"/>'
      '<rect x="20" y="20" width="88" height="88" rx="24" fill="white" opacity=".2"/>'
      f'<path fill="white" d="{mark_path(128, 52)}"/></svg>')
shutil.copyfile(font_dir / 'materialicons_license.txt', branding / 'MATERIAL-ICONS-LICENSE.txt')
write(branding / 'README.md',
      '# DevGuild branding\n\nTerminal putih pada bidang ungu, sama dengan `DevGuildLogo` '
      'di login/splash. Glyph Material Icons U+F0589; lisensi disertakan.\n\n'
      'Regenerasi: `python tool/generate_branding.py --flutter C:/flutter` '
      '(Pillow dan fonttools). Android mendukung ikon legacy, adaptive, monochrome, '
      'dan splash Android 12. Nama paket tetap `com.devguild.devguild`.')
print('DevGuild Android branding generated from Icons.terminal.')
