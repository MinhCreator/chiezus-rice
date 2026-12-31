#!/usr/bin/env python3
# The UFO's speed race (Super+N, NetworkPanel.qml): runs Ookla's speedtest and says what it sees, a line at a time:
#   down MBPS PART | up MBPS PART | done DOWN UP PING | missing | failed
# (it accepts Ookla's terms for you: https://www.speedtest.net/about/eula)
import json, os, shutil, signal, subprocess, sys

say = lambda *a: print(*a, flush=True)
cmd = shutil.which("speedtest")
if not cmd:
    say("missing"); sys.exit()
p = subprocess.Popen([cmd, "--accept-license", "--accept-gdpr", "--format=jsonl", "--progress=yes", "--progress-update-interval=200"],
                     stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
signal.signal(signal.SIGTERM, lambda *_: (p.kill(), os._exit(0)))      # the panel was closed: stop at once
mbps = lambda d: d.get("bandwidth", 0) * 8 / 1e6
done = False
for line in p.stdout:
    try:
        j = json.loads(line)
    except ValueError:
        continue
    t = j.get("type")
    if t in ("download", "upload"):
        say("down" if t == "download" else "up", "%.1f %.2f" % (mbps(j[t]), j[t].get("progress", 0)))
    elif t == "result":
        done = True
        say("done %.1f %.1f %.0f" % (mbps(j["download"]), mbps(j["upload"]), j.get("ping", {}).get("latency", 0)))
if not done:
    say("failed")
