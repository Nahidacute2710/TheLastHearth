"""D6: the cut list of the trailer. Change it, then run make_trailer.py (docs/steam/TRAILER.md has the storyboard).
SHOTS: (take, first second in the take, length, loudness of the game's own sound[, middle of a close-up in 1920x1080])
CAPTIONS: (begin, end, words) in seconds of the finished film
MUSIC: (file under assets/audio/music, begin, end, offset in the piece, loudness, fade in, fade out)"""

SHOTS = [
    # 1. Within five seconds: a fight, then a warm room.
    ("R_over", 45.7, 1.3, 0.9, (1110, 465)),
    ("R_fore", 38.5, 1.5, 0.9),
    ("R_late", 35.8, 2.2, 0.6),
    # 2. By day.
    ("R_day2", 4.1, 2.0, 0.7),
    ("R_day2", 13.7, 1.6, 0.7),
    ("R_day2", 7.0, 1.4, 0.7, (930, 540)),
    ("R_day2", 38.6, 2.4, 0.7),
    # 3. Down.
    ("R_day3", 57.4, 2.4, 0.8),
    ("R_day3", 102.2, 1.8, 0.9),
    ("R_dem", 129.4, 2.2, 0.9),
    ("R_alpha", 29.4, 2.2, 0.9, (560, 420)),
    ("R_antler", 118.8, 2.2, 0.9),
    ("R_librarian", 64.9, 1.8, 0.9, (1560, 800)),
    # 4. Relight them.
    ("R_dem", 131.7, 3.6, 0.9, (1368, 420)),
    ("R_over", 56.8, 3.1, 0.9, (1110, 400)),
    # 5. Some of them come home.
    ("R_late", 39.4, 3.2, 0.6),
    # 6. What waits further down.
    ("R_captain", 55.6, 1.5, 0.9, (1080, 270)),
    ("R_bakers", 56.8, 1.7, 0.9),
    ("R_antler", 123.4, 1.6, 0.9, (1360, 480)),
    ("R_captain", 58.9, 1.5, 0.9),
    ("R_fore", 41.9, 2.0, 0.9, (1000, 440)),
    # 7. The name.
    ("R_logo", 6.2, 6.2, 0.0),
]

CAPTIONS = [
    (5.6, 9.6, "By day, cook for whoever still comes."),
    (12.6, 16.2, "Then go down for what the kitchen lacks."),
    (25.2, 31.4, "The Hollow were people. Relight them."),
    (32.0, 34.8, "Some of them come home."),
]

MUSIC = [
    ("mus_mini_boss_high.ogg", 0.0, 3.0, 8.0, 0.8, 0.02, 0.35),
    ("mus_tavern_day.ogg", 2.6, 12.8, 8.0, 0.85, 0.3, 0.6),
    ("mus_mine_fight.ogg", 12.2, 25.4, 8.0, 0.8, 0.4, 0.8),
    ("mus_tavern_night.ogg", 24.8, 35.4, 8.0, 0.9, 0.6, 0.5),
    ("story/mus_boss_foreman_high.ogg", 34.9, 43.8, 8.0, 0.8, 0.1, 0.7),
    ("mus_menu.ogg", 43.2, 49.4, 0.0, 0.95, 0.4, 1.6),
]
