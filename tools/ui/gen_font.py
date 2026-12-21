"""Lilita One (OFL) + eksik Türkçe harfler (ğ Ğ ş Ş İ) → assets/fonts/ShadowDisplay.ttf
OFL "ayrılmış ad" kuralı gereği türetilen dosya başka adla kaydedilir.
Kullanım: python3 gen_font.py LilitaOne-Regular.ttf cikti.ttf"""
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen

t = TTFont(sys.argv[1]); gs = t.getGlyphSet(); cm = t.getBestCmap()
G = lambda ch: cm[ord(ch)]
def contours(name):
    p = DecomposingRecordingPen(gs); gs[name].draw(p)
    out, cur = [], []
    for op in p.value:
        cur.append(op)
        if op[0] in ("closePath", "endPath"): out.append(cur); cur = []
    return out
def play(cs, pen):
    for c in cs:
        for op, a in c: getattr(pen, op)(*a)
def bounds(cs):
    b = BoundsPen(gs); play(cs, b); return b.bounds
def save(ch, uname, base, parts):
    pen = TTGlyphPen(None); play(contours(base), pen)
    for cs, m in parts: play(cs, TransformPen(pen, m))
    g = pen.glyph()
    t.setGlyphOrder(t.getGlyphOrder() + [uname]) if uname not in t.getGlyphOrder() else None
    t["glyf"][uname] = g
    g.recalcBounds(t["glyf"])
    t["hmtx"][uname] = (t["hmtx"][base][0], g.xMin)
    for tb in t["cmap"].tables:
        if tb.isUnicode(): tb.cmap[ord(ch)] = uname

if __name__ == "__main__":
    dot = max(contours(G("i")), key=lambda c: bounds([c])[1])      # i noktası
    bI, bd = bounds(contours(G("I"))), bounds([dot])
    # sedil: Ç'nin C taban çizgisinin altında kalan parçası (ayrı kontur) — değilse ¸ harfi
    ced = contours(G("¸")); bc = bounds(ced)
    gap = 46
    k = min(1.0, (bI[2]-bI[0])*1.0/(bd[2]-bd[0]))
    save("İ", "Idotaccent", G("I"), [([dot], (k,0,0,k*.86, (bI[0]+bI[2])/2-(bd[0]+bd[2])/2*k, bI[3]+gap-bd[1]*k*.86))])
    # kısa işareti: iki yay arası dolgu
    def breve(cx, y, w, h, th):
        p = TTGlyphPen(None)
        pts = [("moveTo", ((cx-w/2, y+h),)), ("qCurveTo", ((cx-w/2+4, y), (cx, y))), ("qCurveTo", ((cx+w/2-4, y), (cx+w/2, y+h))),
               ("lineTo", ((cx+w/2-th, y+h),)), ("qCurveTo", ((cx+w/2-th-6, y+th), (cx, y+th))), ("qCurveTo", ((cx-w/2+th+6, y+th), (cx-w/2+th, y+h))), ("closePath", ())]
        # saat yönü (dolgu) için ters çevir
        rev = [("moveTo", ((cx-w/2, y+h),)), ("lineTo", ((cx-w/2+th, y+h),)), ("qCurveTo", ((cx-w/2+th+6, y+th), (cx, y+th))), ("qCurveTo", ((cx+w/2-th-6, y+th), (cx+w/2-th, y+h))),
               ("lineTo", ((cx+w/2, y+h),)), ("qCurveTo", ((cx+w/2-4, y), (cx, y))), ("qCurveTo", ((cx-w/2+4, y), (cx-w/2, y+h))), ("closePath", ())]
        return rev
    for ch, un, b, w in [("ğ","gbreve","g",300),("Ğ","Gbreve","G",330)]:
        bb = bounds(contours(G(b)))
        save(ch, un, G(b), [([breve((bb[0]+bb[2])/2, bb[3]+34, w, 128, 84)], (1,0,0,1,0,0))])
    for ch, un, b in [("ş","scedilla","s"),("Ş","Scedilla","S")]:
        bb = bounds(contours(G(b)))
        save(ch, un, G(b), [(ced, (1,0,0,1,(bb[0]+bb[2])/2-(bc[0]+bc[2])/2, 0))])
    for n in t["name"].names:
        if n.nameID in (1,3,4,6,16): n.string = "ShadowDisplay" if n.nameID == 6 else "Shadow Display"
    yM = max(t["glyf"][x].yMax for x in ("Idotaccent","Gbreve"))
    t["OS/2"].usWinAscent = max(t["OS/2"].usWinAscent, yM)
    t.save(sys.argv[2])
    print("asc", t["hhea"].ascent, "desc", t["hhea"].descent, "yMax", yM)
