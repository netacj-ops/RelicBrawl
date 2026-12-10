"""render_hf.py at a larger scale, for pose pictures (redraw.py) or a close look:
blender -b <blend> --factory-startup --python tools/art/model3d/big.py -- <scale> <render_hf args>"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
i = sys.argv.index("--")
scale = int(sys.argv[i + 1]); del sys.argv[i + 1]
import render_hf

render_hf.render.SCALE = scale
render_hf.main()
