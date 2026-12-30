#!/usr/bin/env python3
"""D6: cuts the trailer out of the takes made by film.sh, by the list in trailer_cut.py.
usage: make_trailer.py [out.mp4] [--stills]   (--stills: one picture per shot instead of the film)
Picture 1920x1080 at 60 frames a second, H.264; sound 48 kHz stereo, AAC. The music is the game's own,
the blows are the game's own sound from the same seconds as the picture."""
import os
import pathlib
import subprocess
import sys
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from trailer_cut import CAPTIONS, MUSIC, SHOTS

GAME = pathlib.Path(__file__).resolve().parents[2] / "the-last-hearth"
FILM = pathlib.Path(os.environ.get("FILM", "/tmp/film"))
SIZE = (1920, 1080)
FPS = 60
RATE = 48000
FADE = 0.35  # captions


def total():
    return sum(shot[2] for shot in SHOTS)


def caption(text):
    """White-warm pixel letters with a dark edge, on a soft dark band, as in the game's own lines."""
    font = ImageFont.truetype(str(GAME / "assets/fonts/fnt_galmuri11.ttf"), 12)
    box = font.getbbox(text)
    small = Image.new("RGBA", (box[2] + 28, 26), (0, 0, 0, 0))
    draw = ImageDraw.Draw(small)
    draw.fontmode = "1"
    draw.rectangle((0, 0, small.width, small.height), fill=(14, 11, 18, 205))
    draw.rectangle((0, 0, small.width - 1, small.height - 1), outline=(222, 142, 62, 255))
    draw.text((14, 6), text, font=font, fill=(255, 226, 178, 255))
    return small.resize((small.width * 5, small.height * 5), Image.NEAREST)


def close_up(number):
    """The middle of a shot that is shown at twice the size, or None for the whole screen."""
    return SHOTS[number][4] if len(SHOTS[number]) > 4 else None


def frames():
    """(shot number, picture file, seconds since the start of the film)"""
    at = 0
    for number, (take, start, length, *_) in enumerate(SHOTS):
        for i in range(round(length * FPS)):
            yield number, FILM / take / f"f{round(start * FPS) + i:06d}.jpg", at / FPS
            at += 1


def picture(path, now, plates, last, middle=None):
    with Image.open(path) as source:
        image = source.convert("RGB")
    if middle:
        wide, high = SIZE[0] // 2, SIZE[1] // 2
        left = min(max(0, middle[0] - wide // 2), SIZE[0] - wide)
        top = min(max(0, middle[1] - high // 2), SIZE[1] - high)
        image = image.crop((left, top, left + wide, top + high)).resize(SIZE, Image.NEAREST)
    for begin, end, plate in plates:
        if begin <= now < end:
            shown = min(1.0, (now - begin) / FADE, (end - now) / FADE)
            mask = plate.getchannel("A").point(lambda v: int(v * shown))
            image.paste(plate, ((SIZE[0] - plate.width) // 2, 905), mask)
    dark = min(1.0, now / 0.25, (last - now) / 0.8)
    if dark < 1.0:
        image = Image.blend(Image.new("RGB", SIZE), image, max(0.0, dark))
    return image


def load_sound(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2)


def ramp(piece, fade_in, fade_out):
    piece = piece.copy()
    a, b = int(fade_in * RATE), int(fade_out * RATE)
    if a:
        piece[:a] *= np.linspace(0, 1, a)[:, None]
    if b:
        piece[-b:] *= np.linspace(1, 0, b)[:, None]
    return piece


def sound(path):
    mix = np.zeros((round(total() * RATE), 2), np.float32)
    for name, begin, end, offset, gain, fade_in, fade_out in MUSIC:
        music = load_sound(GAME / "assets/audio/music" / name)
        a, b = int(begin * RATE), min(len(mix), int(end * RATE))
        piece = music[int(offset * RATE):int(offset * RATE) + b - a]
        mix[a:a + len(piece)] += ramp(piece, fade_in, fade_out) * gain
    at, cache = 0.0, {}
    for take, start, length, gain, *_ in SHOTS:
        track = FILM / f"{take}.wav"
        if gain > 0.0 and track.exists():
            if take not in cache:
                cache[take] = load_sound(track)
            piece = cache[take][int(start * RATE):int((start + length) * RATE)]
            a = int(at * RATE)
            piece = piece[:len(mix) - a]
            mix[a:a + len(piece)] += ramp(piece, 0.03, 0.06) * gain
        at += length
    peak = float(np.abs(mix).max())
    mix = np.tanh(mix * 1.15) / np.tanh(1.15)
    mix *= 0.89 / max(0.89, float(np.abs(mix).max()))
    with wave.open(str(path), "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((mix * 32767).astype("<i2").tobytes())
    print("sound: peak before the limiter %.2f, rms %.3f" % (peak, float(np.sqrt((mix ** 2).mean()))))


def main():
    arguments = [a for a in sys.argv[1:] if not a.startswith("--")]
    out = pathlib.Path(arguments[0] if arguments else FILM / "names_in_the_ash_trailer.mp4")
    plates = [(begin, end, caption(text)) for begin, end, text in CAPTIONS]
    last = total()
    missing = [str(p) for _, p, _ in frames() if not p.exists()]
    if missing:
        sys.exit(f"{len(missing)} pictures missing, first: {missing[0]}")
    if "--stills" in sys.argv:
        shown, middle, start = {}, [], 0.0
        for _, _, length, *_ in SHOTS:
            middle.append(start + length / 2)
            start += length
        tiles = []
        for number, path, now in frames():
            if number not in shown and now >= middle[number]:
                shown[number] = True
                tile = picture(path, now, plates, last, close_up(number)).resize((480, 270))
                ImageDraw.Draw(tile).text((4, 4), f"{number + 1}: {now:.1f}s", fill=(255, 255, 0))
                tiles.append(tile)
        sheet = Image.new("RGB", (4 * 480, -(-len(tiles) // 4) * 270))
        for i, tile in enumerate(tiles):
            sheet.paste(tile, (i % 4 * 480, i // 4 * 270))
        sheet.save(FILM / "trailer_stills.png")
        return
    out.parent.mkdir(parents=True, exist_ok=True)
    track = FILM / "trailer.wav"
    sound(track)
    encoder = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1920x1080", "-r", str(FPS), "-i", "-", "-i", str(track),
        "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-maxrate", "24M", "-bufsize", "48M", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", str(out)], stdin=subprocess.PIPE)
    for number, path, now in frames():
        encoder.stdin.write(picture(path, now, plates, last, close_up(number)).tobytes())
    encoder.stdin.close()
    sys.exit(encoder.wait())


main()
