#!/usr/bin/env python3
"""Appends 270+ rich 2-bar (8-beat) and 4-bar (16-beat) phrases (4+ each per scale for guitar & bass) to licks_single.json."""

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

GUITAR_LOW_MAP: dict[int, tuple[int, int]] = {
    0: (6, 0), 1: (6, 1), 2: (6, 2), 3: (6, 3), 4: (5, -1), 5: (5, 0),
    6: (5, 1), 7: (5, 2), 8: (5, 3), 9: (5, 4), 10: (4, 0), 11: (4, 1),
    12: (4, 2),
}

BASS_MAP: dict[int, tuple[int, int]] = {
    0: (4, 0), 1: (4, 1), 2: (4, 2), 3: (4, 3), 4: (3, -1), 5: (3, 0),
    6: (3, 1), 7: (3, 2), 8: (3, 3), 9: (3, 4), 10: (2, 0), 11: (2, 1),
    12: (2, 2), 13: (2, 3), 14: (1, -1), 15: (1, 0),
}


def step(inst: str, semi: int, r: str = "8", suf: str = "", low: bool = False) -> dict:
    if inst == "guitar":
        m = GUITAR_LOW_MAP if (low and semi in GUITAR_LOW_MAP) else GUITAR_MAP
    else:
        m = BASS_MAP
    s, o = m[semi]
    n = {"s": s, "o": o}
    if suf:
        n["t"] = suf
    return {"n": [n], "r": r}


def dstep(inst: str, semi1: int, semi2: int, r: str = "q", suf: str = "") -> dict:
    m = GUITAR_MAP if inst == "guitar" else BASS_MAP
    s1, o1 = m[semi1]
    s2, o2 = m[semi2]
    if s1 == s2:
        return step(inst, semi1, r, suf)
    n1 = {"s": s1, "o": o1}
    n2 = {"s": s2, "o": o2}
    if suf:
        n1["t"] = suf
        n2["t"] = suf
    return {"n": [n1, n2], "r": r}


