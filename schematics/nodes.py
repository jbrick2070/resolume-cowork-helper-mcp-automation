"""Eight nodes of the radio-play workflow, each as two sheets: the box with all its names, and the wires that leave it.
The names stand on the first sheet: the second one glows, and letters would smear.

Class names and socket names are those of the workflow itself. What stands inside each box is a picture of the node's job,
drawn by us. The two sheets have the same size and fit on each other, so that a VJ can take one of them away.
"""
import math

from pen import SIGNAL, Sheet, bezier, smooth

L, R, T, B = 420, 1500, 90, 990                       # the box
FIRST, STEP = 300, 92                                 # the first socket, and from one to the next
FLOOR = 640                                           # the picture stands below this line


def page(s, x, y, w, h, lines=5, fill=.1, hole=True):
    s.poly([(x, y), (x + w - 34, y), (x + w, y + 34), (x + w, y + h), (x, y + h)], fill=fill, hole=hole, w=5)
    s.line([(x + w - 34, y), (x + w - 34, y + 34), (x + w, y + 34)], 4)
    for i in range(lines):
        long = (.72, .9, .55, .84, .64, .78)[i % 6]
        s.line([(x + 22, y + 62 + i * 30), (x + 22 + (w - 44) * long, y + 62 + i * 30)], 6, ink=.8)


def sound(s, x0, x1, y, high, seed=0, kind=SIGNAL, w=6, step=15):
    n = int((x1 - x0) / step)
    for i in range(n + 1):
        a = abs(math.sin(i * .9 + seed) * math.sin(i * .37 + seed * 2.1)) * .85 + .15
        s.line([(x0 + i * step, y - high * a), (x0 + i * step, y + high * a)], w, kind)


def lock(s, x, y, k=1.0):
    s.arc(x, y - 34 * k, 34 * k, 180, 360, w=9)
    for d in (-34, 34):
        s.line([(x + d * k, y - 34 * k), (x + d * k, y)], 9)
    s.rect(x - 56 * k, y, 112 * k, 86 * k, r=10, fill=.45, line=6, hole=True)
    s.dot(x, y + 36 * k, 11 * k, SIGNAL)
    s.line([(x, y + 36 * k), (x, y + 62 * k)], 7, SIGNAL)


def frames(s, x, y, n, w=120, h=92, gap=10):
    s.rect(x - 12, y - 32, n * (w + gap) + 14, h + 64, fill=.12, line=5, hole=True)
    for i in range(n):
        s.rect(x + i * (w + gap), y, w, h, fill=.32, line=4)
        for k in range(3):
            for yy in (y - 24, y + h + 10):
                s.rect(x + i * (w + gap) + 8 + k * 42, yy, 22, 13, r=3, fill=.8, line=0)


def writer(s):
    page(s, 580, FLOOR, 270, 290, 7)
    s.line([(860, 900), (1010, 750)], 14)                               # the pen
    s.poly([(860, 900), (872, 868), (892, 888)], fill=.9, w=0)
    s.line(smooth([(700, 902), (740, 890), (775, 910), (815, 892), (856, 900)]), 6, SIGNAL)
    for i, y in enumerate((FLOOR + 30, FLOOR + 120, FLOOR + 210)):      # three people who will speak
        s.circle(1130, y + 6, 20, fill=.4, w=4)
        s.arc(1130, y + 66, 38, 180, 360, w=5)
        s.line([(1190, y + 14), (1190 + (180, 120, 150)[i], y + 14)], 8, ink=.8)
        s.line([(1190, y + 44), (1190 + (110, 170, 90)[i], y + 44)], 8, ink=.8)


def freeze(s):
    for i in range(3):
        page(s, 560 + i * 190, FLOOR + 10 + i * 22, 230, 240, 5, .1 + .06 * i)
    s.wire(bezier((660, 940), (740, 975), (820, 975), (880, 950)), 7)
    lock(s, 1270, 760, 1.25)


def cast(s):
    for i in range(3):
        y = FLOOR + 40 + i * 100
        s.circle(590, y - 16, 19, fill=.4, w=4)
        s.arc(590, y + 40, 36, 180, 360, w=5)
        s.line([(660, y + 4), (860, y + 4)], 6, SIGNAL)
        sound(s, 1090, 1370, y + 4, 36, i * 1.7)
    lock(s, 960, 740, 1.3)


def voices(s):
    for i in range(3):
        y = FLOOR + 40 + i * 100
        s.rect(560, y - 32, 250, 66, r=12, fill=.12, line=5)
        s.line([(584, y - 10), (584 + (180, 140, 196)[i], y - 10)], 7, ink=.85)
        s.line([(584, y + 14), (584 + (120, 190, 90)[i], y + 14)], 7, ink=.85)
        s.wire([(824, y), (940, y)], 6)
        sound(s, 975, 1370, y, 38, i * 2.3 + .4)


