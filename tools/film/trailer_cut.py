"""D6.1: the cut list of the trailer. Change it, then run make_trailer.py (docs/steam/TRAILER.md has the storyboard).
SHOTS: (take, first second in the take, length, loudness of the game's own sound[, middle of a close-up in 1920x1080])
CAPTIONS: (begin, end, words) in seconds of the finished film
MUSIC: (file under assets/audio/music, begin, end, offset in the piece, loudness, fade in, fade out)
The takes are staged (tests/bot/film_director.gd): their seconds count from the director's cue."""

SHOTS = [
    # 1. One blow: the Foreman's staff comes down, she turns it, the hammer answers.
    ("S_fore", 0.1, 2.1, 0.9),
    # 2. Home. Close enough for faces.
    ("S_table", 0.0, 2.4, 0.6),
    ("S_stove", 0.0, 2.7, 0.7),
    ("S_miner", 0.0, 1.8, 0.6),
    # 3. Down.
    ("S_mine", 0.0, 1.9, 0.8),
    ("S_forest", 0.0, 1.9, 0.8),
    ("S_ruins", 0.0, 1.9, 0.8),
    ("S_crowd", 0.0, 2.9, 0.9),
    ("S_over", 0.5, 2.9, 0.9),
    ("S_antler", 0.2, 1.45, 0.9),
    # 4. Relight them: long enough to understand it.
    ("S_worker", 0.0, 4.9, 0.9),
    ("S_relight", 0.3, 5.6, 0.9),
    # 5. Home again, in the evening.
    ("S_home", 0.0, 3.8, 0.6),
    # 6. What waits further down.
    ("S_bakers", 0.3, 1.7, 0.9),
    ("S_captain", 0.35, 1.8, 0.9),
    ("S_sweep", 0.3, 1.75, 0.9),
    ("S_charge", 0.3, 1.25, 0.9),
    # 7. The name.
    ("S_logo", 6.2, 3.9, 0.0),
]


def at(number):
    """Where shot `number` (from 0) begins in the finished film."""
    return round(sum(shot[2] for shot in SHOTS[:number]), 3)


CAPTIONS = [
    (at(1) + 0.3, at(3) - 0.2, "By day, cook for whoever still comes."),
    (at(4) + 0.2, at(7) - 0.4, "Then go down for what the kitchen lacks."),
    (at(10) + 0.2, at(11) - 0.3, "The Hollow were people."),
    (at(11) + 0.2, at(12) - 0.4, "Raise the lantern. Call them back."),
    (at(12) + 0.3, at(13) - 0.4, "Some of them come home."),
]

MUSIC = [
    ("mus_mini_boss_high.ogg", 0.0, at(1) + 0.2, 8.0, 0.8, 0.02, 0.35),
    ("mus_tavern_day.ogg", at(1) - 0.1, at(4) + 0.5, 8.0, 0.85, 0.25, 0.6),
    ("mus_mine_fight.ogg", at(4) - 0.2, at(10) + 0.4, 8.0, 0.8, 0.5, 0.8),
    ("mus_tavern_night.ogg", at(10) - 0.2, at(13) + 0.2, 8.0, 0.9, 0.6, 0.4),
    ("version_b/mus_boss_foreman_high_b.ogg", at(13) - 0.1, at(17) + 0.4, 8.0, 0.8, 0.1, 0.6),
    ("mus_menu.ogg", at(17) - 0.2, at(18), 0.0, 0.95, 0.3, 1.4),
]
