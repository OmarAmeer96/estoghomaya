#!/usr/bin/env python3
"""Two sheets for things that never move: goods for the backs of the shelves, and the paper on the walls. Writes build/objects/{goods,papers}_*.png"""
import math, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from paint import *; import art, spec
C = 512
def cell(w, h, back, f): a = art.Art(w, h, back); f(a); return a.done()
def pasta(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#e2b33c"); [a.line([(-a.w / 2 + i * .022, .55 + .02 * (i % 3)), (-a.w / 2 + i * .022, .96)], "#c98f22" if i % 2 else "#f0ce6c", .012) for i in range(24)]; a.rect(-a.w / 2, .1, a.w, .4, "#1f4e9a"); a.star(0, .2, .07, "#e2b33c", 7, .5); a.text(0, .33, "السبع سنابل", "Rakkas", .11, "#fff", maxw=a.w * .9); a.text(0, .43, "SPAGHETTI مكرونة"[:9], "Oswald", .04, "#e2b33c"); a.rect(-a.w / 2, 0, a.w, .05, "#1f4e9a"); a.rect(-a.w / 2, .95, a.w, .05, "#1f4e9a")
def flour(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#ece4d0"); a.band(.08, .03, "#a8322b"); a.band(.9, .03, "#a8322b"); a.poly([(-.05, .3), (.05, .3), (.07, .5), (-.07, .5)], "#a8322b"); [a.poly([(0, .3), (.17 * math.cos(t), .3 + .17 * math.sin(t)), (.17 * math.cos(t + .28), .3 + .17 * math.sin(t + .28))], "#5a7a9a") for t in (.4, 1.97, 3.54, 5.11)]; a.text(0, .6, "دقيق الطاحونة", "Lalezar", .09, "#a8322b", maxw=a.w * .85); a.text(0, .71, "EL-TAHOUNA FLOUR", "AbrilFatface", .035, "#5a7a9a"); a.text(0, .8, "١ كجم", "ReadexPro", .05, "#444")
def sugar(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#f4f1ea"); a.rect(-a.w / 2, .2, a.w, .5, "#2b6cb0"); a.rays(0, .45, .24, 16, "#3f86cd", .02); a.text(0, .38, "سكر", "Lalezar", .17, "#fff"); a.text(0, .56, "الغيطان", "Rakkas", .13, "#ffd84d"); a.text(0, .8, "SUGAR 1 KG", "Oswald", .055, "#2b6cb0")
def coffee(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#4a2417"); a.border(.04, .06, "#c79a4b", "#4a2417"); a.border(.9, .06, "#c79a4b", "#4a2417"); a.oval(0, .42, .19, .19, "#c79a4b"); a.oval(0, .42, .175, .175, "#f1e2c3"); a.oval(0, .43, .08, .06, "#4a2417"); [a.line([(x + .012 * math.sin(t * .9), .355 - .011 * t) for t in range(9)], "#4a2417", .008) for x in (-.04, 0, .04)]; a.text(0, .7, "بن الفجر", "ArefRuqaa-Bold", .12, "#f1e2c3", maxw=a.w * .85); a.text(0, .82, "EL-FAGR COFFEE", "AbrilFatface", .035, "#c79a4b")
def oil(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#d8a21e"); a.rect(-a.w / 2, .3, a.w, .5, "#f7f2df"); a.band(.3, .02, "#1f7a3a"); a.band(.78, .02, "#1f7a3a"); a.oval(0, .43, .1, .1, "#f0b91f"); a.rays(0, .43, .14, 14, "#f0b91f", .09); a.oval(0, .43, .055, .055, "#6b3b12"); a.text(0, .61, "زيت دوّار", "Lalezar", .1, "#1f7a3a", maxw=a.w * .8); a.text(0, .71, "DAWWAR OIL", "Oswald", .04, "#a8322b"); a.rect(-a.w / 2, 0, a.w, .12, "#a8322b")
def jam(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#5c0f12"); a.rect(-a.w / 2, .32, a.w, .48, "#fbf3e2"); a.oval(0, .48, .1, .1, "#c0322b"); a.poly([(-.05, .4), (0, .36), (.05, .4)], "#2f7a3a"); a.text(0, .66, "مربى الهنا", "Lemonada", .075, "#8c1b1b", maxw=a.w * .8); a.text(0, .75, "EL-HANA JAM", "Oswald", .03, "#2f7a3a"); [a.rect(-a.w / 2 + i * .05, 0, .025, .14, "#fbf3e2") for i in range(12)]
def tissue(a):
    a.rect(-a.w / 2, 0, a.w, 1, "#f3c9d6"); a.oval(0, .42, .2, .16, "#fff"); a.text(0, .4, "مناديل", "Lalezar", .1, "#c44b78"); a.text(0, .5, "ريشة", "Lemonada", .07, "#2b6cb0"); a.poly([(-.12, .75), (.12, .62), (.05, .78)], "#fff"); a.text(0, .86, "RISHA", "BebasNeue", .09, "#c44b78")
def plain(a): a.rect(-a.w / 2, 0, a.w, 1, "#d9d2c2"); a.rect(-a.w / 2, 0, a.w, .25, "#b9b4a8"); a.rect(-a.w / 2, .5, a.w, .25, "#8c1b1b"); a.rect(-a.w / 2, .75, a.w, .25, "#1f4e9a")
def goods():
    s = Sheet.__new__(Sheet); s.name, s.L, s.seed = "goods", {}, 31; s.col = np.zeros((T, T, 3), np.float32); s.rough = np.full((T, T), .42, np.float32); s.metal = np.zeros((T, T), np.float32); s.ao = np.ones((T, T), np.float32); s.h = np.zeros((T, T), np.float32); s.printed = np.ones((T, T), np.float32); s.edge = np.zeros((T, T), np.float32); s.n = None
    for i, f in enumerate((pasta, flour, sugar, coffee, oil, jam, tissue, plain)): s.put([i % 4 * C, i // 4 * 2 * C, C, 2 * C], cell(C, 2 * C, "#888", f), 0)
    card(s, .1, (.8, .75, .66), .42); s.dust(.22); s.grime(.35); s.save()
# ---- paper on the walls: (x, y, w, h) in the sheet, used by shop.py too
PAPERS = {"calendar": (0, 0, 620, 900), "credit": (640, 0, 900, 520), "cola": (0, 920, 760, 1120), "tea": (780, 540, 760, 1000), "prices": (1560, 0, 480, 760), "open": (1560, 780, 480, 300), "ledger": (780, 1560, 700, 480), "clock": (1500, 1100, 540, 540), "note": (1500, 1660, 540, 380)}
def papers():
    from PIL import ImageDraw
    s = Sheet.__new__(Sheet); s.name, s.L, s.seed = "papers", {}, 77; s.col = np.full((T, T, 3), .7, np.float32); s.rough = np.full((T, T), .8, np.float32); s.metal = np.zeros((T, T), np.float32); s.ao = np.ones((T, T), np.float32); s.h = np.zeros((T, T), np.float32); s.printed = np.ones((T, T), np.float32); s.edge = np.zeros((T, T), np.float32); s.n = None
    def calendar(a):
        a.rect(-a.w / 2, 0, a.w, 1, "#f2ecdb"); a.rect(-a.w / 2, 0, a.w, .42, "#7fb3b0"); a.poly([(-.3, .42), (-.05, .12), (.2, .42)], "#d9ab63"); a.poly([(-.05, .12), (.2, .42), (.05, .42)], "#a87a3b"); a.poly([(.05, .42), (.2, .22), (.34, .42)], "#cf9f57"); a.oval(-.22, .1, .045, .045, "#f3d27a"); a.text(0, .48, "ديسمبر ١٩٨٩", "Rakkas", .075, "#a8322b"); 
        for i, d in enumerate("سبت أحد اتنين تلات أربع خميس جمعة".split()): a.text(.29 - i * .097, .555, d, "ReadexPro", .021, "#1f4e9a")
        for i in range(31): c = (i + 6) % 7; r = (i + 6) // 7; a.text(.29 - c * .097, .62 + r * .062, str(i + 1).translate(str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")), "ReadexPro", .036, "#a8322b" if c == 6 else "#222")
        a.text(0, .975, "هدية بقالة عم شوقي", "ReemKufi", .03, "#1f4e9a")
    def credit(a): a.rect(-a.w / 2, 0, a.w, 1, "#caa877"); a.text(0, .3, "الشكك ممنوع", "ArefRuqaa-Bold", .34, "#7a1712", maxw=a.w * .85); a.text(0, .68, "والزعل مرفوع", "ArefRuqaa-Bold", .3, "#1b2a55", maxw=a.w * .8)
    def cola_ad(a):
        a.rect(-a.w / 2, 0, a.w, 1, "#f2c230"); a.rays(0, .55, .9, 24, "#f7d878", .1); a.oval(0, .28, .31, .17, "#b3161b"); a.oval(0, .28, .29, .155, "#2a1210"); a.text(0, .25, "فرفشة", "Lalezar", .18, "#f6efe0", maxw=.5); a.text(0, .36, "Farfasha", "Lobster", .06, "#f2b632")
        a.poly([(-.05, .45), (.05, .45), (.055, .55), (.11, .64), (.11, .92), (-.11, .92), (-.11, .64), (-.055, .55)], "#2a1210"); a.rect(-.11, .68, .22, .12, "#b3161b"); a.text(0, .74, "فرفشة", "Lalezar", .06, "#fff"); a.rect(-.055, .435, .11, .03, "#b3161b"); a.text(0, .965, "اشرب وفرفش", "ReemKufi", .05, "#b3161b")
    def tea_ad(a): a.rect(-a.w / 2, 0, a.w, 1, "#0f4a3c"); a.border(.02, .05, "#d9ae4b", "#0f4a3c"); a.border(.93, .05, "#d9ae4b", "#0f4a3c"); a.oval(0, .42, .3, .24, "#d9ae4b"); a.oval(0, .42, .285, .225, "#f3e6c4"); a.poly([(-.1, .3), (.1, .3), (.075, .55), (-.075, .55)], "#7a1f08"); a.rect(-.1, .27, .2, .03, "#e8dcc0"); [a.line([(x, .25), (x + .02, .22), (x - .01, .19)], "#8a8170", .008) for x in (-.04, .03)]; a.text(0, .75, "شاي العمدة", "Katibeh", .15, "#f3e6c4", maxw=a.w * .85); a.text(0, .87, "كوباية تعدل المزاج", "ReemKufi", .05, "#d9ae4b")
    def prices(a):
        a.rect(-a.w / 2, 0, a.w, 1, "#e9e2cf"); a.text(0, .08, "أسعار اليوم", "ArefRuqaa-Bold", .09, "#1b2a55", maxw=a.w * .9)
        for i, (n, p) in enumerate((("سكر", "٦٠ ق"), ("رز", "٥٥ ق"), ("زيت", "١٢٠ ق"), ("شاي", "٧٥ ق"), ("صابون", "٣٠ ق"), ("كبريت", "٥ ق"))): a.text(.14, .21 + i * .125, n, "ArefRuqaa-Regular", .075, "#1b2a55"); a.text(-.16, .21 + i * .125, p, "ArefRuqaa-Regular", .07, "#7a1712"); a.line([(-.28, .275 + i * .125), (.28, .275 + i * .125)], "#9fb6cc", .004)
    def openn(a): a.rect(-a.w / 2, 0, a.w, 1, "#7a1712"); a.rect(-a.w / 2 + .05, .06, a.w - .1, .88, "#7a1712", .04, "#f3e6c4", .025); a.text(0, .47, "مغلق", "Lalezar", .5, "#f3e6c4")
    def ledger(a): a.rect(-a.w / 2, 0, a.w, 1, "#23365f"); a.rect(-.45, .28, .9, .4, "#efe6cd", .03); a.text(0, .47, "دفتر الشكك", "ArefRuqaa-Bold", .2, "#1b2a55", maxw=.8)
    def clock(a):
        a.oval(0, .5, .5, .5, "#e9e2cf")
        for i, d in enumerate("١٢ ١ ٢ ٣ ٤ ٥ ٦ ٧ ٨ ٩ ١٠ ١١".split()): t = i / 12 * math.tau - math.pi / 2; a.text(.38 * math.cos(t), .5 + .38 * math.sin(t), d, "ReadexPro", .1, "#222")
        for i in range(60): t = i / 60 * math.tau; a.line([(.47 * math.cos(t), .5 + .47 * math.sin(t)), (.455 * math.cos(t), .5 + .455 * math.sin(t))], "#222", .006)
        a.line([(0, .5), (.17, .62)], "#111", .026); a.line([(0, .5), (.04, .16)], "#111", .018); a.oval(0, .5, .025, .025, "#7a1712")
    def note(a): a.rect(-a.w / 2, 0, a.w, 1, "#f3efe3"); [a.line([(-a.w / 2, .14 + i * .14), (a.w / 2, .14 + i * .14)], "#a9c3da", .006) for i in range(6)]; a.text(.1, .21, "أم حسن: ٣ جنيه", "ArefRuqaa-Regular", .13, "#1f3a6e"); a.text(.1, .49, "الأسطى رجب: جنيه", "ArefRuqaa-Regular", .13, "#1f3a6e"); a.text(.1, .77, "كريم: لبان", "ArefRuqaa-Regular", .13, "#1f3a6e")
    for n, f in {"calendar": calendar, "credit": credit, "cola": cola_ad, "tea": tea_ad, "prices": prices, "open": openn, "ledger": ledger, "clock": clock, "note": note}.items(): x, y, w, h = PAPERS[n]; s.put(PAPERS[n], cell(w, h, "#ccc", f)); s.edges([PAPERS[n]], 14)
    card(s, .45, (.78, .72, .6), .78); s.dust(.12); s.grime(.55, (.3, .2, .1)); s.save()
if __name__ == "__main__": goods(); papers()
