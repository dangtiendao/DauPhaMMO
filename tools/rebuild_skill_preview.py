#!/usr/bin/env python3
"""
Wrapper tương thích ngược: chuyển tiếp sang trình đóng gói hợp nhất
`tools/rebuild_project_demo.py` -> `tools/project_demo.html`.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import rebuild_project_demo  # noqa: E402

if __name__ == "__main__":
    raise SystemExit(rebuild_project_demo.main())
