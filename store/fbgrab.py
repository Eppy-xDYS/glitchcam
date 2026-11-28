#!/usr/bin/env python3
"""Save the CardputerZero screen (/dev/fb0, 320x170 RGB565) as a PNG.

Used to make the Store screenshots, which must be exactly 320x170:
    python3 store/fbgrab.py shot.png
"""

import sys

import numpy as np
from PIL import Image

W, H = 320, 170

raw = np.fromfile("/dev/fb0", dtype="<u2", count=W * H).reshape(H, W)
r = ((raw >> 11) & 0x1F).astype(np.uint16) * 255 // 31
g = ((raw >> 5) & 0x3F).astype(np.uint16) * 255 // 63
b = (raw & 0x1F).astype(np.uint16) * 255 // 31
Image.fromarray(np.dstack([r, g, b]).astype(np.uint8), "RGB").save(sys.argv[1])
