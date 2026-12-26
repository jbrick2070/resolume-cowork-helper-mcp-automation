#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
screen.py - grab Avenue's window, or just its Composition Monitor, from the screen.

    from resolume_build import screen
    win = screen.grab_window()          # PIL image of the whole Avenue window
    out = screen.grab_monitor()         # just the 16:9 composition output

Windows only (ctypes + PIL.ImageGrab). The process is made DPI-aware so window
coordinates are physical pixels. Avenue is brought to the front first, so this is for
a rig the user has handed over: it takes the screen for a moment.
"""
import contextlib
import ctypes
import ctypes.wintypes as wt
import subprocess
import time

import numpy as np
from PIL import ImageGrab

user32 = ctypes.windll.user32
try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception:
    user32.SetProcessDPIAware()

# Where the Composition Monitor's picture sits inside Avenue's window with the default layout, as fractions
# of the window's client area (measured on this rig: maximised at 3840 x 2112, and in a window of 3817 x 2012).
# The box lies about a pixel inside the picture, so that no line of the window gets into a photograph.
MONITOR = {"x0": 0.0009, "x1": 0.2483, "y_top": 0.3536, "y_bottom": 0.6336}


def avenue_hwnd():
    out = subprocess.check_output(["powershell", "-NoProfile", "-Command",
                                   "(Get-Process Avenue -ErrorAction Stop).MainWindowHandle"], text=True).strip()
    return int(out)


def bring_to_front(hwnd):
    # The ALT tap lets a background process take the foreground (Windows' focus rule).
    user32.keybd_event(0x12, 0, 0, 0)
    user32.keybd_event(0x12, 0, 2, 0)
    user32.ShowWindow(hwnd, 9 if user32.IsIconic(hwnd) else 5)
    user32.SetForegroundWindow(hwnd)
    time.sleep(0.6)


def client_rect(hwnd):
    r = wt.RECT()
    user32.GetClientRect(hwnd, ctypes.byref(r))
    pt = wt.POINT(0, 0)
    user32.ClientToScreen(hwnd, ctypes.byref(pt))
    return pt.x, pt.y, pt.x + r.right, pt.y + r.bottom


def grab_window(hwnd=None, front=True):
    hwnd = hwnd or avenue_hwnd()
    if front:
        bring_to_front(hwnd)
    return ImageGrab.grab(bbox=client_rect(hwnd), all_screens=True)


def monitor_box(size):
    """The 16:9 output inside the Composition Monitor panel, in window-image pixels."""
    w, h = size
    x0, x1 = int(MONITOR["x0"] * w), int(MONITOR["x1"] * w)
    top, bottom = MONITOR["y_top"] * h, MONITOR["y_bottom"] * h
    mw = x1 - x0
    mh = int(round(mw * 9 / 16.0))
    if mh > bottom - top:                       # panel shorter than 16:9: fit by height
        mh = int(bottom - top)
        mw = int(round(mh * 16 / 9.0))
        x0 = x0 + ((x1 - x0) - mw) // 2
    y0 = int(top + ((bottom - top) - mh) / 2.0)
    return x0, y0, x0 + mw, y0 + mh


def grab_monitor(hwnd=None, front=True):
    win = grab_window(hwnd, front)
    return win.crop(monitor_box(win.size))


@contextlib.contextmanager
def pinned(hwnd):
    """Avenue on top for the length of a with block, however the block ends."""
    pin(hwnd)
    try:
        yield hwnd
    finally:
        pin(hwnd, False)


def sample_luma(hwnd, seconds, size=(64, 36)):
    """The Composition Monitor as fast as the desktop redraws: (times, frames), frames 0..1.
    ImageGrab copies the whole screen for every frame, which is far too slow to catch a flash."""
    left, top, right, bottom = client_rect(hwnd)
    x0, y0, x1, y1 = monitor_box((right - left, bottom - top))
    gdi = ctypes.windll.gdi32
    for fn in (user32.GetDC, gdi.CreateCompatibleDC, gdi.CreateDIBSection, gdi.SelectObject):
        fn.restype = ctypes.c_void_p
    w, h = size
    info = (ctypes.c_uint32 * 10)(40, w, ctypes.c_uint32(-h).value, 1 | 32 << 16)      # BITMAPINFOHEADER
    bits = ctypes.c_void_p()
    source = ctypes.c_void_p(user32.GetDC(None))
    memory = ctypes.c_void_p(gdi.CreateCompatibleDC(source))
    bitmap = ctypes.c_void_p(gdi.CreateDIBSection(memory, info, 0, ctypes.byref(bits), None, 0))
    old = ctypes.c_void_p(gdi.SelectObject(memory, bitmap))
    gdi.SetStretchBltMode(memory, 4)                                                   # HALFTONE averages
    times, frames = [], []
    try:
        start = time.perf_counter()
        while not times or times[-1] < seconds:
            ctypes.windll.dwmapi.DwmFlush()
            gdi.StretchBlt(memory, 0, 0, w, h, source, left + x0, top + y0, x1 - x0, y1 - y0, 0x00CC0020)
            gdi.GdiFlush()
            bgra = np.frombuffer(ctypes.string_at(bits, w * h * 4), np.uint8).reshape(h, w, 4)
            times.append(time.perf_counter() - start)
            frames.append(bgra[:, :, :3] @ np.array([0.0722, 0.7152, 0.2126], np.float32) / 255.0)
    finally:
        gdi.SelectObject(memory, old)
        gdi.DeleteObject(bitmap)
        gdi.DeleteDC(memory)
        user32.ReleaseDC(None, source)
    return times, frames


def pin(hwnd, on=True):
    """Keep Avenue above every other window while frames are captured (the capture reads the screen, so anything
    on top of the Composition Monitor ends up in the frames). Call pin(hwnd, False) when done."""
    HWND_TOPMOST, HWND_NOTOPMOST, SWP_NOMOVE, SWP_NOSIZE, SWP_SHOWWINDOW = -1, -2, 0x2, 0x1, 0x40
    user32.SetWindowPos(hwnd, HWND_TOPMOST if on else HWND_NOTOPMOST, 0, 0, 0, 0,
                        SWP_NOMOVE | SWP_NOSIZE | (SWP_SHOWWINDOW if on else 0))
