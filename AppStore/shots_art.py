"""Art-directed App Store screenshots. Each app passes its own style JSON, so no two apps share a look.
usage: python3 shots_art.py SRC_DIR OUT_DIR style.json slides.json
slides.json: [{"img":"3_0.png","title":"Never miss a *dose*","sub":"...","tag":"DOSE"}]
 - *word* in title gets the highlighter mark.
style.json keys: paper, ink, accents[list], highlight, font_title, font_sub, font_tag, grain(0-1),
 shapes[list of circle|arch|block|stripe|blob|ring], shadow[x,y] (hard), radius, tilt[list deg], layouts[list top|bottom]
"""
import sys, json, random, math, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

src, out, style, slides = sys.argv[1], sys.argv[2], json.load(open(sys.argv[3])), json.load(open(sys.argv[4]))
S = style; F = '/home/claude/fonts/'
hexc = lambda h: tuple(int(h.lstrip('#')[i:i+2], 16) for i in (0, 2, 4))
PAPER, INK = hexc(S['paper']), hexc(S['ink']); ACC = [hexc(c) for c in S['accents']]; HI = hexc(S['highlight'])

def grain(im, amt):
    if amt <= 0: return im
    n = Image.effect_noise(im.size, 64).convert('L').point(lambda v: 128 + (v - 128) * amt)
    return ImageChops.overlay(im, Image.merge('RGB', (n, n, n)))

def shape(d, kind, box, col, W):
    x0, y0, x1, y1 = box
    if kind == 'circle': d.ellipse(box, fill=col)
    elif kind == 'ring': d.ellipse(box, outline=col, width=int(W * .035))
    elif kind == 'arch':
        d.rectangle([x0, (y0 + y1) / 2, x1, y1], fill=col); d.pieslice([x0, y0, x1, y0 + (x1 - x0)], 180, 360, fill=col)
    elif kind == 'block': d.rounded_rectangle(box, int(W * .03), fill=col)
    elif kind == 'stripe':
        for i in range(5): d.rectangle([x0, y0 + i * (y1 - y0) / 5, x1, y0 + i * (y1 - y0) / 5 + (y1 - y0) / 10], fill=col)
    elif kind == 'blob':
        cx, cy, r = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2
        pts = [(cx + r * (1 + .12 * math.sin(a * 3) + .08 * math.cos(a * 5)) * math.cos(a), cy + r * (1 + .12 * math.sin(a * 3) + .08 * math.cos(a * 5)) * math.sin(a)) for a in [i * math.pi / 60 for i in range(120)]]
        d.polygon(pts, fill=col)

def asterisk(d, cx, cy, r, col, w):
    for a in range(0, 180, 45):
        t = math.radians(a); d.line([(cx - r * math.cos(t), cy - r * math.sin(t)), (cx + r * math.cos(t), cy + r * math.sin(t))], fill=col, width=w)

def wrap(d, words, f, maxw):
    lines = [[]]
    for w in words:
        t = ' '.join(x.strip('*') for x in lines[-1] + [w])
        if d.textlength(t, font=f) <= maxw or not lines[-1]: lines[-1].append(w)
        else: lines.append([w])
    return lines

