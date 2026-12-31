#!/usr/bin/env python3
"""Runs the released Windows zip on a real Windows machine with real clicks and keys.
windows_test.py open     the program as anybody starts it: full screen, menus, a room, a second player, a round begun with the mouse and keys
windows_test.py rounds   the app hosts two whole rounds for three copies, minimised for a while; then it joins a room of another copy ("hosts" or "joins": only one of the two)
windows_test.py onhosts, onjoins   online rounds over the real internet with an Android emulator on another machine (.github/android-test.sh onjoins or onhosts); needs ROOM1 and ROOM2
windows_test.py backup   the usual way to the room list is blocked for the game, only Windows' own curl.exe gets through
Needs dl/estoghomaya-windows.zip. Writes out/."""
import ctypes, faulthandler, json, os, re, subprocess, sys, threading, time, zipfile
from ctypes import wintypes as wt
U = ctypes.WinDLL("user32", use_last_error=True); U.SetProcessDPIAware()
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(ROOT); OUT = ROOT + "/out"; os.makedirs(OUT, exist_ok=True)
def give_up(): print("  FAILED  still busy after 4500 seconds", flush=True); faulthandler.dump_traceback(all_threads=True); end_all(); time.sleep(2); os._exit(1)
clock = threading.Timer(4500, give_up); clock.daemon = True; clock.start(); bad = 0; kids = []
SMALL = [] if sys.argv[1] == "open" else ["--resolution", "640x360"]
WHERE = OUT + "/unzipped"; EXE = WHERE + "/Estoghomaya/Estoghomaya.exe"
def check(ok, what): global bad; bad += not ok; print("  ok     " if ok else "  FAILED ", what, flush=True); return ok
def text(f):
    try: return open(f, encoding="utf-8", errors="replace").read()
    except OSError: return ""
def wait_for(f, pattern, seconds):
    end = time.time() + seconds
    while time.time() < end:
        m = re.search(pattern, text(f))
        if m: return m
        time.sleep(.4)
def run(log, *words, headless=False):
    p = subprocess.Popen([EXE, "--log-file", log, *(["--headless"] if headless else SMALL), "--", "--map=" + os.environ.get("MAP", "shop"), *words], cwd=os.path.dirname(EXE), stdout=subprocess.DEVNULL, stderr=open(log + ".err", "w"), stdin=subprocess.DEVNULL); kids.append(p); threading.Thread(target=watch, args=(p, log), daemon=True).start(); return p
def watch(p, log):            # says when a program ends by itself, and how
    code = p.wait()
    if p in kids: print(f"        {os.path.basename(log)}: ended with code {code & 0xffffffff:#x} after its line: {text(log).strip().splitlines()[-1][:120] if text(log).strip() else ''} | {text(log + '.err')[-600:]}", flush=True)
def state():                  # what is still there and how much memory is free
    r = subprocess.run(["powershell", "-NoProfile", "-Command", "Get-Process Estoghomaya -ErrorAction SilentlyContinue | % { \"$($_.Id) $([int]($_.PrivateMemorySize64/1MB)) MB, processor $([int]$_.CPU) s, answers $($_.Responding)\" }; \"free $([int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)) MB\""], capture_output=True, text=True); print("        " + r.stdout.strip().replace("\n", "\n        "), flush=True)
def window(pid):
    found = []
    @ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
    def each(h, _):
        p = wt.DWORD(); U.GetWindowThreadProcessId(h, ctypes.byref(p))
        if p.value == pid and U.IsWindowVisible(h): found.append(h)
        return True
    U.EnumWindows(each, 0); return found[0] if found else None
def rect(h): r = wt.RECT(); U.GetWindowRect(h, ctypes.byref(r)); return r.left, r.top, r.right, r.bottom
def key(vk, s=.25): U.keybd_event(vk, U.MapVirtualKeyW(vk, 0), 0, 0); time.sleep(s); U.keybd_event(vk, U.MapVirtualKeyW(vk, 0), 2, 0); time.sleep(.2)
def click(x, y): U.SetCursorPos(int(x), int(y)); time.sleep(.5); U.mouse_event(2, 0, 0, 0, 0); time.sleep(.4); U.mouse_event(4, 0, 0, 0, 0); time.sleep(.3)
def picture(name):
    try: from PIL import ImageGrab; ImageGrab.grab().convert("RGB").save(f"{OUT}/{name}.jpg", quality=90)
    except Exception as e: print("        no picture:", e)
