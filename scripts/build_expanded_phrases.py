#!/usr/bin/env python3
"""Expands licks_single.json and licks_overlay.json to 400+ practical, scale-aligned phrases (no forced artist names)."""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RES_DIR = ROOT / "Sources" / "FretBoxCore" / "Resources"

# Exact scale semitone intervals matching MusicTheory.swift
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
    "minorPentatonic": "rock",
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

# Clean playable Box-1 fret offsets for semitones 0..15 (relative to root on lowest string)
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


def make_step(instrument: str, semitone: int, suffix: str = "", rhythm: str | None = None) -> dict:
    s, o = (GUITAR_MAP if instrument == "guitar" else BASS_MAP)[semitone]
    note = {"s": s, "o": o}
    if suffix:
        note["t"] = suffix
    step: dict = {"n": [note]}
    if rhythm:
        step["r"] = rhythm
    return step


def make_double(instrument: str, semi1: int, semi2: int, suffix: str = "", rhythm: str | None = None) -> dict:
    m = GUITAR_MAP if instrument == "guitar" else BASS_MAP
    s1, o1 = m[semi1]
    s2, o2 = m[semi2]
    if s1 == s2:
        # Fallback to single note if same string
        return make_step(instrument, semi1, suffix, rhythm)
    n1 = {"s": s1, "o": o1}
    n2 = {"s": s2, "o": o2}
    if suffix:
        n1["t"] = suffix
        n2["t"] = suffix
    step: dict = {"n": [n1, n2]}
    if rhythm:
        step["r"] = rhythm
    return step


def build_steps_from_semitones(instrument: str, semis: list[int], groove: str = "8") -> list[dict]:
    out = []
    for idx, semi in enumerate(semis):
        is_last = idx == len(semis) - 1
        r = "q" if (is_last and groove != "q") else (groove if groove in ("q", "t", "16") else None)
        suf = "~" if is_last else ""
        out.append(make_step(instrument, semi, suf, r))
    return out


