import math
import os
import struct
import wave

RATE = 22050
OUT = os.path.join("android", "app", "src", "main", "res", "raw")

def write(name, samples):
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32767)) for x in samples))

def tone(duration, start, end, gain):
    n = int(RATE * duration); phase = 0.0; out = []
    for i in range(n):
        p = i / max(1, n - 1); freq = start + (end - start) * p
        phase += 2 * math.pi * freq / RATE
        env = math.sin(math.pi * p) * (1 - .35 * p)
        out.append(math.sin(phase) * env * gain)
    return out

def music(danger=False):
    n = RATE * 8; out = [0.0] * n
    notes = ([55, 58, 62, 65] if danger else [48, 55, 59, 64])
    for beat in range(16):
        root = notes[beat % len(notes)]
        for harmonic, gain in ((0, .045), (12, .018)):
            freq = 440 * 2 ** ((root + harmonic - 69) / 12)
            start = int(beat * RATE * .5)
            for j in range(min(int(RATE * .42), n - start)):
                env = min(1, j / 500) * math.exp(-j / RATE * 3)
                out[(start + j) % n] += math.sin(2 * math.pi * freq * j / RATE) * env * gain
    return out

for name, args in {
    "knell_step": (.06, 120, 155, .12), "knell_strike": (.16, 180, 80, .42),
    "knell_pulse": (.20, 300, 130, .28), "knell_hurt": (.22, 160, 55, .42),
    "knell_heal": (.24, 420, 720, .28), "knell_pickup": (.14, 520, 820, .28),
    "knell_seal": (.30, 220, 440, .34), "knell_upgrade": (.28, 440, 880, .32),
    "knell_win": (.50, 440, 990, .42), "knell_loss": (.35, 220, 70, .38),
    "knell_ui": (.08, 600, 720, .22),
}.items(): write(name, tone(*args))
write("knell_music_base", music())
write("knell_music_danger", music(True))