def buttons(log):
    m = re.findall(r"tell (\{.*\})", text(log)); return json.loads(m[-1]) if m else {"buttons": {}}
def press(log, word, h):
    for _ in range(90):       # without a graphics card a picture can take many seconds
        b = next((v for k, v in buttons(log)["buttons"].items() if word in k), None)
        if b: break
        time.sleep(1)
    if not check(b, f"there is a button {word}"): print("        ", buttons(log)); return False
    x, y, *_ = rect(h); click(x + b[0], y + b[1]); return True
def share(p, cores): k = ctypes.WinDLL("kernel32"); k.OpenProcess.restype = wt.HANDLE; k.SetProcessAffinityMask.argtypes = [wt.HANDLE, ctypes.c_size_t]; k.SetProcessAffinityMask(k.OpenProcess(0x0600, False, p.pid), cores)
def end_all():
    for p in kids: subprocess.run(["taskkill", "/F", "/T", "/PID", str(p.pid)], capture_output=True)
    kids.clear(); time.sleep(2)
def clean(log): check("SCRIPT ERROR" not in text(log) and "handle_crash" not in text(log), "no errors in " + os.path.basename(log))

def open_():
    log = OUT + "/open.log"; t = time.time(); game = run(log, "--bot=tell", "--players=9", "--tell", "--no_measure", "--language=ar", "--patient", "--tiny"); m = wait_for(log, r"tell .*home", 480)
    if not check(m, "it opens, first page after %.0f s" % (time.time() - t)): print(text(log)[-2500:]); picture("open_0_failed"); return
    print("        ", "\n         ".join(re.findall(r".*(?:Vulkan|D3D12|OpenGL).*", text(log))[:3])); h = window(game.pid); r = rect(h); w, hh = U.GetSystemMetrics(0), U.GetSystemMetrics(1)
    check(r[0] <= 0 and r[1] <= 0 and r[2] >= w and r[3] >= hh, f"it fills the {w} x {hh} screen"); U.SetForegroundWindow(h); time.sleep(4); picture("open_1_home")
    if not press(log, "افتح", h): return
    code = wait_for(log, r" code (\d{6}) at", 60)
    if not check(code, "a click on Create room opens a room"): print(text(log)[-1500:]); picture("open_2_failed"); return
    time.sleep(12); picture("open_2_room"); guest = OUT + "/open_guest.log"; run(guest, "--bot=lobby", "--name=Guest", "--no_save", "--no_measure", "--join=" + code[1], "--no_broadcast", "--for=400", "--patient", "--set=pc", headless=True)
    if not check(wait_for(guest, "joined", 240), "a second player gets in by the code"): print(text(guest)[-1200:]); return
    time.sleep(12); picture("open_3_two")
    if not press(log, "ابدأ", h): return
    check(wait_for(guest, r"role (\w+)", 150), "a click on Start begins the round"); time.sleep(6); picture("open_4_round")
    key(0x57, 2.5); [(U.mouse_event(1, 40, 0, 0, 0), time.sleep(.05)) for _ in range(15)]; time.sleep(2); picture("open_5_walked"); key(0x20); key(0x1B); time.sleep(3); picture("open_6_menu"); key(0x1B); time.sleep(2)
    key(0x7A); time.sleep(5); r = rect(h); check(r[2] - r[0] < w or r[3] - r[1] < hh or r[1] > 0, f"F11 makes a window {r}"); picture("open_7_window"); check(game.poll() is None, "it still runs"); clean(log); clean(guest)