def build_multibar() -> list[dict]:
    out: list[dict] = []

    for scale, ivs in SCALE_INTERVALS.items():
        ja = SCALE_JA[scale]
        genre = SCALE_GENRE[scale]
        i1 = ivs[1]
        i2 = ivs[2 % len(ivs)]
        i3 = ivs[3 % len(ivs)]
        i4 = ivs[-1]

        # =====================================================================
        # GUITAR 2-BAR PHRASES (4 distinct archetypes per scale)
        # =====================================================================
        # 2-bar #1: Call & Response (8 beats)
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
            "steps": [
                step("guitar", 0, "8"), step("guitar", i1, "8"), step("guitar", i2, "8"), step("guitar", i3, "8"),
                step("guitar", i4, "q"), step("guitar", i3, "q"),
                step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", 12, "8"),
                step("guitar", i4, "q"), step("guitar", 12, "q", "~"),
            ],
            "sourceTag": "アドリブ理論",
        })

        # 2-bar #2: Ascending Sequence + Vibrato Landing (8 beats)
        out.append({
            "id": f"mb-g2-{scale}-02",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・シーケンス＆着地",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・2小節 折り返し上昇＆ビブラート",
            "tipTemplate": f"1小節目を細かい折り返しシーケンスで駆け上がり、2小節目で{{d:{i2}}}と{{d:0}}にゆったり着地して歌わせます。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("guitar", 0, "8"), step("guitar", i1, "8"), step("guitar", i2, "8"), step("guitar", i1, "8"),
                step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", i3, "8"),
                step("guitar", i4, "q"), step("guitar", 12, "q", "~"), step("guitar", i2, "h", "~"),
            ],
            "sourceTag": "スケール運用法",
        })

        # 2-bar #3: Wide-Interval Skip + Descending Resolution (8 beats)
        out.append({
            "id": f"mb-g2-{scale}-03",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・ワイドインターバル",
            "genre": "fusion" if genre in ("jazz", "fusion") else genre,
            "difficulty": 3,
            "title": f"{ja}・2小節 音飛ばし上昇＆下降解決",
            "tipTemplate": f"1小節目で{{d:0}}→{{d:{i2}}}→{{d:{i1}}}→{{d:{i3}}}と1音飛ばしで跳躍し、2小節目で滑らかにルートへ着地します。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("guitar", 0, "q"), step("guitar", i2, "q"), step("guitar", i1, "8"), step("guitar", i3, "8"), step("guitar", i4, "q"),
                step("guitar", 12, "8"), step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", i2, "8"), step("guitar", i1, "q"), step("guitar", 0, "q", "~"),
            ],
            "sourceTag": "次世代ペンタ",
        })

        # 2-bar #4: Triplet Climax Groove (8 beats)
        out.append({
            "id": f"mb-g2-{scale}-04",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・3連符クライマックス",
            "genre": "blues" if genre in ("blues", "rock") else genre,
            "difficulty": 3,
            "title": f"{ja}・2小節 8分→3連符スピードアップ",
            "tipTemplate": f"1小節目を8分で助走し、2小節目で3連符の連打を入れてから{{d:0}}へ決めるとソロに緩急が生まれます。",
            "groove": "t",
            "bars": 2,
            "steps": [
                step("guitar", 0, "q"), step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "q"), step("guitar", i3, "q"),
                step("guitar", i4, "t"), step("guitar", 12, "t"), step("guitar", i4, "t"),
                step("guitar", i3, "t"), step("guitar", i2, "t"), step("guitar", i1, "t"),
                step("guitar", 0, "h", "~"),
            ],
            "sourceTag": "ブルース常套句",
        })

        # =====================================================================
        # GUITAR 4-BAR PHRASES (4 distinct archetypes per scale)
        # =====================================================================
        # 4-bar #1: Story Arc (Theme -> Vary -> Climax -> Resolve)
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
            "steps": [
                step("guitar", 0, "q"), step("guitar", i1, "8"), step("guitar", i2, "8"), step("guitar", i3, "q"), step("guitar", i2, "q"),
                step("guitar", i1, "q"), step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "q"), step("guitar", i3, "q"),
                step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", 12, "q"), step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", 12, "q"),
                step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", i2, "8"), step("guitar", i1, "8"), step("guitar", 0, "h", "~"),
            ],
            "sourceTag": "4小節ソロ構成",
        })

        # 4-bar #2: Space & Breathing Ballad Solo (Mellow sparse bars 1-2 -> expressive bars 3-4)
        out.append({
            "id": f"mb-g4-{scale}-02",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・間を活かすメロウソロ",
            "genre": "rnb" if genre in ("rnb", "cityPop", "blues") else genre,
            "difficulty": 2,
            "title": f"{ja}・4小節 ロングトーン＆余白の歌い回し",
            "tipTemplate": f"1〜2小節目は2分音符でたっぷり間を取り、3小節目だけ細かく動かして4小節目に{{d:{i2}}}→{{d:0}}で落ち着く大人の構成です。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("guitar", 0, "h", "~"), step("guitar", i2, "q"), step("guitar", i3, "q"),
                step("guitar", i4, "h", "~"), step("guitar", i3, "q"), step("guitar", i2, "q"),
                step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", 12, "8"),
                step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", i2, "q"),
                step("guitar", i1, "q"), step("guitar", i2, "q"), step("guitar", 0, "h", "~"),
            ],
            "sourceTag": "R&B技法",
        })

        # 4-bar #3: Low-to-High Full Fretboard Climb (6th string -> 1st string -> resolve)
        out.append({
            "id": f"mb-g4-{scale}-03",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・低音→高音 縦断ソロ",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・4小節 6弦から1弦へ駆け上がる構成",
            "tipTemplate": f"1小節目は低音弦で低く入り、2小節目で中音域、3小節目で1弦頂点へ到達して4小節目で着地する、ダイナミクス豊かな4小節です。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("guitar", 0, "q", low=True), step("guitar", i1, "q", low=True), step("guitar", i2, "8", low=True), step("guitar", i3, "8", low=True), step("guitar", i4, "q", low=True),
                step("guitar", 0, "q"), step("guitar", i1, "8"), step("guitar", i2, "8"), step("guitar", i3, "q"), step("guitar", i4, "q"),
                step("guitar", i4, "8"), step("guitar", 12, "8"), step("guitar", i4, "8"), step("guitar", 12, "8"), step("guitar", 12, "h", "~"),
                step("guitar", i4, "8"), step("guitar", i3, "8"), step("guitar", i2, "q"), step("guitar", 0, "h", "~"),
            ],
            "sourceTag": "スケール運用法",
        })

        # 4-bar #4: Rhythm Escalation (Quarter -> Eighth -> Triplet -> Resolve)
        out.append({
            "id": f"mb-g4-{scale}-04",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・リズム段階アップ",
            "genre": "fusion" if genre in ("jazz", "fusion") else genre,
            "difficulty": 3,
            "title": f"{ja}・4小節 4分→8分→3連符ビルドアップ",
            "tipTemplate": f"1小節目4分音符→2小節目8分音符→3小節目3連符と音価を細かくしていく、ライブで確実に盛り上がる鉄板ビルドアップです。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("guitar", 0, "q"), step("guitar", i2, "q"), step("guitar", i3, "q"), step("guitar", i4, "q"),
                step("guitar", i2, "8"), step("guitar", i3, "8"), step("guitar", i4, "8"), step("guitar", i3, "8"),
                step("guitar", i4, "8"), step("guitar", 12, "8"), step("guitar", i4, "q"),
                step("guitar", 12, "t"), step("guitar", i4, "t"), step("guitar", i3, "t"),
                step("guitar", i4, "t"), step("guitar", i3, "t"), step("guitar", i2, "t"),
                step("guitar", i3, "q"), step("guitar", i4, "q"),
                step("guitar", 12, "q"), step("guitar", i4, "q"), step("guitar", 0, "h", "~"),
            ],
            "sourceTag": "アドリブ理論",
        })

        # =====================================================================
        # BASS 2-BAR PHRASES (4 distinct archetypes per scale)
        # =====================================================================
        # Bass 2-bar #1: Groove + End Fill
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
            "steps": [
                step("bass", 0, "q"), step("bass", 0, "8"), step("bass", i3, "8"), step("bass", i4, "q"), step("bass", i3, "q"),
                step("bass", 0, "q"), step("bass", i2, "8"), step("bass", i3, "8"), step("bass", i4, "8"), step("bass", 12, "8"), step("bass", 0, "q", "~"),
            ],
            "sourceTag": "ベース・フィルイン",
        })

        # Bass 2-bar #2: Octave & Syncopation
        out.append({
            "id": f"mb-b2-{scale}-02",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・オクターヴ＆裏拍",
            "genre": "cityPop" if genre in ("cityPop", "funk", "rnb") else genre,
            "difficulty": 2,
            "title": f"{ja}・2小節 オクターヴ跳躍グルーヴ",
            "tipTemplate": f"低音{{d:0}}と高音オクターヴを交互に刻み、2小節目で{{d:{i4}}}を絡めて跳ねるノリを作ります。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", 0, "8"), step("bass", 12, "8"), step("bass", i3, "q"), step("bass", i4, "q"),
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", i4, "8"), step("bass", i3, "8"), step("bass", i2, "q"), step("bass", 0, "q", "~"),
            ],
            "sourceTag": "シティポップ名フレーズ",
        })

        # Bass 2-bar #3: 2-Bar Walking Bass
        out.append({
            "id": f"mb-b2-{scale}-03",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・ウォーキング基礎",
            "genre": "jazz",
            "difficulty": 1,
            "title": f"{ja}・2小節 4分ウォーキング往復",
            "tipTemplate": f"1小節目を上昇、2小節目を下降で構成するジャズ＆ブルースの基本ウォーキング。4拍目で次のルートへ自然に戻ります。",
            "groove": "q",
            "bars": 2,
            "steps": [
                step("bass", 0, "q"), step("bass", i1, "q"), step("bass", i2, "q"), step("bass", i3, "q"),
                step("bass", i4, "q"), step("bass", i3, "q"), step("bass", i2, "q"), step("bass", i1, "q"),
            ],
            "sourceTag": "ウォーキング超入門",
        })

        # Bass 2-bar #4: Pocket + Double-Stop Ending
        out.append({
            "id": f"mb-b2-{scale}-04",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "2小節・R&Bポケット＆重音",
            "genre": "rnb",
            "difficulty": 2,
            "title": f"{ja}・2小節 ポケット維持＋重音締め",
            "tipTemplate": f"1小節目をシンプルなポケットで鳴らし、2小節目末に{{d:0}}と{{d:{i2}}}の重音（ダブルストップ）で印象的に締めます。",
            "groove": "8",
            "bars": 2,
            "steps": [
                step("bass", 0, "q"), step("bass", i4, "8"), step("bass", 12, "8"), step("bass", 0, "h"),
                step("bass", 0, "8"), step("bass", i2, "8"), step("bass", i3, "q"), dstep("bass", 0, i2, "h", "~"),
            ],
            "sourceTag": "R&Bベースの技法",
        })

        # =====================================================================
        # BASS 4-BAR PHRASES (4 distinct archetypes per scale)
        # =====================================================================
        # Bass 4-bar #1: 4-bar Walking & Fill
        out.append({
            "id": f"mb-b4-{scale}-01",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・ウォーキング＆展開",
            "genre": "jazz" if genre in ("jazz", "fusion") else genre,
            "difficulty": 2,
            "title": f"{ja}・4小節 ロング・ウォーキングライン",
            "tipTemplate": f"4小節単位で上昇→折り返し→オクターブ頂点→8分フィルで戻る、バンドアンサンブルの基本となる4小節設計です。",
            "groove": "q",
            "bars": 4,
            "steps": [
                step("bass", 0, "q"), step("bass", i1, "q"), step("bass", i2, "q"), step("bass", i3, "q"),
                step("bass", i4, "q"), step("bass", i3, "q"), step("bass", i2, "q"), step("bass", i1, "q"),
                step("bass", 0, "q"), step("bass", i2, "q"), step("bass", i4, "q"), step("bass", 12, "q"),
                step("bass", i4, "8"), step("bass", i3, "8"), step("bass", i2, "8"), step("bass", i1, "8"), step("bass", 0, "h", "~"),
            ],
            "sourceTag": "ウォーキング超入門",
        })

        # Bass 4-bar #2: 3-Bar Pocket + 4th-Bar Fill (R&B Standard)
        out.append({
            "id": f"mb-b4-{scale}-02",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・3小節支え＋4小節目おかず",
            "genre": "rnb",
            "difficulty": 2,
            "title": f"{ja}・4小節 R&B鉄板ポケット＆フィル",
            "tipTemplate": f"プロの現場で最も多い構成。1〜3小節目は{{d:0}}中心の堅実なグルーヴで支え、4小節目だけ華やかにフィルを入れます。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("bass", 0, "q"), step("bass", i4, "8"), step("bass", 12, "8"), step("bass", 0, "h"),
                step("bass", 0, "q"), step("bass", i3, "8"), step("bass", i4, "8"), step("bass", 0, "h"),
                step("bass", 0, "q"), step("bass", i4, "8"), step("bass", 12, "8"), step("bass", i3, "h"),
                step("bass", i2, "8"), step("bass", i3, "8"), step("bass", i4, "8"), step("bass", 12, "8"), step("bass", i4, "q"), step("bass", 0, "q", "~"),
            ],
            "sourceTag": "R&Bベースの技法",
        })

        # Bass 4-bar #3: 4-Bar Octave Funk / City Pop Drive
        out.append({
            "id": f"mb-b4-{scale}-03",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・オクターヴ・ドライブ",
            "genre": "cityPop",
            "difficulty": 2,
            "title": f"{ja}・4小節 シティポップ／ファンク循環",
            "tipTemplate": f"オクターヴを軸に、2小節目と4小節目の語尾だけ変化をつけることで飽きずに踊れる4小節循環になります。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", 0, "q"), step("bass", i3, "q"), step("bass", i4, "q"),
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", i4, "8"), step("bass", i3, "8"), step("bass", i2, "h"),
                step("bass", 0, "8"), step("bass", 12, "8"), step("bass", 0, "q"), step("bass", i3, "q"), step("bass", i4, "q"),
                step("bass", 12, "8"), step("bass", i4, "8"), step("bass", i3, "8"), step("bass", i2, "8"), step("bass", 0, "h", "~"),
            ],
            "sourceTag": "シティポップ名フレーズ",
        })

        # Bass 4-bar #4: 4-Bar Melodic Bass Solo Arc
        out.append({
            "id": f"mb-b4-{scale}-04",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4小節・歌うベースソロ",
            "genre": "fusion",
            "difficulty": 3,
            "title": f"{ja}・4小節 低音→ハイポジションソロ",
            "tipTemplate": f"1〜2小節目は中低域で語り、3小節目で1〜2弦のハイポジションへ歌い上げて4小節目でルートへ帰還するベースソロ構成です。",
            "groove": "8",
            "bars": 4,
            "steps": [
                step("bass", 0, "q"), step("bass", i2, "8"), step("bass", i3, "8"), step("bass", i4, "h", "~"),
                step("bass", i2, "q"), step("bass", i3, "8"), step("bass", i4, "8"), step("bass", 12, "h", "~"),
                step("bass", 12, "8"), step("bass", i4, "8"), step("bass", 12, "q"), step("bass", i4, "8"), step("bass", i3, "8"), step("bass", i4, "q"),
                step("bass", i3, "8"), step("bass", i2, "8"), step("bass", i1, "q"), step("bass", 0, "h", "~"),
            ],
            "sourceTag": "ベース・フィルイン",
        })

    return out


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
