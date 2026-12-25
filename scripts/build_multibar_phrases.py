#!/usr/bin/env python3
"""Appends 100+ rich 2-bar (8-beat) and 4-bar (16-beat) phrases to licks_single.json."""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RES_DIR = ROOT / "Sources" / "FretBoxCore" / "Resources"

SCALE_INTERVALS: dict[str, list[int]] = {
    "minorPentatonic": [0, 3, 5, 7, 10],
    "majorPentatonic": [0, 2, 4, 7, 9],
    "blues": [0, 3, 5, 6, 7, 10],
    "major": [0, 2, 4, 5, 7, 9, 11],
    "naturalMinor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "phrygian": [0, 1, 3, 5, 7, 8, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "locrian": [0, 1, 3, 5, 6, 8, 10],
    "harmonicMinor": [0, 2, 3, 5, 7, 8, 11],
    "melodicMinor": [0, 2, 3, 5, 7, 9, 11],
    "altered": [0, 1, 3, 4, 6, 8, 10],
    "halfDiminished": [0, 2, 3, 5, 6, 8, 10],
    "wholeTone": [0, 2, 4, 6, 8, 10],
    "combDim": [0, 1, 3, 4, 6, 7, 9, 10],
    "hmp5Below": [0, 1, 4, 5, 7, 8, 10],
}

SCALE_JA: dict[str, str] = {
    "minorPentatonic": "マイナーペンタ",
    "majorPentatonic": "メジャーペンタ",
    "blues": "ブルース",
    "major": "メジャー",
    "naturalMinor": "ナチュラルマイナー",
    "dorian": "ドリアン",
    "phrygian": "フリジアン",
    "lydian": "リディアン",
    "mixolydian": "ミクソリディアン",
    "locrian": "ロクリアン",
    "harmonicMinor": "ハーモニックマイナー",
    "melodicMinor": "メロディックマイナー",
    "altered": "オルタード",
    "halfDiminished": "ハーフディミニッシュ",
    "wholeTone": "ホールトーン",
    "combDim": "コンディミ",
    "hmp5Below": "HMP5ビロウ",
}

SCALE_GENRE: dict[str, str] = {
    "minorPentatonic": "blues",
    "majorPentatonic": "rnb",
    "blues": "blues",
    "major": "cityPop",
    "naturalMinor": "rock",
    "dorian": "funk",
    "phrygian": "rock",
    "lydian": "fusion",
    "mixolydian": "funk",
    "locrian": "jazz",
    "harmonicMinor": "rock",
    "melodicMinor": "jazz",
    "altered": "jazz",
    "halfDiminished": "jazz",
    "wholeTone": "jazz",
    "combDim": "fusion",
    "hmp5Below": "fusion",
}

GUITAR_MAP: dict[int, tuple[int, int]] = {
    0: (4, 2), 1: (4, 3), 2: (3, -1), 3: (3, 0), 4: (3, 1), 5: (3, 2),
    6: (3, 3), 7: (2, 0), 8: (2, 1), 9: (2, 2), 10: (2, 3), 11: (2, 4),
    12: (1, 0), 13: (1, 1), 14: (1, 2), 15: (1, 3),
}

BASS_MAP: dict[int, tuple[int, int]] = {
    0: (4, 0), 1: (4, 1), 2: (4, 2), 3: (4, 3), 4: (3, -1), 5: (3, 0),
    6: (3, 1), 7: (3, 2), 8: (3, 3), 9: (3, 4), 10: (2, 0), 11: (2, 1),
    12: (2, 2), 13: (2, 3), 14: (1, -1), 15: (1, 0),
}


def step(inst: str, semi: int, r: str = "8", suf: str = "") -> dict:
    s, o = (GUITAR_MAP if inst == "guitar" else BASS_MAP)[semi]
    n = {"s": s, "o": o}
    if suf:
        n["t"] = suf
    return {"n": [n], "r": r}


