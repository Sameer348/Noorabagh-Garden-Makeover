"""Moti alone and large, for the app icon and the banner: blender -b -P render/icon.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *

s = reset()
s.view_settings.view_transform, s.view_settings.look = 'Standard', 'None'
s.view_settings.exposure = -.3
camera((0, -9.5, .1), (0, 0, -.42), 1400, 1400, ortho=4.1)
sun((.5, .8, -.8), 2.3, 'FFEBD2', .3, 'C8D8F0', .7)
lamp(-4, -5, 3, 3, 260, 'FFF3E2')
lamp(4, 2, 3, 2, 260, 'FFD9A8')
rnd.seed(4)
moti(False)
shoot('out/icon/moti_big.png')
wipe()