def generate_single_expansions() -> list[dict]:
    """Generates 136 practical, technique-focused single-scale phrases (4 guitar + 4 bass per scale)."""
    extra: list[dict] = []

    for scale, ivs in SCALE_INTERVALS.items():
        ja = SCALE_JA[scale]
        genre = SCALE_GENRE[scale]
        ext = ivs + [12]
        n = len(ext)

        # Pattern 1: 3-note ascending sequence (1-2-3, 2-3-4, 3-4-5 -> resolve)
        seq3 = [ext[0], ext[1], ext[2], ext[1], ext[2], ext[3 % n], ext[2], ext[3 % n], ext[4 % n]]
        # Pattern 2: 4-note descending turnaround sequence (top down in groups of 4)
        top = ext[-1]
        d1 = ext[-2]
        d2 = ext[-3]
        d3 = ext[-4]
        d4 = ext[-5] if n >= 5 else ext[0]
        seq4_desc = [top, d1, d2, d3, d1, d2, d3, d4, ext[0]]
        # Pattern 3: Interval skip (1 -> 3 -> 2 -> 4 -> 3 -> 5 -> R)
        skip_pat = [ext[0], ext[2 % n], ext[1 % n], ext[3 % n], ext[2 % n], ext[4 % n], ext[-1]]
        # Pattern 4: Target-tone enclosure (approach characteristic/3rd tone from above & below)
        target = ivs[2] if len(ivs) > 2 else ivs[-1]
        above = min(target + 1, 12)
        below = max(target - 1, 0)
        enc_pat = [0, ivs[1], above, below, target, ivs[-1], 12]

        # Guitar 4 practical technique phrases per scale (17 * 4 = 68)
        extra.append({
            "id": f"ex-g-{scale}-seq3",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "3音シーケンス（3連符）",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・3音上昇シーケンス",
            "tipTemplate": f"スケール音を3音ずつ折り返して上がる定番シーケンス。{{d:{ext[0]}}}→{{d:{ext[1]}}}→{{d:{ext[2]}}}の塊を3連符で弾くと一気にプロっぽく聴こえます。",
            "groove": "t",
            "steps": build_steps_from_semitones("guitar", seq3, "t"),
            "sourceTag": "スケール運用法",
        })
        extra.append({
            "id": f"ex-g-{scale}-seq4",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4音下降シーケンス（16分）",
            "genre": genre,
            "difficulty": 3,
            "title": f"{ja}・4音折り返し下降ラン",
            "tipTemplate": f"高音ルート（{{d:0}}）から4音単位で折り返しながら降りる実践フィル。リズムの切れ目や小節の締めにそのまま使えます。",
            "groove": "16",
            "steps": build_steps_from_semitones("guitar", seq4_desc, "16"),
            "sourceTag": "スケール運用法",
        })
        extra.append({
            "id": f"ex-g-{scale}-skip",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "音飛ばし（ワイドインターバル）",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・1音飛ばしメロディック展開",
            "tipTemplate": f"隣り合う音を順番に弾くマンネリを打破する1音飛ばし。{{d:{ext[0]}}}→{{d:{ext[2 % n]}}}→{{d:{ext[1 % n]}}}→{{d:{ext[3 % n]}}}と跳躍すると歌うラインになります。",
            "groove": "8",
            "steps": build_steps_from_semitones("guitar", skip_pat, "8"),
            "sourceTag": "次世代ペンタ",
        })
        extra.append({
            "id": f"ex-g-{scale}-enc",
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "エンクロージャー（上下挟み込み）",
            "genre": genre,
            "difficulty": 3,
            "title": f"{ja}・ターゲット音の上下アプローチ",
            "tipTemplate": f"狙いたい音（{{d:{target}}}）を上下の半音で挟み込んで着地するジャズ／R&B定番の囲い込み技法です。",
            "groove": "8",
            "steps": build_steps_from_semitones("guitar", enc_pat, "8"),
            "sourceTag": "アドリブ理論",
        })

        # Bass 4 practical technique phrases per scale (17 * 4 = 68)
        bass_walk = [0, ivs[1], ivs[2 % len(ivs)], ivs[-1], 12]
        bass_fill_desc = [12, ivs[-1], ivs[-2], ivs[2 % len(ivs)], ivs[1], 0]
        bass_sync = [0, 0, ivs[-1], 12, ivs[2 % len(ivs)], ivs[1], 0]
        bass_ds_top = ivs[2] if len(ivs) > 2 else ivs[-1]

        extra.append({
            "id": f"ex-b-{scale}-walk",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "4分ウォーキング・ベース",
            "genre": "jazz" if genre in ("jazz", "fusion") else genre,
            "difficulty": 1,
            "title": f"{ja}・4分音符上昇ライン",
            "tipTemplate": f"1拍目に{{d:0}}をしっかり置き、{{d:{ivs[1]}}}・{{d:{ivs[2 % len(ivs)]}}}・{{d:{ivs[-1]}}}と4分音符で滑らかにオクターブ上へ繋ぎます。",
            "groove": "q",
            "steps": build_steps_from_semitones("bass", bass_walk, "q"),
            "sourceTag": "ウォーキング超入門",
        })
        extra.append({
            "id": f"ex-b-{scale}-fill",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "小節末・下降フィルイン",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・オクターブ上から戻るフィル",
            "tipTemplate": f"小節の後半2拍で高音ルートから{{d:{ivs[-1]}}}→{{d:{ivs[-2]}}}→{{d:0}}と戻る、実戦で一番使いやすいおかずパターンです。",
            "groove": "8",
            "steps": build_steps_from_semitones("bass", bass_fill_desc, "8"),
            "sourceTag": "ベース・フィルイン",
        })
        extra.append({
            "id": f"ex-b-{scale}-sync",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "16ビート・ポケットグルーヴ",
            "genre": "funk" if genre in ("funk", "rnb", "cityPop") else genre,
            "difficulty": 2,
            "title": f"{ja}・16分シンコペーションライン",
            "tipTemplate": f"低音{{d:0}}の連打から{{d:{ivs[-1]}}}・オクターブへ跳ね上げることで、タイトで踊れるポケットを作ります。",
            "groove": "16",
            "steps": build_steps_from_semitones("bass", bass_sync, "16"),
            "sourceTag": "R&Bベースの技法",
        })
        extra.append({
            "id": f"ex-b-{scale}-double",
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": "重音奏法（ベース・ダブルストップ）",
            "genre": genre,
            "difficulty": 2,
            "title": f"{ja}・ルート＋上声の重音フィル",
            "tipTemplate": f"低音{{d:0}}と上声{{d:{bass_ds_top}}}の重音（ダブルストップ）を小節末に響かせると、コード感あふれる印象的なフィルになります。",
            "groove": "q",
            "steps": [
                make_step("bass", 0, "", "q"),
                make_step("bass", ivs[-1], "", "8"),
                make_step("bass", 12, "", "8"),
                make_double("bass", 0, bass_ds_top, "~", "h"),
            ],
            "sourceTag": "ベース・フィルイン",
        })

    return extra


