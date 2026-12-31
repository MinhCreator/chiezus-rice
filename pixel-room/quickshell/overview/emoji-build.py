#!/usr/bin/env python3
"""Builds emoji.json for the Super+. picker from Unicode's own data (English names).
Usage: emoji-build.py FOLDER   (en.json den.json from unicode-org/cldr-json, test.txt = emoji-test.txt)
Only emoji the installed Twemoji font can draw are kept. Each one: [emoji, name, search words, and its light-skin version if it has skin tones]."""
import json, os, re, subprocess, sys
d = sys.argv[1]
font = subprocess.run(["fc-match", "-f", "%{file}", "Twemoji"], capture_output=True, text=True).stdout
have = set()
for r in subprocess.run(["fc-query", "-f", "%{charset}", font], capture_output=True, text=True).stdout.split():
    a, _, b = r.partition("-"); have.update(range(int(a, 16), int(b or a, 16) + 1))
names = {}
for f in ("en", "den"):
    j = json.load(open(f"{d}/{f}.json")); j = j.get("annotations") or j["annotationsDerived"]
    for k, v in j["annotations"].items():
        names.setdefault(k.replace("️", ""), []).extend(v.get("tts", []) + v.get("default", []))
out, group, light = [], "", {}
for line in open(f"{d}/test.txt", encoding="utf8"):
    if line.startswith("# group:"): group = line.split(":", 1)[1].strip(); continue
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E[\d.]+ (.+)", line)
    if not m or group == "Component": continue
    cps = [int(c, 16) for c in m[1].split()]
    if any(0x1F3FB <= c <= 0x1F3FF for c in cps):          # all light (the picker swaps in the tone you like)
        if not any(0x1F3FC <= c <= 0x1F3FF for c in cps): light["".join(chr(c) for c in cps if c not in (0x1F3FB, 0xFE0F))] = m[2]
        continue
    if any(c not in have for c in cps if c not in (0xFE0F, 0x200D, 0x20E3) and not 0xE0000 <= c <= 0xE007F): continue
    words = list(dict.fromkeys(w.lower() for w in [m[3]] + names.get(m[2].replace("️", ""), [])))
    out.append([m[2], m[3], " ".join(words)])
for e in out:
    v = light.get(e[0].replace("\ufe0f", ""))
    if v: e.append(v)
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "emoji.json"), "w"), ensure_ascii=False, separators=(",", ":"))
print(len(out), "emoji")
