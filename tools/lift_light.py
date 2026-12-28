#!/usr/bin/env python3
"""A little cool light everywhere after a bake, so that the darkest corner stays readable: the same for the light map and for the
probes that light objects and players. Once after every bake: lift_light.py assets/shop/pc/light 0.012     (needs OpenEXR, numpy)"""
import re, sys
import numpy as np, OpenEXR
name, much = sys.argv[1], float(sys.argv[2]) * np.array([.92, .97, 1.08])
e = OpenEXR.File(name + ".exr"); c = e.parts[0].channels["RGB"]; c.pixels = (c.pixels.astype(np.float32) + much).astype(np.float16); e.write(name + ".tmp.exr")
import os; os.replace(name + ".tmp.exr", name + ".exr")
t = open(name + ".tres").read(); m = re.search(r'("sh": PackedColorArray\()([^)]*)(\))', t); v = np.array(m[2].split(","), float).reshape(-1, 9, 4)
v[:, 0, :3] += much * 3.545          # an even light of strength 1 has this first coefficient
open(name + ".tres", "w").write(t[:m.start(2)] + ", ".join("%.6g" % x for x in v.ravel()) + t[m.end(2):]); print(name, "lifted,", len(v), "probes")
