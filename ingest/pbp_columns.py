"""Which play-by-play columns we keep (out of 372).

Why not keep all 372? Storage (~3x bigger), slower loads, and most columns
are niche. We keep what answers our questions: team efficiency (EPA),
QB play, situational football, and who was involved in each play.

Full list of columns and what they mean:
https://nflreadr.nflverse.com/articles/dictionary_pbp.html
"""

PBP_COLUMNS = [
    # --- Keys: identify each play ---
    "game_id", "play_id",

    # --- When and who ---
    "season", "season_type", "week", "game_date",
    "home_team", "away_team", "posteam", "defteam",

    # --- Game situation ---
    "qtr", "down", "ydstogo", "yardline_100", "game_seconds_remaining",
    "posteam_score", "defteam_score", "score_differential",
    "drive",

    # --- What happened ---
    "play_type", "desc", "yards_gained",
    "pass", "rush", "shotgun", "no_huddle", "qb_dropback",
    "pass_length", "pass_location", "air_yards", "yards_after_catch",
    "run_location", "run_gap",
    "first_down", "touchdown", "interception", "fumble_lost", "sack", "penalty",

    # --- Advanced stats ---
    "epa",      # expected points added: how much the play helped the offense score
    "wpa",      # win probability added
    "success",  # 1 if EPA > 0
    "cpoe",     # completion % over expected (passes only)

    # --- Players involved ---
    "passer_player_id", "passer_player_name",
    "receiver_player_id", "receiver_player_name",
    "rusher_player_id", "rusher_player_name",

    # TODO(Kevin): add 4-6 columns you want for your own analysis.
    # Ideas: 4th-down decisions ("fourth_down_converted", "fourth_down_failed"),
    # 3rd downs ("third_down_converted", "third_down_failed"),
    # coaches ("home_coach", "away_coach"), weather ("roof", "temp", "wind").
    # Check the dictionary link above for more.
    "fourth_down_converted", "fourth_down_failed",
    "third_down_converted", "third_down_failed",
    "roof", "temp", "wind"
]