def generate_overlay_expansions() -> list[dict]:
    """Generates 48 additional technique-focused overlay-scale hybrid phrases (guitar & bass)."""
    pairs: list[tuple[str, str, str, str, str, list[int], str]] = [
        ("minorPentatonic", "dorian", "funk", "ペンタ＋ドリアン6度シーケンス",
         "ペンタの定番3音にドリアン特性音の{d:9}を折り返しで混ぜる実践フレーズです。",
         [0, 3, 5, 7, 9, 7, 10, 9, 7, 5, 3, 0], "16"),
        ("minorPentatonic", "majorPentatonic", "blues", "メジャー↔マイナー3度切替フィル",
         "同じポジション内で{d:3}と{d:4}を切り替え、コードの明暗を1フレーズで表現します。",
         [0, 2, 3, 4, 7, 9, 10, 12], "8"),
        ("minorPentatonic", "mixolydian", "rnb", "7thコード感・3度＆13th差し込み",
         "マイナーペンタをベースに、ドミナント7thの決め手となる{d:4}と{d:9}を要所に置きます。",
         [0, 3, 4, 7, 9, 10, 7, 4, 0], "8"),
        ("minorPentatonic", "blues", "blues", "3連ブルーノート・ターンアラウンド",
         "マイナーペンタの下降に{d:6}を3連符で挟み込むブルース常套句です。",
         [12, 10, 7, 6, 5, 3, 0], "t"),
        ("minorPentatonic", "naturalMinor", "rock", "9th＆♭6 ドラマチック拡張",
         "ペンタ5音に{d:2}と{d:8}を足し、哀愁と広がりを加えたマイナーリードです。",
         [0, 2, 3, 5, 7, 8, 7, 3, 0], "8"),
        ("majorPentatonic", "mixolydian", "funk", "メジャーペンタ＋♭7 グルーヴ",
         "明るいメジャーペンタに{d:10}を1音足すことで、ファンキーな7thコード感を作ります。",
         [0, 2, 4, 7, 9, 10, 9, 7, 0], "8"),
        ("majorPentatonic", "lydian", "fusion", "メジャーペンタ＋♯4 浮遊シーケンス",
         "メジャーペンタの開放感に{d:6:♯4}を加えて幻想的な広がりを演出します。",
         [0, 2, 4, 6, 7, 9, 12], "8"),
        ("majorPentatonic", "major", "cityPop", "メジャーペンタ＋長7度 シティポップ",
         "{d:11}を経過音・着地点に使うことで、maj7コードの都会的な響きが際立ちます。",
         [0, 2, 4, 7, 9, 11, 12], "8"),
        ("blues", "dorian", "fusion", "ブルーノート＋ドリアン6度 都会的ブルース",
         "{d:6}の泥臭さと{d:9}の洗練感を1つのラインに溶け込ませたフュージョンフレーズです。",
         [0, 3, 5, 6, 7, 9, 10, 7, 0], "8"),
        ("blues", "mixolydian", "blues", "♭3→3＆♭5 コンプリートブルース",
         "ブルーススケールの{d:6}とミクソリディアンの{d:4}を自在に行き来する王道ハイブリッドです。",
         [0, 3, 4, 5, 6, 7, 10, 7, 4, 0], "8"),
        ("dorian", "mixolydian", "funk", "ドリアン×ミクソリディアン 3度切替ファンク",
         "マイナーとドミナントの境界を{d:3}→{d:4}の半音で繋ぐファンクの鉄板アプローチです。",
         [0, 2, 3, 4, 7, 9, 10, 12], "16"),
        ("dorian", "melodicMinor", "jazz", "ドリアン＋長7度 モダンジャズ経過",
         "ドリアンに{d:11}を経過音で加えると、ビバップ＆コンテンポラリージャズ感が一気に増します。",
         [0, 2, 3, 5, 7, 9, 10, 11, 12], "8"),
        ("mixolydian", "altered", "jazz", "前半ミクソ→後半オルタード解決",
         "V7前半を{d:4}・{d:7}・{d:10}で安定させ、後半に{d:1:♭9}・{d:8:♯5}で緊張を作って解決します。",
         [0, 4, 7, 10, 8, 6, 3, 1, 0], "8"),
        ("mixolydian", "combDim", "fusion", "ミクソリディアン＋♭9/♯11 スパイス",
         "ミクソリディアンの{d:9}（13th）を保ちつつ、コンディミの{d:1}・{d:6}でスリルを加えます。",
         [0, 1, 4, 6, 7, 9, 10, 12], "8"),
        ("mixolydian", "wholeTone", "jazz", "ドミナント後半ホールトーン浮遊",
         "通常の7thラインから全音音階（{d:6:♯4}・{d:8:♯5}）へ滑らかに切り替えてアウト感を出します。",
         [0, 4, 6, 8, 10, 12], "8"),
        ("mixolydian", "hmp5Below", "fusion", "マイナー解決V7・♭9＆♭13アプローチ",
         "V7からマイナーコードへ解決する直前に{d:8}と{d:1}を混ぜてドラマチックに繋ぎます。",
         [0, 4, 5, 7, 8, 7, 4, 1, 0], "8"),
        ("major", "lydian", "fusion", "アボイド4度→♯4 置き換えテクニック",
         "メジャースケールの4度を{d:6:♯4}に変えるだけで、maj7上の浮遊感あるソロに変化します。",
         [0, 2, 4, 6, 7, 9, 11, 12], "8"),
        ("naturalMinor", "harmonicMinor", "rock", "♭7→長7度 クライマックス解決",
         "ナチュラルマイナーの終止で{d:11}→{d:0}の強い導音を使うドラマチックな定番技です。",
         [0, 2, 3, 5, 7, 8, 11, 12], "8"),
        ("naturalMinor", "dorian", "rnb", "♭6↔ナチュラル6度 色彩コントロール",
         "同じマイナー上で{d:8}（切なさ）と{d:9}（都会的）を対比させる表現力の高いラインです。",
         [0, 3, 5, 7, 8, 9, 10, 12], "8"),
        ("naturalMinor", "phrygian", "rock", "2度→♭2 スパニッシュ／ダーク切替",
         "マイナーフレーズの最後に{d:1}→{d:0}の半音下降を入れると強烈な緊張感が生まれます。",
         [0, 3, 5, 7, 8, 7, 1, 0], "8"),
        ("locrian", "halfDiminished", "jazz", "m7♭5 ♭2→ナチュラル9th洗練",
         "ロクリアンに{d:2}を取り入れることで、マイナー2-5-1のII小節が滑らかに歌います。",
         [0, 2, 3, 5, 6, 8, 10, 12], "8"),
        ("altered", "combDim", "jazz", "V7 オルタード×13th テンション自在",
         "暗いオルタードに{d:9}（13th）を混ぜて明暗をコントロールする上級ドミナント運用です。",
         [0, 1, 3, 4, 6, 8, 9, 10, 12], "8"),
        ("minorPentatonic", "lydian", "fusion", "マイナーペンタ×リディアン ワイド浮遊",
         "ペンタの馴染みある形に{d:6:♯4}と{d:11}を差し込むと、コンテンポラリーな響きになります。",
         [0, 3, 5, 6, 7, 11, 12], "8"),
        ("majorPentatonic", "harmonicMinor", "fusion", "メジャーペンタ×ハーモニック 異国コントラスト",
         "明るいペンタから{d:8}→{d:11}の増2度へ切り替えると、意表を突くエキゾチック展開になります。",
         [0, 2, 4, 7, 8, 11, 12], "8"),
    ]

    extra: list[dict] = []
    for idx, (pri, sec, genre, title, tip, semis, groove) in enumerate(pairs, start=1):
        for inst, tag in (("guitar", "重ね技：スケール運用"), ("bass", "重ね技：ベース運用")):
            extra.append({
                "id": f"ex-ov-{inst[0]}-{idx:02d}",
                "instrument": inst,
                "primaryScale": pri,
                "overlayScale": sec,
                "artistStyle": tag,
                "genre": genre,
                "difficulty": 2 if groove in ("8", "t") else 3,
                "title": title,
                "tipTemplate": tip,
                "groove": groove,
                "steps": build_steps_from_semitones(inst, semis, groove),
                "sourceTag": "スケール運用法",
            })
    return extra


def main() -> None:
    single_path = RES_DIR / "licks_single.json"
    overlay_path = RES_DIR / "licks_overlay.json"

    existing_single: list[dict] = json.loads(single_path.read_text(encoding="utf-8"))
    existing_overlay: list[dict] = json.loads(overlay_path.read_text(encoding="utf-8"))

    # Remove previous ex-* entries so script is cleanly idempotent
    base_single = [p for p in existing_single if not p["id"].startswith("ex-")]
    base_overlay = [p for p in existing_overlay if not p["id"].startswith("ex-")]

    new_single = base_single + generate_single_expansions()
    new_overlay = base_overlay + generate_overlay_expansions()

    assert len(new_single) == len({p["id"] for p in new_single}), "Duplicate single IDs!"
    assert len(new_overlay) == len({p["id"] for p in new_overlay}), "Duplicate overlay IDs!"

    single_path.write_text(json.dumps(new_single, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    overlay_path.write_text(json.dumps(new_overlay, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"Total single phrases:  {len(new_single)}")
    print(f"Total overlay phrases: {len(new_overlay)}")
    print(f"Grand total:           {len(new_single) + len(new_overlay)}")


if __name__ == "__main__":
    main()
