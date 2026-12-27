"""Writes lib/spots.dart from the layer positions that render/pack.py saved: python3 tool/spots.py DIR"""
import json, sys
out = ["// Written by tool/spots.py: where each rendered layer sits on the garden canvas.", "const spots = <Map<String, (double, double, double, double)>>["]
for a in range(6):
    s = json.load(open(f'{sys.argv[1]}/{a}.json'))
    out.append('  {' + ', '.join(f"'{k}': ({x}, {y}, {w}, {h})" for k, (x, y, w, h) in s.items()) + '},')
open('lib/spots.dart', 'w').write('\n'.join(out + ['];', '']))
