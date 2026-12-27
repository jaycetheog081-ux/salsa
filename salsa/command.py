#!/usr/bin/env python3
"""The `salsa` command for a-Shell. Installed by install.sh into
~/Documents/bin/salsa; it runs the Salsa installer package in
~/Documents/.salsa/app."""

import os
import sys

APP = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".salsa", "app")
if APP not in sys.path:
    sys.path.insert(0, APP)

try:
    from salsa import launcher
except Exception:
    print("Salsa isn't installed yet. Paste the install line again:")
    print("curl -fsSL https://jaycetheog081-ux.github.io/salsa/install.sh | sh")
    sys.exit(1)

sys.exit(launcher.run(sys.argv[1:]))