def build_multibar() -> list[dict]:
    out: list[dict] = []

    for scale, ivs in SCALE_INTERVALS.items():
        ja = SCALE_JA[scale]
        genre = SCALE_GENRE[scale]
        ext = ivs + [12]
        n = len(ext)
        i1 = ivs[1]
        i2 = ivs[2 % len(ivs)]
        i3 = ivs[3 % len(ivs)]
        i4 = ivs[-1]

        # ---- 2-BAR GUITAR PHRASE (8 beats: Bar 1 Call -> Bar 2 Response) ----
        # Bar 1 (4 beats): 8,8,8,8, q, q  |  Bar 2 (4 beats): 8,8,8,8, q, q~
        g_2bar = [
            step("guitar", 0, "8"), step("guitar", i1, "8"), step("guitar", i2, "8"), step("guitar", i3, "8"),
            step("guitar", i4, "q"), step("guitar", i3, "q"),
            # Bar 2
            step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", 12, "8"),
            step("guitar", i4, "q"), step("guitar", 12, "q", "~"),
        ]
        out.append({
            "id": f"mb-g2-{scale}-01",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・コール＆レスポンス",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・2小節 問いかけ＆解決フレーズ",
            "tipTemplate": f"1小節目で{{d:0}}→{{d:{i2}}}→{{d:{i4}}}と問いかけ、2小節目で高音ルート（{{d:0}}）へ解決する王道の2小節構成です。",
            "groove": "8",
            "bars": 2,
            "steps": g_2bar,
            "sourceTag": "2小節実践フレーズ",
        })

        # ---- 4-BAR GUITAR PHRASE (16 beats: Theme -> Vary -> Climax -> Resolve) ----
        # Each bar = 4 beats (q + 8 + 8 + q + q = 4 beats, or 8*4 + q + q)
        g_4bar = [
            # Bar 1 (4 beats): Motif
            step("guitar", 0, "q"), step("guitar", i1, "8"), step("guitar", i2, "8"), step("guitar", i3, "q"), step("guitar", i2, "q"),
            # Bar 2 (4 beats): Variation
            step("guitar", i1, "q"), step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "q"), step("guitar", i3, "q"),
            # Bar 3 (4 beats): Climax
            step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", 12, "q"), step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", 12, "q"),
            # Bar 4 (4 beats): Resolution
            step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", i2, "8"), step("guitar", i1, "8"), step("guitar", 0, "h", "~"),
        ]
        out.append({
            "id": f"mb-g4-{scale}-01",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・起承転結ソロ",
            "genre": genre,
            "difficulty": 3,
            "title": f"{ja}・4小節 ストーリー展開ソロ",
            "tipTemplate": f"1小節目モチーフ→2小節目発展→3小節目ハイポジション頂点（{{d:0}}）→4小節目着地という、1コーラスの起承転結を体得できます。",
            "groove": "8",
            "bars": 4,
            "steps": g_4bar,
            "sourceTag": "4小節ソロ構成",
        })

        # ---- 2-BAR BASS PHRASE (8 beats: Bar 1 Pocket Groove -> Bar 2 Fill-in) ----
        b_2bar = [
            # Bar 1 (4 beats)
            step("bass", 0, "q"), step("bass", 0, "8"), step("bass", i3, "8"), step("bass", i4, "q"), step("bass", i3, "q"),
            # Bar 2 (4 beats)
            step("bass", 0, "q"), step("bass", i2, "8"), step("bass", i3, "8"), step("bass", i4, "8"), step("bass", 12, "8"), step("bass", 0, "q", "~"),
        ]
        out.append({
            "id": f"mb-b2-{scale}-01",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・グルーヴ＆フィル",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・2小節 ベースライン＋小節末フィル",
            "tipTemplate": f"1小節目は{{d:0}}と{{d:{i3}}}でどっしり支え、2小節目後半でオクターブ上へ駆け上がって戻る実戦パターンです。",
            "groove": "8",
            "bars": 2,
            "steps": b_2bar,
            "sourceTag": "ベース・フィルイン",
        })

        # ---- 4-BAR BASS PHRASE (16 beats: 4-bar Walking / Groove Cycle) ----
        b_4bar = [
            # Bar 1 (4 beats)
            step("bass", 0, "q"), step("bass", i1, "q"), step("bass", i2, "q"), step("bass", i3, "q"),
            # Bar 2 (4 beats)
            step("bass", i4, "q"), step("bass", i3, "q"), step("bass", i2, "q"), step("bass", i1, "q"),
            # Bar 3 (4 beats)
            step("bass", 0, "q"), step("bass", i2, "q"), step("bass", i4, "q"), step("bass", 12, "q"),
            # Bar 4 (4 beats)
            step("bass", i4, "8"), step("bass", i3, "8"), step("bass", i2, "8"), step("bass", i1, "8"), step("bass", 0, "h", "~"),
        ]
        out.append({
            "id": f"mb-b4-{scale}-01",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・ウォーキング＆展開",
            "genre": "jazz" if genre in ("jazz", "fusion") else genre,
            "difficulty": 2,
            "title": f"{ja}・4小節 ロング・ベースライン",
            "tipTemplate": f"4小節単位で上昇→折り返し→オクターブ頂点→8分フィルで戻る、バンドアンサンブルの基本となる4小節設計です。",
            "groove": "q",
            "bars": 4,
            "steps": b_4bar,
            "sourceTag": "ウォーキング超入門",
        })

    # ---- EXTRA SIGNATURE 2-BAR & 4-BAR PHRASES FOR CORE SCALES ----
    extra_sig = [
        # Guitar 2-bar Blues Shuffle Call & Response
        {
            "id": "mb-g2-blues-shuffle",
            "instrument": "guitar",
            "primaryScale": "blues",
            "overlayScale": None,
            "artistStyle": "2小節・シャッフル定番",
            "genre": "blues",
            "difficulty": 2,
            "title": "2小節ブルース・クォーターベンド＆下降",
            "tipTemplate": "ノリを「シャッフル」にして弾くと絶品。1小節目で{d:3}を揺らし、2小節目でブルーノート{d:6}経由で着地します。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("guitar", 0, "8"), step("guitar", 3, "8", "¼"), step("guitar", 5, "q"), step("guitar", 7, "q"), step("guitar", 5, "q"),
                step("guitar", 7, "8"), step("guitar", 6, "8"), step("guitar", 5, "8"), step("guitar", 3, "8"), step("guitar", 0, "h", "~"),
            ],
            "sourceTag": "ブルース常套句",
        },
        # Guitar 2-bar R&B Minor Penta Groove
        {
            "id": "mb-g2-rnb-mp",
            "instrument": "guitar",
            "primaryScale": "minorPentatonic",
            "overlayScale": None,
            "artistStyle": "2小節・R&Bメロウリード",
            "genre": "rnb",
            "difficulty": 2,
            "title": "2小節ネオソウル・間を活かした歌い回し",
            "tipTemplate": "1小節目の長い伸ばし（間）と2小節目の細かい駆け上がりの対比で、R&Bらしい大人の余裕が出ます。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("guitar", 10, "8", "h"), step("guitar", 12, "q", "~"), step("guitar", 10, "8"), step("guitar", 7, "h", "~"),
                step("guitar", 3, "8"), step("guitar", 5, "8"), step("guitar", 7, "8"), step("guitar", 10, "8"), step("guitar", 12, "h", "~"),
            ],
            "sourceTag": "R&B技法",
        },
        # Bass 2-bar City Pop Octave Groove
        {
            "id": "mb-b2-citypop-dor",
            "instrument": "bass",
            "primaryScale": "dorian",
            "overlayScale": None,
            "artistStyle": "2小節・シティポップ・オクターヴ",
            "genre": "cityPop",
            "difficulty": 2,
            "title": "2小節シティポップ・ドリアン6度フィル",
            "tipTemplate": "1小節目をタイトなオクターブで刻み、2小節目末にドリアン特性音の{d:9}を絡めた歌うフィルを入れます。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", 0, "8"), step("bass", 12, "8"), step("bass", 7, "q"), step("bass", 10, "q"),
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", 9, "8"), step("bass", 10, "8"), step("bass", 12, "q"), step("bass", 0, "q", "~"),
            ],
            "sourceTag": "シティポップ名フレーズ",
        },
        # Bass 4-bar R&B Funk Pocket
        {
            "id": "mb-b4-rnb-mp",
            "instrument": "bass",
            "primaryScale": "minorPentatonic",
            "overlayScale": None,
            "artistStyle": "4小節・R&Bファンク・ポケット",
            "genre": "rnb",
            "difficulty": 2,
            "title": "4小節R&B・ボトム維持＋4小節目おかず",
            "tipTemplate": "1〜3小節目は{d:0}と{d:10}のシンプルな反復でポケットを作り、4小節目だけ高音弦へフィルを入れる王道構成です。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("bass", 0, "q"), step("bass", 10, "8"), step("bass", 12, "8"), step("bass", 0, "h"),
                step("bass", 0, "q"), step("bass", 7, "8"), step("bass", 10, "8"), step("bass", 0, "h"),
                step("bass", 0, "q"), step("bass", 10, "8"), step("bass", 12, "8"), step("bass", 7, "h"),
                step("bass", 5, "8"), step("bass", 7, "8"), step("bass", 10, "8"), step("bass", 12, "8"), step("bass", 10, "q"), step("bass", 0, "q", "~"),
            ],
            "sourceTag": "R&Bベースの技法",
        },
    ]

    return out + extra_sig


def main() -> None:
    single_path = RES_DIR / "licks_single.json"
    existing: list[dict] = json.loads(single_path.read_text(encoding="utf-8"))
    base = [p for p in existing if not p["id"].startswith("mb-")]
    added = build_multibar()
    merged = base + added
    assert len(merged) == len({p["id"] for p in merged}), "Duplicate IDs in licks_single.json!"
    single_path.write_text(json.dumps(merged, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Added {len(added)} multi-bar phrases. Total single phrases: {len(merged)}")


if __name__ == "__main__":
    main()