def rounds(which=("hosts", "joins")):
    ALL = ["--bot=play", "--no_save", "--no_measure", "--window", "--free_mouse", "--set=pc", "--rounds=2", "--preset=low", "--patient"]
    for what in which:
        L = f"{OUT}/{what}_"; app, copies = L + "app.log", [L + f"copy{i}.log" for i in range(3)]
        if what == "hosts":
            game = run(app, *ALL, "--name=Windows", "--host", "--players=4", "--tiny", "--linger=9"); m = wait_for(app, r" code (\d{6}) at", 480)
            if not check(m, "the Windows app opens a room"): print(text(app)[-1500:]); return
            for i, f in enumerate(copies): run(f, *ALL, f"--name=Copy{i}", "--join=127.0.0.1", headless=True)
        else:
            run(copies[0], *ALL, "--name=Copy0", "--host", "--players=4", "--linger=9", headless=True); time.sleep(6)
            for i, f in enumerate(copies[1:]): run(f, *ALL, f"--name=Copy{i + 1}", "--join=127.0.0.1", headless=True)
            game = run(app, *ALL, "--name=Windows", "--join=127.0.0.1", "--tiny", "--linger=9")
        if what == "hosts" and wait_for(app, r"role \w+", 120): time.sleep(15); picture("hosts_playing"); h = window(game.pid); U.ShowWindow(h, 6); time.sleep(12); U.ShowWindow(h, 9); check(game.poll() is None, "minimised for 12 seconds while hosting")
        check(wait_for(app, r"round 2 done", 3600), "two whole rounds"); state(); time.sleep(5); picture(what + "_end"); all_ = [text(f) for f in [app, *copies]]
        for r in (1, 2): e = {(re.findall(rf"round {r} done, winner (\w+)", t) or [None])[0] for t in all_}; check(len(e) == 1 and None not in e, f"{what}: round {r} ended the same for all four: {e}")
        s = [re.findall(r"role \w+ (seed \d+ first .*)", t) for t in all_]; check(len(s[0]) >= 2 and all(x == s[0] for x in s), f"{what}: everybody had the same shop {s[0]}"); print("        roles:", [re.findall(r"role (\w+)", t) for t in all_])
        for f in [app, *copies]: clean(f)
        end_all()

def online(which):
    ALL = ["--bot=play", "--no_save", "--no_measure", "--window", "--free_mouse", "--set=pc", "--rounds=2", "--preset=low", "--patient", "--online", "--name=Windows", "--tiny", "--linger=9"]
    for what, words in (("hosts", ["--host", "--players=3", "--room=" + os.environ["ROOM1"]]), ("joins", ["--join=" + os.environ["ROOM2"], "--retry"])):
        if what != which: continue
        log = f"{OUT}/online_{what}.log"; run(log, *ALL, *words)
        ok = wait_for(log, r"round 2 done|BOT .* ended", 4500); check(ok and "round 2 done" in ok[0], f"online, Windows {what}: two whole rounds"); time.sleep(12)
        print("\n".join("        " + l[:170] for l in re.findall(r".*(?:online\]|delay to|role \w+ seed|done, winner| ended |did not count).*", text(log))[-30:])); clean(log); end_all()

def backup():
    rule = ["netsh", "advfirewall", "firewall"]; subprocess.run([*rule, "add", "rule", "name=estoghomaya-test", "dir=out", "action=block", "program=" + EXE.replace("/", "\\"), "protocol=TCP", "enable=yes"], check=True)
    log = OUT + "/backup.log"; run(log, "--bot=lobby", "--no_save", "--no_measure", "--window", "--online", "--host", "--name=Windows", "--for=40", headless=True)
    check(wait_for(log, r"online\] room \d+ is open", 300), "a room opens through curl.exe while the game itself is blocked"); print("\n".join("        " + l[:170] for l in re.findall(r".*online\].*", text(log))[:14])); clean(log); end_all()
    subprocess.run([*rule, "delete", "rule", "name=estoghomaya-test"])

zipfile.ZipFile("dl/estoghomaya-windows.zip").extractall(WHERE); print("in the zip:", {f: os.path.getsize(os.path.dirname(EXE) + "/" + f) for f in os.listdir(os.path.dirname(EXE))})
try: {"open": open_, "rounds": rounds, "hosts": lambda: rounds(["hosts"]), "joins": lambda: rounds(["joins"]), "onhosts": lambda: online("hosts"), "onjoins": lambda: online("joins"), "backup": backup}[sys.argv[1]]()
finally: end_all()
print(bad, "failed", flush=True); os._exit(bad > 0)
