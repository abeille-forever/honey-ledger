"""Generate the loot sounds in HoneyLedger/Media/Sounds (all original, nothing sampled).

Run:  pip install numpy scipy  &&  python tools/make_sounds.py kawaii arcade   (needs ffmpeg)

kawaii  bells and sparkles
arcade  8-bit square waves
anime   Japanese character voice made with VOICEVOX, credit required, see Media/CREDITS.md
        needs voicevox_core 0.16, voicevox_onnxruntime, the Open JTalk dictionary and
        0.vvm (all on github.com/VOICEVOX) in the folder named by VOICEVOX_HOME
"""
import glob, io, os, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "HoneyLedger", "Media", "Sounds")
NOTE = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}


def hz(name):
    return 440 * 2 ** ((NOTE[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


def mix(parts, tail=0.0):
    """parts = [(start in seconds, samples)]"""
    n = int(max(s * SR + len(x) for s, x in parts) + tail * SR)
    out = np.zeros(n)
    for s, x in parts:
        i = int(s * SR)
        out[i:i + len(x)] += x
    return out


def bell(f, dur=0.7, vol=1.0):
    t = np.arange(int(dur * SR)) / SR
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d)
            for r, a, d in [(1, 1, 6), (2, .45, 9), (3.01, .2, 14), (5.4, .08, 24)])
    return vol * x * np.minimum(1, t / 0.003)


def boing(f0, f1, dur=0.16, vol=0.6):
    """little rising 'pop', like a bubble"""
    t = np.arange(int(dur * SR)) / SR
    f = f0 * (f1 / f0) ** (t / dur)
    return vol * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / dur) ** 0.7


def square(f, dur, vol=0.5, duty=0.25, decay=5):
    t = np.arange(int(dur * SR)) / SR
    k = np.arange(1, int(min(16000, SR / 2) / f) + 1)      # band-limited: no aliasing
    x = sum(2 / (np.pi * n) * np.sin(np.pi * n * duty) * np.cos(2 * np.pi * n * f * t) for n in k)
    return vol * x * np.exp(-t * decay) * np.minimum(1, t / 0.002) * np.minimum(1, (dur - t) / 0.006)


def sparkle(seed, n=14, span=0.7, vol=0.12):
    rng = np.random.default_rng(seed)
    scale = [hz(x) for x in ("C7", "D7", "E7", "G7", "A7", "C8")]
    return mix([(rng.uniform(0, span), bell(rng.choice(scale), 0.3, vol)) for _ in range(n)])


def echo(x, delay=0.11, gain=0.28, n=3):
    return mix([(i * delay, x * gain ** i) for i in range(n + 1)])


def bells(names, step, **kw):
    return [(i * step, bell(hz(n), **kw)) for i, n in enumerate(names.split())]


def chip(names, step, dur=None, **kw):
    return [(i * step, square(hz(n), dur or step, **kw)) for i, n in enumerate(names.split())]


def kawaii():
    yield "rare", echo(mix([(0, boing(500, 1300))] + [(s + .1, x) for s, x in bells("E6 A6", .09)]))
    yield "epic", echo(mix([(0, boing(450, 1500))] + [(s + .1, x) for s, x in bells("C6 E6 G6 C7", .085)] + [(.3, sparkle(1))]))
    yield "legendary", echo(mix([(0, boing(400, 1200)), (.14, boing(600, 1800))]
                                + [(s + .28, x) for s, x in bells("C6 E6 G6 C7 G6 C7 E7", .095)] + [(.7, sparkle(2, 30, 1.2))]))
    yield "goal", echo(mix(bells("G6 E6 G6 C7", .14) + [(.5, bell(hz("E6"), 1, .6)), (.5, sparkle(3, 20, .9))]))