def make(W, H, folder):
    os.makedirs(folder, exist_ok=True)
    wide = W / H > .6
    for n, sl in enumerate(slides):
        rnd = random.Random(n * 7 + 3)
        im = Image.new('RGB', (W, H), PAPER); d = ImageDraw.Draw(im)
        acc = ACC[n % len(ACC)]; kind = S['shapes'][n % len(S['shapes'])]
        layout = S['layouts'][n % len(S['layouts'])]; tilt = S['tilt'][n % len(S['tilt'])]
        # big background shape behind the phone
        sz = W * (1.05 if not wide else .8)
        cx = W * (.72 if n % 2 else .28); cy = H * (.66 if layout == 'top' else .36)
        shape(d, kind, [cx - sz / 2, cy - sz / 2, cx + sz / 2, cy + sz / 2], acc, W)
        # small decorations
        # text block
        ft = ImageFont.truetype(F + S['font_title'], int(W * (.095 if not wide else .075)))
        fs = ImageFont.truetype(F + S['font_sub'], int(W * .036))
        fg = ImageFont.truetype(F + S['font_tag'], int(W * .034))
        lines = wrap(d, sl['title'].split(), ft, W * .84)
        th = len(lines) * ft.size * 1.08 + fs.size * 2.6
        ty = H * .06 if layout == 'top' else H - th - H * .05
        tx = W * .08
        # tag sticker
        tag = f"#{n + 1:02d} / {sl.get('tag', '').upper()}"
        tw = d.textlength(tag, font=fg); pad = fg.size * .6
        st = Image.new('RGBA', (int(tw + pad * 2 + 8), int(fg.size * 2 + 8)), (0, 0, 0, 0)); sd = ImageDraw.Draw(st)
        sd.rectangle([6, 6, st.width - 1, st.height - 1], fill=INK)
        sd.rectangle([0, 0, st.width - 7, st.height - 7], fill=HI if n % 2 == 0 else (255, 253, 248), outline=INK, width=3)
        sd.text((pad, fg.size * .45), tag, font=fg, fill=INK)
        st = st.rotate(rnd.choice([-3, -2, 2, 3]), expand=True, resample=Image.BICUBIC)
        sty = ty - st.height * .2 if layout == 'bottom' else ty
        im.paste(st, (int(tx), int(sty)), st)
        ty = sty + st.height + fg.size * .6
        for line in lines:
            x = tx
            for w in line:
                word = w.strip('*') + ' '
                ww = d.textlength(word, font=ft)
                if w.startswith('*'):
                    d.rectangle([x - 6, ty + ft.size * .55, x + ww - d.textlength(' ', font=ft) + 6, ty + ft.size * 1.0], fill=HI)
                d.text((x, ty), word, font=ft, fill=INK); x += ww
            ty += ft.size * 1.08
        d.text((tx, ty + fs.size * .4), sl['sub'], font=fs, fill=INK + (0,) if False else tuple(int(c * .75 + p * .25) for c, p in zip(INK, PAPER)))
        # phone
        sc = Image.open(src + sl['img']).convert('RGB')
        if layout == 'top': py0 = ty + fs.size * 2.4; avail = H - py0 + H * .12
        else: avail = (H - th - H * .05) - H * .03 - st.height + H * .1; py0 = -H * .1
        pw = min(W * (.74 if not wide else .5), avail * sc.width / sc.height); ph = pw * sc.height / sc.width
        sc = sc.resize((int(pw), int(ph)), Image.LANCZOS)
        bw = max(8, int(pw * .028)); r = int(pw * .12)
        fr = Image.new('RGBA', (int(pw + 2 * bw), int(ph + 2 * bw)), (0, 0, 0, 0)); fd = ImageDraw.Draw(fr)
        fd.rounded_rectangle([0, 0, fr.width - 1, fr.height - 1], r + bw, fill=INK)
        m = Image.new('L', sc.size, 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, sc.width - 1, sc.height - 1], r, fill=255)
        fr.paste(sc, (bw, bw), m)
        sx, sy = [int(v * W / 1206) for v in S['shadow']]
        sh = Image.new('RGBA', (fr.width + sx, fr.height + sy), (0, 0, 0, 0))
        shm = fr.split()[3]; sh.paste(Image.new('RGBA', fr.size, INK + (255,)), (sx, sy), shm); sh.paste(fr, (0, 0), fr)
        sh = sh.rotate(tilt, expand=True, resample=Image.BICUBIC)
        px = int((W - sh.width) / 2 + (W * .03 if n % 2 else -W * .03))
        im.paste(sh, (px, int(py0)), sh)
        dd = ImageDraw.Draw(im)
        ax = W * (.9 if n % 2 == 0 else .1); ay = (ty + fs.size * 3) if layout == 'top' else (H * .6)
        asterisk(dd, ax, ay, W * .03, INK, max(3, W // 200))
        im = grain(im, S.get('grain', 0))
        im.save(f'{folder}/{n + 1:02d}.png')

make(1206, 2622, out + '/iphone_6.9_1206x2622'); make(1398, 2034, out + '/1398x2034'); make(2064, 2752, out + '/ipad_13_2064x2752')
