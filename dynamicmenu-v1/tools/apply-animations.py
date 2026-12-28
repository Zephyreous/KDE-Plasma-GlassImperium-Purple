#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# Lee animations.json y genera Timing.js (que usan los QML del applet).
# Uso:
#   python3 tools/apply-animations.py          -> regenera Timing.js
#   python3 tools/apply-animations.py --kwin   -> además aplica minimizeMs al efecto Magic Lamp de KWin
import json
import pathlib
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
data = json.loads((root / "animations.json").read_text(encoding="utf-8"))

lines = [
    "// Generado por tools/apply-animations.py desde animations.json. No editar a mano.",
    ".pragma library",
    "",
]
for name, entry in data["durations"].items():
    lines.append(f"// {entry['descripcion']}")
    lines.append(f"var {name} = {int(entry['ms'])};")
    lines.append("")
(root / "qml" / "Timing.js").write_text("\n".join(lines), encoding="utf-8")
print("Timing.js generado:", len(data["durations"]), "tiempos")

if "--kwin" in sys.argv:
    ms = str(int(data["durations"]["minimizeMs"]["ms"]))
    subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", "Effect-magiclamp",
                    "--key", "AnimationDuration", ms], check=True)
    subprocess.run(["busctl", "--user", "call", "org.kde.KWin", "/KWin", "org.kde.KWin", "reconfigure"], check=False)
    print("KWin Magic Lamp:", ms, "ms aplicado")
