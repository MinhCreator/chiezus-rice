#!/usr/bin/env python3
"""Numbers for the aquarium (Tank.qml): one JSON line every 1.5 s. Programs are put together with everything they started
(a browser and its tabs are one fish). Nothing here wakes the NVIDIA card: it is only asked when it is already awake."""
import json, os, re, glob, sys, time, subprocess
HZ, PAGE, N = os.sysconf("SC_CLK_TCK"), os.sysconf("SC_PAGE_SIZE"), os.cpu_count()
ROOTS = {"systemd", "Hyprland", ".Hyprland-wrapp", "start-hyprland", "init", "login", "sddm", "sddm-helper", "qs", "quickshell", ".quickshell-wra", "kitty", "zsh", "bash", "fish", "sh", "uwsm", "tmux: server", "sudo", "kthreadd"}
def rd(p, d=""):
    try:
        with open(p) as f: return f.read()
    except OSError: return d
def first(pat, name=None):
    for p in sorted(glob.glob(pat)):
        if name is None or rd(os.path.join(os.path.dirname(p), "name")).strip() in name: return p
temp = first("/sys/class/hwmon/hwmon*/temp1_input", ("k10temp", "coretemp", "zenpower"))
gpu = next((p for p in sorted(glob.glob("/sys/class/drm/card*/device/gpu_busy_percent"))), None)
nv = next((os.path.dirname(p) for p in glob.glob("/sys/bus/pci/devices/*/vendor") if rd(p).strip() == "0x10de" and rd(os.path.dirname(p) + "/class").startswith("0x03")), None)
def cpu():
    f = [int(x) for x in rd("/proc/stat").split("\n")[0].split()[1:]]; return sum(f[:8]), f[3] + f[4]
def net():
    rx = tx = 0
    for l in rd("/proc/net/dev").split("\n")[2:]:
        p = l.replace(":", " ").split()
        if len(p) > 9 and p[0] != "lo" and not p[0].startswith(("tailscale", "docker", "veth", "br-", "virbr", "wg", "tun")): rx += int(p[1]); tx += int(p[9])
    return rx, tx
def procs():
    P = {}
    for d in os.listdir("/proc"):
        if not d.isdigit(): continue
        s = rd(f"/proc/{d}/stat")
        if not s: continue
        a, b = s.index("("), s.rindex(")"); f = s[b + 2:].split()
        if f[0] == "Z": continue
        m = rd(f"/proc/{d}/statm").split()
        P[int(d)] = [s[a + 1:b], int(f[1]), int(f[11]) + int(f[12]), (int(m[1]) - int(m[2])) * PAGE if len(m) > 2 else 0]
    return P
bat = next((d for d in glob.glob("/sys/class/power_supply/*") if rd(d + "/type").strip() == "Battery" and rd(d + "/scope").strip() != "Device"), None)
def battery():
    if not bat: return None
    g = lambda k: float(rd(f"{bat}/{k}", "0").strip() or 0)
    v = g("voltage_now") / 1e6; w = g("power_now") / 1e6 or g("current_now") / 1e6 * v; e = g("energy_now") / 1e6 or g("charge_now") / 1e6 * v
    on = rd(bat + "/status").strip() == "Discharging"
    return {"on": on, "w": round(abs(w), 1), "pct": g("capacity"), "left": round(e / abs(w), 1) if on and abs(w) > 0.5 else 0}
dri, turn = {}, 0
def drawing(P):                 # seconds of graphics work per program (my own ones; the kernel counts them per open window device)
    global turn
    if turn % 8 == 0:
        dri.clear()
        for p in P:
            try: l = [f for f in os.listdir(f"/proc/{p}/fd") if os.readlink(f"/proc/{p}/fd/{f}").startswith("/dev/dri/")]
            except OSError: continue
            if l: dri[p] = l
    turn += 1; T, seen = {}, set()
    for p, l in dri.items():
        for f in l:
            t = rd(f"/proc/{p}/fdinfo/{f}"); i = re.search(r"drm-client-id:\s*(\d+)", t); m = re.search(r"drm-engine-gfx:\s*(\d+)", t)
            if i and m and i[1] not in seen: seen.add(i[1]); T[p] = T.get(p, 0) + int(m[1]) / 1e9
    return T
def groups(P):
    top, G, D = {}, {}, drawing(P)
    def head(p):
        seen = []
        while p not in top:
            seen.append(p); n, pp = P[p][0], P[p][1]
            if pp not in P or pp <= 2 or P[pp][0] in ROOTS: top[p] = p; break
            p = pp
        r = top[p]
        for x in seen: top[x] = r
        return r
    for p, (n, pp, t, m) in P.items():
        if pp == 2 or p == 2 or not m: continue
        h = head(p); exe = os.path.basename((rd(f"/proc/{h}/cmdline").split("\0")[0] or "").split(" ")[0]); name = exe if exe.startswith(P[h][0][:15]) and exe else P[h][0]
        g = G.setdefault(name, {"name": name, "mem": 0, "t": 0, "g": 0, "pids": []}); g["mem"] += m; g["t"] += t; g["g"] += D.get(p, 0); g["pids"].append(p)
    return G
pc, pn, pt, pg = cpu(), net(), time.time(), groups(procs())
ate = {}
time.sleep(0.5)
while True:
    c, n, t, g = cpu(), net(), time.time(), groups(procs()); dt, dc = t - pt, max(1, c[0] - pc[0])
    mem = {l.split(":")[0]: int(l.split()[1]) * 1024 for l in rd("/proc/meminfo").split("\n") if l}
    v = os.statvfs("/")
    nvs = rd(nv + "/power/runtime_status").strip() if nv else ""
    L = sorted(g.values(), key=lambda x: -x["mem"])
    for x in L: x["cpu"] = round(max(0, x["t"] - pg.get(x["name"], x)["t"]) / HZ / dt * 100, 1)
    # who eats the battery: its share of the work (a busy screen card counts double). The kernel keeps real watts per program secret, so this is a good guess.
    for x in L: x["hungry"] = x["cpu"] / 100 + 2 * min(1, max(0, x["g"] - pg.get(x["name"], x)["g"]) / dt)
    whole = sum(x["hungry"] for x in L) or 1; B = battery()
    for x in L: ate[x["name"]] = x["eat"] = round(0.65 * ate.get(x["name"], x["hungry"] / whole) + 0.35 * x["hungry"] / whole, 3)
    busy = sorted(L, key=lambda x: -x["cpu"])[:3]; show = L[:9] + [x for x in busy if (x["cpu"] > 3 or x["eat"] > 0.1) and x not in L[:9]]
    out = {"cpu": round(1 - (c[1] - pc[1]) / dc, 3), "cores": N, "temp": int(rd(temp, "0")) / 1000 if temp else 0, "mem": mem["MemTotal"] - mem["MemAvailable"], "memTotal": mem["MemTotal"],
           "swap": mem["SwapTotal"] - mem["SwapFree"], "gpu": int(rd(gpu, "0") or 0) / 100 if gpu else -1, "nv": nvs, "down": max(0, n[0] - pn[0]) / dt, "up": max(0, n[1] - pn[1]) / dt,
           "disk": (v.f_blocks - v.f_bfree) * v.f_frsize, "diskTotal": v.f_blocks * v.f_frsize, "count": len(L), "bat": B, "apps": [{k: x[k] for k in ("name", "mem", "cpu", "pids", "eat")} for x in show[:11]]}
    try: print(json.dumps(out), flush=True)
    except BrokenPipeError: sys.exit()
    pc, pn, pt, pg = c, n, t, g
    time.sleep(1.5)