def arcade():
    yield "rare", mix([(0, square(hz("B5"), .08, decay=2)), (.08, square(hz("E6"), .35, decay=7))])
    yield "epic", mix(chip("G5 B5 D6 G6 B6", .065, decay=2) + [(.325, square(hz("D7"), .45, decay=6)), (.325, square(hz("G6"), .45, .3, decay=6))])
    yield "legendary", mix(chip("C5 E5 G5 C6 E5 G5 C6 E6 G5 C6 E6 G6", .06, decay=2)
                           + [(.72, square(hz(n), .8, .35, decay=4)) for n in ("C6", "E6", "G6", "C7")])
    yield "goal", mix(chip("C6 C6 C6", .11, .09, decay=3) + [(.33, square(hz("E6"), .2, decay=2)), (.53, square(hz("D6"), .1, decay=2)),
                                                             (.63, square(hz("G6"), .6, decay=4)), (.63, square(hz("C6"), .6, .3, decay=4))])


# VOICEVOX characters allowed here with a credit line (Kasukabe Tsumugi forbids redistributing files): name -> style id in 0.vvm
VOICES = {"metan": 0, "zundamon": 3}
VOICE = "metan"


def anime():
    from voicevox_core.blocking import Onnxruntime, OpenJtalk, Synthesizer, VoiceModelFile
    home = os.environ["VOICEVOX_HOME"]              # folder with the runtime, the dictionary and 0.vvm
    runtime = glob.glob(os.path.join(home, "**", "libvoicevox_onnxruntime.so*"), recursive=True)[0]
    dic = os.path.dirname(glob.glob(os.path.join(home, "**", "sys.dic"), recursive=True)[0])
    synth = Synthesizer(Onnxruntime.load_once(filename=runtime), OpenJtalk(dic))
    with VoiceModelFile.open(os.path.join(home, "0.vvm")) as model:
        synth.load_voice_model(model)
    style = VOICES[os.environ.get("VOICE", VOICE)]

    def say(text, speed=0.95, life=1.45):
        q = synth.create_audio_query(text, style)
        q.speed_scale, q.intonation_scale, q.pitch_scale = speed, life, 0.02     # livelier than plain reading
        sr, x = wavfile.read(io.BytesIO(synth.synthesis(q, style)))
        x = resample_poly(x.astype(float), SR // 300, sr // 300)
        on = np.flatnonzero(abs(x) > 0.02 * abs(x).max())
        return 1.8 * x[on[0]:on[-1]] / abs(x).max()

    def after(start, x):
        return start + len(x) / SR

    yield "rare", mix([(0, bell(hz("A6"), .3, .18)), (.12, say("すっごーい！"))])                  # sugoi: awesome!
    yield "epic", mix([(0, mix(bells("E6 A6 C#7", .06, vol=.25))), (.1, say("やったー！"))])      # yatta: I did it!
    uso = say("うっそー！")
    yield "legendary", mix([(0, mix(bells("C6 E6 G6 C7", .07, vol=.25))), (.15, uso),
                            (after(.25, uso), say("信じられない！", 1.05)), (after(.3, uso), .7 * sparkle(4, 24, 1.2))])  # no way, unbelievable!
    yield "goal", mix([(0, mix(bells("G6 C7", .1, vol=.25))), (.12, say("おめでとう！")), (.7, .7 * sparkle(5, 14, .6))])  # congratulations!


wanted = sys.argv[1:] or ["kawaii", "arcade", "anime"]
OUT = os.environ.get("OUT", OUT)
for pack in (kawaii, arcade, anime):
    if pack.__name__ not in wanted:
        continue
    for name, x in pack():
        rms = np.sqrt(np.mean(x[abs(x) > 0.05 * abs(x).max()] ** 2))
        x = np.tanh(x * 0.16 / rms)                     # same loudness for every sound, soft peaks
        x[-400:] *= np.linspace(1, 0, 400)
        with tempfile.NamedTemporaryFile(suffix=".wav") as w:
            wavfile.write(w.name, SR, (x * 0.9 * 32767).astype(np.int16))
            path = os.path.join(OUT, "%s_%s.ogg" % (pack.__name__, name))
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w.name, "-c:a", "libvorbis", "-q:a", "4", path], check=True)
        print("%-24s %.2fs peak %.2f %5d bytes" % (os.path.basename(path), len(x) / SR, abs(x).max() * .9, os.path.getsize(path)))
