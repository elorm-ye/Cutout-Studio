"""Verify the manual update entry point in the real release APK."""
import re
import subprocess
import time
import xml.etree.ElementTree as ET

PACKAGE = "com.cutoutstudio.cutout_studio"

def adb(*args):
    return subprocess.check_output(["adb", *args], text=True, stderr=subprocess.STDOUT)

def screen():
    adb("shell", "uiautomator", "dump", "/sdcard/cutout-update-smoke.xml")
    return ET.fromstring(adb("shell", "cat", "/sdcard/cutout-update-smoke.xml"))

def find(label, *, tap=False, seconds=45):
    labels = (label,) if isinstance(label, str) else label
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        try:
            root = screen()
            for node in root.iter("node"):
                text = node.get("text", "") + " " + node.get("content-desc", "")
                if any(option.lower() in text.lower() for option in labels):
                    if tap:
                        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds", "")))
                        adb("shell", "input", "tap", str((x1+x2)//2), str((y1+y2)//2))
                    print("Verified:", label, flush=True)
                    return
        except (subprocess.CalledProcessError, ET.ParseError, ValueError):
            pass
        time.sleep(1)
    raise RuntimeError(f"Screen did not show: {label}")

# The workflow installed exactly this APK and ran its signed inference test.
adb("shell", "am", "force-stop", PACKAGE)
print(adb("shell", "am", "start", "-W", "-n", PACKAGE + "/.MainActivity"))
find("Create New Poster")
find("Settings", tap=True)
sizes = re.findall(r"(\d+)x(\d+)", adb("shell", "wm", "size"))
width, height = map(int, sizes[-1])
for _ in range(8):
    try:
        find("App updates", tap=True, seconds=4)
        break
    except RuntimeError:
        adb("shell", "input", "swipe", str(width // 2), str(int(height * 0.8)),
            str(width // 2), str(int(height * 0.3)), "500")
else:
    raise RuntimeError("App updates entry missing")
find("Installed: v")
find("Automatically check for updates")
find(["No verified in-app update", "latest verified version", "is available",
      "Could not check for updates"], seconds=90)
adb("shell", "input", "keyevent", "KEYCODE_BACK")
find("Settings")
assert adb("shell", "pidof", PACKAGE).strip()
print("CUTOUT_ANDROID_UPDATE_SMOKE_OK")