def sequencer(s):
    for i, clips in enumerate((((0, 150), (330, 190), (640, 170)), ((170, 140), (540, 80)))):
        y = FLOOR + 70 + i * 120
        s.line([(560, y + 52), (1380, y + 52)], 3, ink=.6)
        for x, w in clips:
            s.rect(570 + x, y - 40, w, 82, r=8, fill=.2, line=5)
            sound(s, 586 + x, 556 + x + w, y, 28, x * .01 + i, step=14)
    for i in range(9):
        s.line([(570 + i * 100, 912), (570 + i * 100, 930 if i % 2 else 942)], 4)
    s.line([(1010, FLOOR), (1010, 945)], 7, SIGNAL)                     # where it is now
    s.poly([(992, FLOOR - 4), (1028, FLOOR - 4), (1010, FLOOR + 24)], fill=1, w=0, kind=SIGNAL)


def assembler(s):
    s.rect(560, FLOOR, 360, 96, r=10, fill=.16, line=5)
    sound(s, 584, 896, FLOOR + 48, 34, .4)
    s.rect(1010, FLOOR, 360, 96, r=10, fill=.16, line=5)
    for i in range(4):                                                  # music
        x, y = 1070 + i * 76, FLOOR + 66 - (i % 3) * 9
        s.circle(x, y, 14, ry=11, fill=1, w=0, kind=SIGNAL)
        s.line([(x + 13, y), (x + 13, y - 48)], 5, SIGNAL)
    s.wire(bezier((740, FLOOR + 108), (740, FLOOR + 170), (850, FLOOR + 150), (860, FLOOR + 198)), 6)
    s.wire(bezier((1190, FLOOR + 108), (1190, FLOOR + 170), (1080, FLOOR + 150), (1070, FLOOR + 198)), 6)
    s.rect(560, FLOOR + 208, 810, 100, r=10, fill=.26, line=6)
    sound(s, 584, 1350, FLOOR + 258, 38, 1.2)


def render(s):
    for k in range(3):
        frames(s, 590 + k * 46, FLOOR + 40 + k * 82, 5, 128, 60)


def mux(s):
    frames(s, 575, FLOOR + 40, 3, 112, 80)
    sound(s, 575, 950, FLOOR + 250, 42, .8)
    s.wire(bezier((975, FLOOR + 80), (1050, FLOOR + 80), (1050, FLOOR + 140), (1105, FLOOR + 146)), 7)
    s.wire(bezier((975, FLOOR + 250), (1050, FLOOR + 250), (1050, FLOOR + 190), (1105, FLOOR + 184)), 7)
    page(s, 1125, FLOOR + 20, 240, 290, 0, .2)
    s.poly([(1205, FLOOR + 110), (1205, FLOOR + 230), (1305, FLOOR + 170)], fill=.95, w=0, kind=SIGNAL)


NODES = [("node_writer", "OTR_LedgerScriptWriter", ["gate_in"], ["script_text", "script_json", "news_used"], writer),
         ("node_freeze", "OTR_LedgerFreezeCascade", ["script_text", "script_json", "news_used"], ["script_json", "v2_ledger_json"], freeze),
         ("node_cast", "OTR_CastLock", ["script_json"], ["ledger_json"], cast),
         ("node_voices", "OTR_BatchCharacterVoices", ["script_json", "ledger_json", "gate_in"], ["character_audio", "done"], voices),
         ("node_sequencer", "OTR_SceneSequencer", ["tts_audio_clips", "announcer_audio_clips", "script_json"], ["scene_audio"], sequencer),
         ("node_assembler", "OTR_EpisodeAssembler", ["scene_audio", "music_cue_audio", "video_policy_json"], ["episode_audio", "output_path", "audio_done"], assembler),
         ("node_render", "OTR_VideoRenderBatch", ["patched_ledger_json", "master_audio_path", "image_done"], ["clip_manifest_json"], render),
         ("node_mux", "OTR_MasterAudioMux", ["silent_video_path", "master_audio_path", "audio_done"], ["EPISODE.MP4"], mux)]


def socket(s, x, y):
    s.circle(x, y, 19, fill=.9, w=4, kind=SIGNAL, hole=True)


if __name__ == "__main__":
    for name, title, inputs, outputs, picture in NODES:
        s = Sheet(name)
        s.rect(L, T, R - L, B - T, r=26, fill=.05, line=7)
        s.line([(L, T + 122), (R, T + 122)], 5)
        s.label(L + 40, T + 62, title, size=70, anchor="l")
        for i, text in enumerate(inputs):
            y = FIRST + i * STEP
            s.wire(bezier((30, y + (i - 1) * 46 + 30), (190, y + (i - 1) * 46 + 30), (230, y), (L - 26, y)), 8, arrow=False)
            socket(s, L, y)
            s.label(L + 40, y, text, size=50, anchor="l")
        for i, text in enumerate(outputs):
            socket(s, R, FIRST + i * STEP)
            s.label(R - 40, FIRST + i * STEP, text, size=50, anchor="r")
        picture(s)
        assert s.save(), name
        o = Sheet(name + "_out")
        for i, text in enumerate(outputs):
            y = FIRST + i * STEP
            socket(o, R, y)
            o.wire(bezier((R + 26, y), (1690, y), (1730, y + (i - 1) * 46 + 30), (1890, y + (i - 1) * 46 + 30)), 8, arrow=False)
        assert o.save(), name
