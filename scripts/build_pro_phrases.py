#!/usr/bin/env python3
"""
1. Deduplicates exact note-sequence overlaps in licks_single.json and licks_overlay.json.
2. Authors +350 pro-grade, session-ready phrases with rests, ghost notes (x), half/quarter/full bends,
   slides, legato, double-stops, CAGED position shifts, and bass slap (T/P) across all 17 scales.
3. Validates 0 duplicate IDs, 0 duplicate note sequences, 0..22 fret bounds across all 12 keys,
   and >=80% articulation/rest coverage on all new pro phrases.
"""

import json
import re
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

# Box-1 (mid), Box-Low, and CAGED Box-2 (+3/+5 slide extension, keeping max offset <= 10 so all 12 keys fit 0..22!)
G_MID: dict[int, tuple[int, int]] = {
    0: (4, 2), 1: (4, 3), 2: (3, -1), 3: (3, 0), 4: (3, 1), 5: (3, 2),
    6: (3, 3), 7: (2, 0), 8: (2, 1), 9: (2, 2), 10: (2, 3), 11: (2, 4),
    12: (1, 0), 13: (1, 1), 14: (1, 2), 15: (1, 3),
}

G_HIGH: dict[int, tuple[int, int]] = {
    0: (3, 7), 1: (3, 8), 2: (2, 5), 3: (2, 6), 4: (2, 7), 5: (2, 8),
    6: (2, 9), 7: (1, 5), 8: (1, 6), 9: (1, 7), 10: (1, 8), 11: (1, 9),
    12: (1, 10),
}

B_MID: dict[int, tuple[int, int]] = {
    0: (4, 0), 1: (4, 1), 2: (4, 2), 3: (4, 3), 4: (3, -1), 5: (3, 0),
    6: (3, 1), 7: (3, 2), 8: (3, 3), 9: (3, 4), 10: (2, 0), 11: (2, 1),
    12: (2, 2), 13: (2, 3), 14: (1, -1), 15: (1, 0),
}

B_HIGH: dict[int, tuple[int, int]] = {
    0: (2, 2), 1: (2, 3), 2: (1, -1), 3: (1, 0), 4: (1, 1), 5: (1, 2),
    6: (1, 3), 7: (1, 4), 8: (1, 5), 9: (1, 6), 10: (1, 7), 11: (1, 8),
    12: (1, 9),
}


def note_dto(s: int, o: int, t: str = "") -> dict:
    d = {"s": s, "o": o}
    if t:
        d["t"] = t
    return d


def st(inst: str, semi: int, r: str = "8", t: str = "", high: bool = False) -> dict:
    if inst == "guitar":
        m = G_HIGH if (high and semi in G_HIGH) else G_MID
    else:
        m = B_HIGH if (high and semi in B_HIGH) else B_MID
    s, o = m[semi]
    return {"n": [note_dto(s, o, t)], "r": r}


def raw_st(s: int, o: int, r: str = "8", t: str = "") -> dict:
    return {"n": [note_dto(s, o, t)], "r": r}


def rest(r: str = "8") -> dict:
    return {"n": [], "r": r}


def ghost(inst: str, string: int, offset: int, r: str = "16", slap: str = "") -> dict:
    return {"n": [note_dto(string, offset, f"x{slap}")], "r": r}


def ds(s1: int, o1: int, t1: str, s2: int, o2: int, t2: str = "", r: str = "8") -> dict:
    return {"n": [note_dto(s1, o1, t1), note_dto(s2, o2, t2)], "r": r}


def note_signature(rec: dict) -> str:
    """Canonical signature of (instrument, steps) for duplicate detection."""
    parts = []
    for step in rec["steps"]:
        ns = ",".join(f"{n['s']}:{n['o']}:{n.get('t', '')}" for n in step["n"])
        parts.append(f"{step.get('r', '')}[{ns}]")
    return f"{rec['instrument']}|{rec['primaryScale']}|{rec.get('overlayScale') or ''}|" + ";".join(parts)


def has_articulation_or_rest(rec: dict) -> bool:
    for step in rec["steps"]:
        if not step["n"]:
            return True
        for n in step["n"]:
            if n.get("t"):
                return True
    return False


def build_pro_guitar_phrases() -> list[dict]:
    """Generates 180+ authentic, articulation-rich guitar phrases across all 17 scales."""
    out: list[dict] = []

    # 1. Hand-crafted signature session licks (Blues, Neo-Soul/R&B, Funk, Jazz/Fusion)
    handcrafted = [
        # --- BLUES / ROCK ---
        ("pro-g-bl-01", "minorPentatonic", "blues", 2, "ユニゾンベンド＆クォーター解決",
         "1弦ルートと2弦♭7の全音ベンドを重ねるユニゾンベンドから、{d:3}のクォーターベンドで締める定番ブルース表現です。",
         "8", 1, "ブルース実戦", "ブルース・ユニゾンベンド",
         [ds(1, 0, "", 2, 3, "b", "q"), rest("8"), raw_st(2, 0, "8"), raw_st(3, 2, "8", "p"), raw_st(3, 0, "8", "¼"), raw_st(4, 2, "q", "~")]),

        ("pro-g-bl-02", "minorPentatonic", "blues", 2, "B.B.ボックス・ハイポジション展開",
         "Box-1からスライドでB.B.ボックス（2弦ルート域）へ移動し、休符を挟んで{d:2}→{d:3}の繊細なチョーキングで歌わせます。",
         "8", 2, "ブルース実戦", "B.B.ボックス横断",
         [raw_st(3, 2, "8", "/"), raw_st(3, 4, "8"), raw_st(2, 5, "q", "~"), rest("q"),
          raw_st(1, 5, "8", "b"), raw_st(1, 5, "8"), raw_st(2, 5, "8"), raw_st(2, 3, "8", "¼"), raw_st(3, 4, "h", "~")]),

        ("pro-g-bl-03", "blues", "blues", 2, "半音ベンド＆ブルーノート下降ターンアラウンド",
         "{d:5}から半音ベンド（½b）で{d:6}に触れ、裏拍からブルーノートを駆け降りる実戦ターンアラウンドです。",
         "8", 2, "ブルース実戦", "半音ベンド・ターンアラウンド",
         [rest("8"), raw_st(3, 2, "8", "½b"), raw_st(3, 0, "8"), raw_st(4, 2, "8", "~"), rest("q"), raw_st(2, 0, "q"),
          raw_st(3, 3, "8", "p"), raw_st(3, 2, "8", "p"), raw_st(3, 0, "8"), raw_st(4, 2, "8"), raw_st(4, 0, "q"), raw_st(5, 2, "q", "~")]),

        ("pro-g-bl-04", "majorPentatonic", "blues", 2, "CAGED横断・3度ダブルストップ・スライド",
         "3度音程の2音和音をポジション横断でスライドさせることで、ブルース＆サザンロックの豊かな厚みが出ます。",
         "8", 2, "ブルース実戦", "3度ダブルストップ横断",
         [ds(3, -1, "/", 2, 0, "/", "q"), ds(3, 1, "", 2, 2, "", "q"), rest("8"), ds(3, 4, "", 2, 5, "", "8"), ds(3, 1, "", 2, 2, "", "q"),
          ds(3, 1, "p", 2, 2, "", "8"), ds(3, -1, "", 2, 0, "", "8"), raw_st(4, 2, "h", "~")]),

        # --- NEO-SOUL / R&B ---
        ("pro-g-rnb-01", "minorPentatonic", "rnb", 2, "ネオソウル・4度ハンマリング＆休符ポケット",
         "1拍目の休符（裏拍入り）から4度ダブルストップにハンマリング装飾を入れる、ネオソウル／R&Bの定番フィルです。",
         "16", 1, "ネオソウル・R&B", "4度装飾＆裏拍入り",
         [rest("8"), ds(3, 0, "h", 4, 0, "h", "16"), ds(3, 2, "", 4, 2, "", "16"), rest("16"),
          ds(2, 0, "", 3, 0, "", "16"), raw_st(3, 2, "8", "p"), raw_st(3, 0, "8"), raw_st(4, 2, "q", "~")]),

        ("pro-g-rnb-02", "majorPentatonic", "rnb", 2, "6度ダブルストップ＋9thスライド解決",
         "6度ダブルストップの装飾にスライドを絡め、最後に{d:2}（9th）へふわっと着地する極上R&Bフィルです。",
         "8", 2, "ネオソウル・R&B", "6度装飾＆9th解決",
         [rest("8"), ds(3, 1, "h", 1, 0, "", "8"), ds(3, 2, "", 1, 2, "", "q"), rest("8"), ds(3, 4, "/", 1, 4, "/", "8"), ds(3, 2, "", 1, 2, "", "q"),
          raw_st(2, 2, "8", "p"), raw_st(2, 0, "8"), raw_st(3, 1, "8"), raw_st(3, -1, "h", "~")]),

        ("pro-g-rnb-03", "dorian", "rnb", 3, "16ビート・ゴースト混じりドリアン単音フィル",
         "ゴーストノート（x）で16ビートのノリを刻みつつ、ドリアンの{d:9}（13th）へ解決するモダンR&Bフレーズです。",
         "16", 1, "ネオソウル・R&B", "ゴースト＆13th解決",
         [ghost("guitar", 4, 2, "16"), raw_st(4, 2, "16"), ghost("guitar", 3, 0, "16"), raw_st(3, 0, "16", "h"),
          raw_st(3, 2, "16"), rest("16"), raw_st(2, 0, "16"), raw_st(2, 2, "q", "~")]),

        # --- FUNK ---
        ("pro-g-fnk-01", "dorian", "funk", 2, "裏拍スタート・16ビート単音カッティング",
         "頭を16分休符で抜いてゴーストノート（x）と{d:10}・{d:9}を鋭く刻む、JB／ファンク系の王道単音カッティングです。",
         "16", 1, "ファンク実戦", "16ビート裏拍カッティング",
         [rest("16"), raw_st(4, 2, "16"), ghost("guitar", 4, 2, "16"), raw_st(4, 0, "16", "h"),
          raw_st(4, 2, "16"), ghost("guitar", 3, 0, "16"), raw_st(2, 2, "16", "p"), raw_st(2, 0, "8"), rest("8")]),

        ("pro-g-fnk-02", "mixolydian", "funk", 2, "ミクソリディアン・ゴースト＆オクターブ・ファンク",
         "ゴーストノートを挟んだ16ビート単音からオクターブ2音同時弾きへ繋ぐ、切れ味抜群のファンクグルーヴです。",
         "16", 2, "ファンク実戦", "ゴースト＆オクターブ",
         [raw_st(4, 2, "16"), ghost("guitar", 4, 2, "16"), raw_st(3, 1, "16"), raw_st(2, 0, "16"),
          rest("8"), raw_st(2, 2, "8", "p"), raw_st(2, 0, "q"),
          ds(5, 2, "", 3, 4, "", "8"), ghost("guitar", 4, 2, "8"), ds(4, 0, "", 2, 3, "", "8"), ds(4, 2, "~", 2, 5, "~", "q")]),

        # --- JAZZ / FUSION ---
        ("pro-g-jz-01", "altered", "jazz", 3, "V7オルタード→トニック3度・半音解決（2小節）",
         "1小節目で{d:1:♭9}・{d:3:♯9}・{d:8:♯5}の強い緊張を作り、2小節目1拍目でIコードの3度へ滑らかに半音解決するジャズ鉄板ラインです。",
         "8", 2, "ジャズ実戦", "オルタード→I 解決",
         [rest("8"), raw_st(3, 1, "8"), raw_st(3, 3, "8", "h"), raw_st(2, 1, "8"), raw_st(2, 3, "8"), raw_st(1, 1, "8"), raw_st(1, 3, "8", "p"), raw_st(1, 1, "8"),
          raw_st(1, 0, "q", "~"), rest("q"), raw_st(2, 2, "8", "h"), raw_st(2, 0, "q", "~")]),

        ("pro-g-jz-02", "combDim", "fusion", 3, "コンディミ・短3度シフト＆13th着地（2小節）",
         "半音・全音の対称運指をスライドで短3度上へ移動し、{d:9}（13th）で都会的に着地するフュージョン定番です。",
         "8", 2, "ジャズ・フュージョン", "コンディミ短3度シフト",
         [raw_st(4, 2, "8", "h"), raw_st(4, 3, "8"), raw_st(3, 0, "8"), raw_st(3, 1, "8", "/"),
          raw_st(3, 3, "8"), raw_st(2, 0, "8"), raw_st(2, 2, "q", "~"),
          rest("8"), raw_st(2, 3, "8", "p"), raw_st(2, 2, "8"), raw_st(2, 0, "8"), raw_st(3, 1, "h", "~")]),

        ("pro-g-jz-03", "hmp5Below", "jazz", 3, "HMP5ビロウ・増2度下降＆ガイドトーン解決",
         "マイナーII-V-IのV7上で{d:4}→{d:1:♭9}の増2度をレガートで駆け降り、{d:8:♭13}経由で解決させる情熱ラインです。",
         "8", 2, "ジャズ実戦", "HMP5ビロウV7解決",
         [rest("8"), raw_st(2, 1, "8", "p"), raw_st(2, 0, "8"), raw_st(3, 2, "8", "p"), raw_st(3, 1, "8"), raw_st(4, 3, "8"), raw_st(4, 2, "q", "~"),
          raw_st(3, 1, "8", "/"), raw_st(3, 2, "8"), raw_st(2, 0, "8"), raw_st(2, 1, "8"), raw_st(2, 0, "h", "~")]),

        ("pro-g-jz-04", "major", "jazz", 3, "ビバップ・エンクロージャー＆ガイドトーン着地",
         "裏拍から3度・7度のガイドトーンを上下半音で挟み込むエンクロージャーで、コード進行がくっきり聴こえるジャズラインになります。",
         "8", 2, "ジャズ実戦", "ガイドトーン・エンクロージャー",
         [rest("8"), raw_st(3, 2, "8"), raw_st(3, 0, "8"), raw_st(3, 1, "q", "~"), raw_st(2, 0, "8"), raw_st(2, 2, "8"), raw_st(2, 4, "q"),
          raw_st(1, 1, "8"), raw_st(2, 4, "8"), raw_st(1, 0, "q", "~"), rest("q"), raw_st(2, 2, "q", "~")]),
    ]

    for pid, scale, genre, diff, title, tip, groove, bars, src, style, steps in handcrafted:
        out.append({
            "id": pid,
            "instrument": "guitar",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": style,
            "genre": genre,
            "difficulty": diff,
            "title": title,
            "tipTemplate": tip,
            "groove": groove,
            "bars": bars,
            "steps": steps,
            "sourceTag": src,
        })

    # 2. Systematic articulation-rich pro phrases for ALL 17 scales (10 per scale = 170 guitar phrases!)
    # Every single one uses rests, ghost notes, slides, hammer-ons/pull-offs, bends, or position shifts!
    for scale, ivs in SCALE_INTERVALS.items():
        ja = SCALE_JA[scale]
        i1 = ivs[1]
        i2 = ivs[2 % len(ivs)]
        i3 = ivs[3 % len(ivs)]
        i4 = ivs[-1]
        is_minor_like = (3 in ivs)
        is_dom_like = (4 in ivs and 10 in ivs)
        base_genre = "jazz" if scale in ("altered", "combDim", "hmp5Below", "locrian", "halfDiminished", "melodicMinor", "wholeTone") else (
            "blues" if scale in ("blues", "minorPentatonic") else (
                "funk" if scale in ("dorian", "mixolydian") else (
                    "fusion" if scale == "lydian" else "rnb"
                )
            )
        )

        # (a) Upbeat Rest + Legato Hammer/Pull Motif (1 bar)
        out.append({
            "id": f"pro-g-{scale}-upbeat",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "裏拍入り・レガート装飾", "genre": base_genre, "difficulty": 2,
            "title": f"{ja}・裏拍スタート＆ハンマリング装飾",
            "tipTemplate": f"1拍目の表を休符で抜いて裏拍から入り、{{d:{i1}}}→{{d:{i2}}}のハンマリングで滑らかに歌わせる実戦フレーズです。",
            "groove": "8", "bars": 1, "sourceTag": "実戦フレーズ",
            "steps": [rest("8"), st("guitar", i1, "8", "h"), st("guitar", i2, "8"), st("guitar", i3, "8", "p"),
                      st("guitar", i2, "8"), st("guitar", i4, "8"), st("guitar", 12, "q", "~")],
        })

        # (b) Ghost-Note 16th Funk / R&B Single-Note Fill (1 bar)
        gs, go = G_MID[i2]
        out.append({
            "id": f"pro-g-{scale}-ghost16",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "16ビート・ゴースト単音", "genre": "funk" if not base_genre == "jazz" else "fusion", "difficulty": 2,
            "title": f"{ja}・ゴーストノート混じり16分フィル",
            "tipTemplate": f"ゴーストノート（x）で16ビートの歯切れを作り、{{d:{i2}}}→{{d:{i4}}}へ跳ね上げるリズム重視の単音フィルです。",
            "groove": "16", "bars": 1, "sourceTag": "R&B・ファンク実戦",
            "steps": [st("guitar", 0, "16"), ghost("guitar", gs, go, "16"), st("guitar", i2, "16", "h"), st("guitar", i3, "16"),
                      rest("16"), ghost("guitar", gs, go, "16"), st("guitar", i4, "16"), st("guitar", 12, "16"),
                      st("guitar", i4, "8", "p"), st("guitar", i2, "q", "~")],
        })

        # (c) Position-Shift Slide (Box-1 -> High Register) (2 bars)
        out.append({
            "id": f"pro-g-{scale}-slide2b",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "CAGED横断スライド（2小節）", "genre": base_genre, "difficulty": 2,
            "title": f"{ja}・ポジション横断スライド展開（2小節）",
            "tipTemplate": f"1小節目のBox-1からスライド（/）でハイポジションへ移動し、休符を挟んで{{d:{i4}}}→{{d:0}}で締める横移動フレーズです。",
            "groove": "8", "bars": 2, "sourceTag": "CAGED横断",
            "steps": [st("guitar", 0, "8"), st("guitar", i2, "8", "/"), st("guitar", i3, "q", "~"), rest("8"), st("guitar", i4, "8", "/"), st("guitar", 12, "q"),
                      st("guitar", 0, "8", "", high=True), st("guitar", i2, "8", "h", high=True), st("guitar", i3, "8", "", high=True), st("guitar", i4, "8", "p", high=True),
                      st("guitar", i2, "q", "", high=True), st("guitar", 0, "q", "~", high=True)],
        })

        # (d) Bend / Chromatic Nuance Expressive Phrase (1 bar)
        bend_sym = "¼" if is_minor_like else "½b"
        bend_desc = "クォーターベンド（¼）" if is_minor_like else "半音ベンド（½b）"
        out.append({
            "id": f"pro-g-{scale}-bend",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": f"ニュアンス・{bend_desc}", "genre": "blues" if is_minor_like else base_genre, "difficulty": 2,
            "title": f"{ja}・{bend_desc}＆間を活かした語り",
            "tipTemplate": f"{{d:{i2}}}に{bend_desc}を加えて歌わせ、休符を挟んで{{d:0}}へ柔らかく着地する表情豊かなフレーズです。",
            "groove": "8", "bars": 1, "sourceTag": "表現力アップ",
            "steps": [st("guitar", 0, "8", "h"), st("guitar", i1, "8"), st("guitar", i2, "q", bend_sym), rest("8"),
                      st("guitar", i3, "8", "p"), st("guitar", i2, "8"), st("guitar", 0, "8", "~")],
        })

        # (e) Guide-Tone / Chord-Tone Target Resolution (2 bars)
        guide_semi = 3 if is_minor_like else (4 if 4 in ivs else i2)
        out.append({
            "id": f"pro-g-{scale}-guide2b",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "ガイドトーン着地（2小節）", "genre": "jazz" if is_dom_like else base_genre, "difficulty": 3,
            "title": f"{ja}・3度＆7度ターゲット着地（2小節）",
            "tipTemplate": f"1小節目で{{d:{i4}}}に着地し、休符を置いて2小節目で{{d:{guide_semi}}}へスライド解決させるコード感重視のラインです。",
            "groove": "8", "bars": 2, "sourceTag": "ジャズ・理論実戦",
            "steps": [rest("8"), st("guitar", 0, "8"), st("guitar", i1, "8", "h"), st("guitar", i2, "8"),
                      st("guitar", i3, "8"), st("guitar", i4, "q", "~"), rest("8"),
                      st("guitar", 12, "8", "p"), st("guitar", i4, "8"), st("guitar", i3, "8"), st("guitar", i2, "8", "/"),
                      st("guitar", guide_semi, "h", "~")],
        })

        # (f) Double-Stop Embellished Fill (1 bar)
        s_a, o_a = G_MID[i2]
        s_b, o_b = G_MID[i4]
        ds_step = ds(s_a, o_a, "h", s_b, o_b, "", "q") if s_a != s_b else st("guitar", i2, "q", "h")
        out.append({
            "id": f"pro-g-{scale}-dstop",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "ダブルストップ装飾フィル", "genre": "rnb", "difficulty": 2,
            "title": f"{ja}・2音同時装飾＆スライドフィル",
            "tipTemplate": f"単音から{{d:{i2}}}＋{{d:{i4}}}の2音同時弾きへ繋げることで、バッキング兼ソロの厚みが生まれます。",
            "groove": "8", "bars": 1, "sourceTag": "R&B実戦",
            "steps": [rest("8"), st("guitar", 0, "8", "/"), ds_step, st("guitar", i3, "8", "p"), st("guitar", i1, "8"), st("guitar", 0, "q", "~")],
        })

        # (g) Triplet Swing / Shuffle Syncopated Lick (2 bars)
        out.append({
            "id": f"pro-g-{scale}-trip2b",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "3連スウィング・コール＆レスポンス", "genre": "blues" if is_minor_like else "jazz", "difficulty": 3,
            "title": f"{ja}・3連符レガート＆休符レスポンス（2小節）",
            "tipTemplate": f"1小節目を3連符のプリングで跳ねさせ、休符を挟んで2小節目で{{d:{i4}}}→{{d:0}}へ歌い返すスウィングフレーズです。",
            "groove": "t", "bars": 2, "sourceTag": "シャッフル実戦",
            "steps": [st("guitar", i3, "t", "p"), st("guitar", i2, "t"), st("guitar", i1, "t"),
                      st("guitar", i2, "q", "~"), rest("q"), st("guitar", i4, "q"),
                      st("guitar", 12, "t", "p"), st("guitar", i4, "t"), st("guitar", i3, "t"),
                      st("guitar", i2, "t", "h"), st("guitar", i3, "t"), st("guitar", i2, "t"),
                      st("guitar", 0, "h", "~")],
        })

        # (h) Full 4-Bar Session Solo with Rests, Slides, Ghost Notes & Climax
        out.append({
            "id": f"pro-g-{scale}-solo4b",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "4小節・セッション実戦ソロ", "genre": base_genre, "difficulty": 3,
            "title": f"{ja}・4小節 間・スライド・頂点の実戦ソロ",
            "tipTemplate": f"1小節目裏拍入り→2小節目休符＆スライド展開→3小節目ハイポジション頂点→4小節目ビブラート着地の即戦力4小節ソロです。",
            "groove": "8", "bars": 4, "sourceTag": "4小節実戦ソロ",
            "steps": [
                # Bar 1 (4 beats)
                rest("8"), st("guitar", 0, "8", "h"), st("guitar", i1, "8"), st("guitar", i2, "8"), st("guitar", i3, "q", "~"), rest("q"),
                # Bar 2 (4 beats)
                st("guitar", i2, "8", "/"), st("guitar", i3, "8"), st("guitar", i4, "q"), rest("8"), st("guitar", i3, "8", "p"), st("guitar", i2, "q", "~"),
                # Bar 3 (4 beats: High register climax)
                st("guitar", 0, "8", "/", high=True), st("guitar", i2, "8", "", high=True), st("guitar", i3, "8", "h", high=True), st("guitar", i4, "8", "", high=True),
                st("guitar", 12, "q", "~", high=True), st("guitar", i4, "8", "p", high=True), st("guitar", i3, "8", "", high=True),
                # Bar 4 (4 beats: Resolution)
                st("guitar", i4, "8", "p"), st("guitar", i3, "8"), st("guitar", i2, "8", "p"), st("guitar", i1, "8"), st("guitar", 0, "h", "~"),
            ],
        })

        # (i) 4-Bar Call & Response with Ghost Notes & Syncopation
        out.append({
            "id": f"pro-g-{scale}-sync4b",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "4小節・シンコペーション＆呼吸", "genre": "rnb" if base_genre != "jazz" else "jazz", "difficulty": 3,
            "title": f"{ja}・4小節 休符とゴーストで歌うR&B/ジャズ",
            "tipTemplate": f"休符とゴーストノート（x）を織り交ぜ、1・3小節目の問いかけに2・4小節目で応えるプロ仕様の呼吸法です。",
            "groove": "8", "bars": 4, "sourceTag": "4小節実戦ソロ",
            "steps": [
                # Bar 1
                st("guitar", 0, "8"), ghost("guitar", gs, go, "8"), st("guitar", i2, "q", "~"), rest("h"),
                # Bar 2
                rest("q"), st("guitar", i3, "8", "h"), st("guitar", i4, "8"), st("guitar", 12, "q", "~"), rest("q"),
                # Bar 3
                st("guitar", i4, "8", "p"), st("guitar", i3, "8"), st("guitar", i2, "8", "/"), st("guitar", i3, "8"), rest("q"), st("guitar", i4, "q"),
                # Bar 4
                st("guitar", 12, "8", "p"), st("guitar", i4, "8"), st("guitar", i2, "q", bend_sym), st("guitar", 0, "h", "~"),
            ],
        })

        # (j) Wide-Interval Next-Gen Legato Phrase (1 bar)
        out.append({
            "id": f"pro-g-{scale}-wide1b",
            "instrument": "guitar", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "次世代ワイド・レガート", "genre": "fusion", "difficulty": 3,
            "title": f"{ja}・音飛ばし＆スライド・モダンライン",
            "tipTemplate": f"{{d:0}}→{{d:{i3}}}→{{d:{i1}}}→{{d:{i4}}}と広く跳躍してレガートで繋ぐ、現代フュージョン／ネオソウル風の洗練フレーズです。",
            "groove": "8", "bars": 1, "sourceTag": "次世代ペンタ",
            "steps": [st("guitar", 0, "8", "h"), st("guitar", i3, "8"), st("guitar", i1, "8", "/"), st("guitar", i4, "8"),
                      rest("8"), st("guitar", 12, "8", "p"), st("guitar", i2, "q", "~")],
        })

    return out


def build_pro_bass_phrases() -> list[dict]:
    """Generates 170+ authentic, 4-string native bass phrases with rests, ghost notes (x), and slap (T/P)."""
    out: list[dict] = []

    # 1. Hand-crafted signature 4-string bass grooves (R&B/City Pop, Slap/Funk, Jazz/Blues Walking)
    handcrafted = [
        # --- R&B / NEO-SOUL / CITY POP ---
        ("pro-b-rnb-01", "minorPentatonic", "rnb", 2, "休符ポケット＆ゴースト16ビート・ボトム",
         "1拍目裏の休符とゴーストノート（x）で深いポケットを作り、小節末に{d:10}→{d:0}のハンマリングで戻すR&B鉄板ラインです。",
         "16", 1, "R&Bベース実戦", "R&B・16ビートポケット",
         [raw_st(4, 0, "8"), rest("16"), ghost("bass", 4, 0, "16"), raw_st(4, 0, "8"), ghost("bass", 3, 2, "8"),
          rest("8"), raw_st(2, 0, "16", "h"), raw_st(2, 2, "16"), raw_st(3, 2, "8"), raw_st(4, 0, "8")]),

        ("pro-b-rnb-02", "dorian", "cityPop", 2, "シティポップ・オクターヴ＆6度スライド（2小節）",
         "休符でキレを出したオクターヴ刻みから、2小節目末にドリアン{d:9}を絡めた歌うハイポジションフィルへ繋ぎます。",
         "16", 2, "シティポップ実戦", "シティポップ・オクターヴ",
         [raw_st(4, 0, "8"), rest("16"), raw_st(2, 2, "16"), raw_st(4, 0, "8"), ghost("bass", 4, 0, "8"),
          raw_st(3, 2, "8"), raw_st(2, 0, "8"), raw_st(2, 2, "q"),
          raw_st(4, 0, "8"), rest("16"), raw_st(2, 2, "16"), raw_st(1, 0, "8", "h"), raw_st(1, 2, "8"),
          raw_st(2, -1, "8", "/"), raw_st(2, 0, "8"), raw_st(2, 2, "q", "~")]),

        # --- FUNK / SLAP (T = Thumb, P = Pop) ---
        ("pro-b-slp-01", "minorPentatonic", "funk", 2, "王道スラップ・オクターヴ＆ゴースト（T/P）",
         "親指サム（T）とゴースト（x）、人差し指プル（P）の組み合わせに{d:10}→{d:0}のハンマリングを混ぜたスラップ基本形です。",
         "16", 1, "スラップ実戦", "王道スラップ（T/P）",
         [raw_st(4, 0, "16", "T"), ghost("bass", 4, 0, "16", "T"), raw_st(2, 2, "16", "P"), rest("16"),
          raw_st(4, 0, "16", "T"), raw_st(2, 0, "16", "P"), raw_st(2, 2, "8", "h"),
          ghost("bass", 4, 0, "16", "T"), raw_st(3, 2, "16", "T"), raw_st(1, 0, "8", "P")]),

        ("pro-b-slp-02", "dorian", "funk", 3, "脱オクターヴ・モダン・スラップ（6度＆9度）",
         "オクターヴだけに頼らず、プル（P）で{d:9}（6度）や{d:2}（9度）を鳴らす現代的な脱オクターヴ・スラップです。",
         "16", 2, "脱オクターヴスラップ", "脱オクターヴ・スラップ",
         [raw_st(4, 0, "16", "T"), ghost("bass", 4, 0, "16", "T"), raw_st(1, -1, "16", "P"), rest("16"),
          raw_st(4, 0, "16", "T"), raw_st(2, -1, "16", "P"), raw_st(2, 0, "8", "h"), rest("q"),
          raw_st(4, 0, "16", "T"), ghost("bass", 3, 2, "16", "T"), raw_st(1, 0, "16", "P"), raw_st(1, 2, "16", "h"),
          raw_st(2, 2, "8", "P"), raw_st(3, 2, "8", "T"), raw_st(4, 0, "q", "T")]),

        ("pro-b-slp-03", "mixolydian", "funk", 3, "16ビート・フィンガーファンク（ゴースト連打）",
         "ゴーストノート（x）を挟んだタイトな16分フィンガーで、{d:4}と{d:10}のトライトーンを際立たせるファンクラインです。",
         "16", 1, "ファンクベース実戦", "16ビート・フィンガーファンク",
         [raw_st(4, 0, "16"), ghost("bass", 4, 0, "16"), raw_st(3, -1, "16", "h"), raw_st(3, 0, "16"),
          raw_st(3, 2, "16"), ghost("bass", 3, 2, "16"), raw_st(2, 0, "16"), rest("16"),
          raw_st(3, 4, "8", "p"), raw_st(3, 2, "8"), raw_st(4, 0, "q")]),

        # --- JAZZ / BLUES WALKING ---
        ("pro-b-wlk-01", "blues", "blues", 2, "テキサス・シャッフル3連ウォーキング（2小節）",
         "シャッフル3連の跳ねるノリでコードトーンを歩き、2小節目4拍目に半音アプローチを入れるブルース実践ラインです。",
         "t", 2, "ブルースベース実戦", "3連シャッフル・ウォーキング",
         [raw_st(4, 0, "t"), rest("t"), raw_st(4, 0, "t"), raw_st(3, -1, "q"), raw_st(3, 2, "t"), rest("t"), raw_st(3, 4, "t"), raw_st(2, 0, "q"),
          raw_st(2, 2, "q"), raw_st(2, 0, "t"), rest("t"), raw_st(3, 4, "t"), raw_st(3, 2, "q"), raw_st(3, 1, "q")]),

        ("pro-b-wlk-02", "major", "jazz", 2, "ジャズ4分ウォーキング＋半音アプローチ（4小節）",
         "1・3拍目にコードトーンを置き、各小節の4拍目に次の音への半音アプローチを配した王道4小節ジャズウォーキングです。",
         "q", 4, "ウォーキング実戦", "4小節ジャズ・ウォーキング",
         [raw_st(4, 0, "q"), raw_st(3, -1, "q"), raw_st(3, 2, "q"), raw_st(3, 3, "q"),
          raw_st(3, 4, "q"), raw_st(2, 1, "q"), raw_st(2, 2, "q"), raw_st(2, 1, "q"),
          raw_st(2, 0, "q"), raw_st(3, 4, "q"), raw_st(3, 2, "q"), raw_st(3, 0, "q"),
          raw_st(3, -1, "q"), raw_st(4, 2, "q"), raw_st(4, 1, "q"), raw_st(4, 0, "q", "~")]),

        ("pro-b-wlk-03", "dorian", "jazz", 3, "ハイポジション・ベースソロ・アルペジオ（2小節）",
         "1・2弦のハイポジションで休符とスライドを使い、コードトーン＋9th/13thを歌わせるメロディックなベースソロです。",
         "8", 2, "ベースソロ実戦", "ハイポジション・ソロ",
         [rest("8"), raw_st(2, 2, "8", "/"), raw_st(1, 0, "8", "h"), raw_st(1, 2, "8"), raw_st(1, 4, "q", "~"), rest("q"),
          raw_st(1, 6, "8", "p"), raw_st(1, 4, "8"), raw_st(1, 2, "8", "p"), raw_st(1, 0, "8"), raw_st(2, 2, "h", "~")]),
    ]

    for pid, scale, genre, diff, title, tip, groove, bars, src, style, steps in handcrafted:
        out.append({
            "id": pid,
            "instrument": "bass",
            "primaryScale": scale,
            "overlayScale": None,
            "artistStyle": style,
            "genre": genre,
            "difficulty": diff,
            "title": title,
            "tipTemplate": tip,
            "groove": groove,
            "bars": bars,
            "steps": steps,
            "sourceTag": src,
        })

    # 2. Systematic 4-string bass pro phrases for ALL 17 scales (9 per scale = 153 bass phrases!)
    for scale, ivs in SCALE_INTERVALS.items():
        ja = SCALE_JA[scale]
        i1 = ivs[1]
        i2 = ivs[2 % len(ivs)]
        i3 = ivs[3 % len(ivs)]
        i4 = ivs[-1]
        base_genre = "jazz" if scale in ("altered", "combDim", "hmp5Below", "locrian", "halfDiminished", "melodicMinor", "wholeTone") else (
            "blues" if scale == "blues" else (
                "funk" if scale in ("dorian", "mixolydian", "minorPentatonic") else (
                    "cityPop" if scale in ("major", "majorPentatonic") else "rnb"
                )
            )
        )
        gs, go = B_MID[0]

        # (a) R&B Rest-Pocket + Ghost-Note Groove (1 bar)
        out.append({
            "id": f"pro-b-{scale}-pocket1b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "R&B・休符＆ゴーストポケット", "genre": "rnb", "difficulty": 2,
            "title": f"{ja}・休符で生み出す16ビート・ポケット",
            "tipTemplate": f"1拍目のあとを休符とゴーストノート（x）で抜くことで、{{d:0}}と{{d:{i4}}}が太くうねるR&Bポケットが作れます。",
            "groove": "16", "bars": 1, "sourceTag": "R&Bベース実戦",
            "steps": [st("bass", 0, "8"), rest("16"), ghost("bass", gs, go, "16"), st("bass", i3, "8", "h"), st("bass", i4, "8"),
                      rest("8"), st("bass", 12, "8", "p"), st("bass", i4, "8"), st("bass", 0, "8")],
        })

        # (b) Slap Groove (T/P + Ghost) (1 bar)
        out.append({
            "id": f"pro-b-{scale}-slap1b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "スラップ・グルーヴ（T/P）", "genre": "funk", "difficulty": 2,
            "title": f"{ja}・サム＆プル（T/P）スラップ基本形",
            "tipTemplate": f"低音{{d:0}}をサム（T）で鳴らし、ゴースト（x）を挟んで高音{{d:{i4}}}・オクターブをプル（P）で弾く実践スラップです。",
            "groove": "16", "bars": 1, "sourceTag": "スラップ実戦",
            "steps": [st("bass", 0, "16", "T"), ghost("bass", gs, go, "16", "T"), st("bass", 12, "16", "P"), rest("16"),
                      st("bass", 0, "16", "T"), st("bass", i4, "16", "P"), st("bass", 12, "8", "h"),
                      ghost("bass", gs, go, "16", "T"), st("bass", i3, "16", "T"), st("bass", 12, "8", "P")],
        })

        # (c) Non-Octave Modern Slap (2 bars)
        out.append({
            "id": f"pro-b-{scale}-modslap2b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "脱オクターヴ・スラップ（2小節）", "genre": "funk", "difficulty": 3,
            "title": f"{ja}・脱オクターヴ・モダン・スラップ（2小節）",
            "tipTemplate": f"オクターブ以外の音（{{d:{i2}}}・{{d:{i4}}}）をプル（P）とハンマリングで鳴らす、洗練された2小節スラップです。",
            "groove": "16", "bars": 2, "sourceTag": "脱オクターヴスラップ",
            "steps": [st("bass", 0, "16", "T"), ghost("bass", gs, go, "16", "T"), st("bass", i2, "16", "P", high=True), rest("16"),
                      st("bass", 0, "8", "T"), st("bass", i4, "8", "P"), rest("q"),
                      st("bass", 0, "16", "T"), ghost("bass", gs, go, "16", "T"), st("bass", i3, "16", "P", high=True), st("bass", i4, "16", "h", high=True),
                      st("bass", 12, "8", "P"), st("bass", i3, "8", "T"), st("bass", 0, "q", "T")],
        })

        # (d) High-Position Singing Bar-End Fill (1 bar)
        out.append({
            "id": f"pro-b-{scale}-highfill",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "ハイポジション歌うフィル", "genre": "cityPop" if base_genre != "jazz" else "fusion", "difficulty": 2,
            "title": f"{ja}・1・2弦スライド歌うおかず",
            "tipTemplate": f"高音弦（1・2弦）へスライドで入り、{{d:{i2}}}→{{d:{i4}}}→{{d:0}}をレガートで歌わせるシティポップ／R&B定番フィルです。",
            "groove": "8", "bars": 1, "sourceTag": "ベース・フィルイン",
            "steps": [rest("8"), st("bass", 0, "8", "/", high=True), st("bass", i2, "8", "h", high=True), st("bass", i3, "8", "", high=True),
                      st("bass", i4, "8", "p", high=True), st("bass", i2, "8", "", high=True), st("bass", 0, "q", "~", high=True)],
        })

        # (e) Walking Bass with Beat-4 Chromatic Approach (2 bars)
        chrom_b1 = max(1, i3 - 1)
        chrom_b2 = 1
        out.append({
            "id": f"pro-b-{scale}-walk2b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "ウォーキング＋半音アプローチ（2小節）", "genre": "jazz", "difficulty": 2,
            "title": f"{ja}・4拍目クロマチック・ウォーキング（2小節）",
            "tipTemplate": f"1小節目4拍目に半音アプローチを置いて{{d:{i3}}}へ導き、2小節目4拍目からルート（{{d:0}}）へ半音解決する実戦ウォーキングです。",
            "groove": "q", "bars": 2, "sourceTag": "ウォーキング実戦",
            "steps": [st("bass", 0, "q"), st("bass", i1, "q"), st("bass", i2, "q"), st("bass", chrom_b1, "q", "/"),
                      st("bass", i3, "q"), st("bass", i4, "q"), st("bass", i2, "q"), st("bass", chrom_b2, "q", "~")],
        })

        # (f) 16th-Note Finger Funk with Syncopated Rests (2 bars)
        out.append({
            "id": f"pro-b-{scale}-ffunk2b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "16ビート・フィンガーファンク（2小節）", "genre": "funk", "difficulty": 3,
            "title": f"{ja}・ミュート＆裏拍フィンガーファンク（2小節）",
            "tipTemplate": f"休符とゴーストノートで音の切れ際を揃えることで、16ビートのうねりとタイトさを両立した2小節ラインです。",
            "groove": "16", "bars": 2, "sourceTag": "ファンクベース実戦",
            "steps": [st("bass", 0, "16"), ghost("bass", gs, go, "16"), st("bass", 0, "16"), rest("16"),
                      st("bass", i2, "16", "h"), st("bass", i3, "16"), ghost("bass", gs, go, "8"), rest("q"),
                      st("bass", 0, "16"), ghost("bass", gs, go, "16"), st("bass", i4, "16", "h"), st("bass", 12, "16"),
                      st("bass", i4, "8", "p"), st("bass", i3, "8"), st("bass", 0, "q", "~")],
        })

        # (g) Shuffle Triplet Blues/Jazz Bass Line (2 bars)
        out.append({
            "id": f"pro-b-{scale}-shuf2b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "3連シャッフル・ベース（2小節）", "genre": "blues", "difficulty": 2,
            "title": f"{ja}・休符入り3連シャッフルライン（2小節）",
            "tipTemplate": f"3連符の中抜き（タッ・タ）のハネ感で{{d:0}}・{{d:{i2}}}・{{d:{i4}}}を跳ねさせる、ブルース＆シャッフル定番の2小節です。",
            "groove": "t", "bars": 2, "sourceTag": "シャッフル実戦",
            "steps": [st("bass", 0, "t"), rest("t"), st("bass", 0, "t"), st("bass", i2, "q"),
                      st("bass", i3, "t"), rest("t"), st("bass", i4, "t"), st("bass", 12, "q"),
                      st("bass", i4, "t"), rest("t"), st("bass", i3, "t"), st("bass", i2, "q"),
                      st("bass", i1, "t"), st("bass", i2, "t"), st("bass", i1, "t"), st("bass", 0, "q", "~")],
        })

        # (h) 4-Bar R&B/City Pop Groove + Bar-4 High Fill (with Rests & Ghosts!)
        out.append({
            "id": f"pro-b-{scale}-rnb4b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "4小節・R&Bポケット＆歌うフィル", "genre": "rnb", "difficulty": 2,
            "title": f"{ja}・4小節 休符＆ゴースト維持＋4小節目フィル",
            "tipTemplate": f"1〜3小節目は休符とゴーストでグルーヴを保ち、4小節目だけ高音弦へスライドして歌う実戦4小節ベースです。",
            "groove": "8", "bars": 4, "sourceTag": "R&Bベース実戦",
            "steps": [
                # Bar 1
                st("bass", 0, "q"), rest("8"), ghost("bass", gs, go, "8"), st("bass", i4, "8", "h"), st("bass", 12, "8"), rest("q"),
                # Bar 2
                st("bass", 0, "q"), rest("8"), st("bass", i3, "8"), st("bass", i4, "q"), rest("q"),
                # Bar 3
                st("bass", 0, "8"), ghost("bass", gs, go, "8"), st("bass", 12, "q"), rest("8"), st("bass", i4, "8", "p"), st("bass", i3, "q"),
                # Bar 4 (High singing fill)
                st("bass", 0, "8", "/", high=True), st("bass", i2, "8", "h", high=True), st("bass", i3, "8", "", high=True), st("bass", i4, "8", "p", high=True),
                st("bass", i2, "q", "", high=True), st("bass", 0, "q", "~"),
            ],
        })

        # (i) 4-Bar High-Position Melodic Bass Solo
        out.append({
            "id": f"pro-b-{scale}-solo4b",
            "instrument": "bass", "primaryScale": scale, "overlayScale": None,
            "artistStyle": "4小節・ハイポジション・ベースソロ", "genre": "fusion" if base_genre != "jazz" else "jazz", "difficulty": 3,
            "title": f"{ja}・4小節 アルペジオ＆レガート・ベースソロ",
            "tipTemplate": f"1〜2弦の歌う音域で休符・スライド・レガートを使い分け、4小節のまとまったベースソロを組み立てます。",
            "groove": "8", "bars": 4, "sourceTag": "ベースソロ実戦",
            "steps": [
                # Bar 1
                rest("8"), st("bass", 0, "8", "/", high=True), st("bass", i2, "q", "~", high=True), rest("8"), st("bass", i3, "8", "h", high=True), st("bass", i4, "q", "", high=True),
                # Bar 2
                st("bass", i4, "8", "p", high=True), st("bass", i3, "8", "", high=True), st("bass", i2, "q", "~", high=True), rest("h"),
                # Bar 3
                st("bass", i2, "8", "h", high=True), st("bass", i3, "8", "", high=True), st("bass", i4, "8", "/", high=True), st("bass", 12, "8", "", high=True),
                st("bass", 12, "q", "~", high=True), st("bass", i4, "q", "", high=True),
                # Bar 4
                st("bass", i3, "8", "p", high=True), st("bass", i2, "8", "", high=True), st("bass", i1, "q", "", high=True), st("bass", 0, "h", "~"),
            ],
        })

    return out


def build_distinct_overlay_replacements() -> list[dict]:
    """Builds fresh, articulation-rich overlay phrases to replace duplicates and expand overlay variety."""
    combos = [
        ("minorPentatonic", "dorian", "funk", "裏拍スタート・ペンタ＋ドリアン6度",
         "裏拍から入り、マイナーペンタにドリアン{d:9}をハンマリングで絡める都会的ハイブリッドです。",
         [0, 3, 5, 9, 7, 10, 12]),
        ("minorPentatonic", "majorPentatonic", "blues", "♭3→3 クォーター＆スライド融合",
         "マイナーペンタの{d:3}からメジャーの{d:4}・{d:9}へスライドする甘辛ブルース融合です。",
         [0, 3, 4, 7, 9, 10, 12]),
        ("minorPentatonic", "mixolydian", "rnb", "7thコード感・休符＆3度/13th差し込み",
         "休符を挟んで{d:4}と{d:9}を強調することで、ペンタ一発にドミナント7thの輪郭を加えます。",
         [0, 4, 7, 9, 10, 7, 3, 0]),
        ("minorPentatonic", "blues", "blues", "半音ベンド＆ブルーノート下降",
         "{d:5}から{d:6}への半音ニュアンスと休符を活かした実戦ブルース・ハイブリッドです。",
         [0, 3, 5, 6, 5, 3, 0]),
        ("minorPentatonic", "naturalMinor", "rock", "9th＆♭6 歌うレガート拡張",
         "ペンタに{d:2}と{d:8}をレガートで添えて哀愁を際立たせるロック／バラード向けフレーズです。",
         [0, 2, 3, 7, 8, 7, 3, 0]),
        ("majorPentatonic", "mixolydian", "funk", "裏拍♭7差し込み・ファンキー7th",
         "明るいメジャーペンタの合間に{d:10}を裏拍で差し込むファンキーなドミナント展開です。",
         [0, 2, 4, 9, 10, 9, 7, 0]),
        ("majorPentatonic", "lydian", "fusion", "♯4スライド浮遊・リディアン拡張",
         "メジャーペンタから{d:6:♯4}へスライドして伸ばす、透明感のあるフュージョン・ハイブリッドです。",
         [0, 2, 4, 6, 7, 9, 12]),
        ("majorPentatonic", "major", "cityPop", "長7度レガート・シティポップ着地",
         "メジャーペンタに{d:11}を優しく差し込んでmaj7の艶を引き出す都会的フレーズです。",
         [0, 4, 7, 9, 11, 12]),
        ("blues", "dorian", "fusion", "ブルーノート＋6度 休符ポケット",
         "休符を挟みながら{d:6}と{d:9}を対比させる、大人のジャズブルース表現です。",
         [0, 3, 6, 7, 9, 10, 7, 0]),
        ("blues", "mixolydian", "blues", "3度↔♭3度＆ブルーノート解決",
         "長3度{d:4}の明るさとブルーノート{d:6}の渋さを1フレーズに凝縮しました。",
         [0, 3, 4, 6, 7, 10, 4, 0]),
        ("dorian", "mixolydian", "funk", "ゴースト入り・3度切替ファンク",
         "ゴーストノートを挟んで{d:3}→{d:4}へ切り替える、キレのあるファンク・ハイブリッドです。",
         [0, 3, 4, 7, 9, 10, 12]),
        ("dorian", "melodicMinor", "jazz", "長7度経過・コンテンポラリージャズ",
         "ドリアンの{d:10}に{d:11}を経過音で添えて現代ジャズの浮遊感を作ります。",
         [0, 3, 5, 9, 10, 11, 12]),
        ("mixolydian", "altered", "jazz", "イン→アウト V7解決（2小節）",
         "1小節目ミクソリディアンで安定させ、2小節目で{d:1:♭9}・{d:8:♯5}のオルタードから解決します。",
         [0, 4, 7, 10, 8, 6, 3, 1, 0]),
        ("mixolydian", "combDim", "fusion", "13th＆♭9 スライド・ドミナント",
         "ミクソリディアンの{d:9}にコンディミの{d:1:♭9}・{d:6:♯11}をスライドで混ぜる上級ラインです。",
         [0, 1, 4, 6, 9, 10, 12]),
        ("mixolydian", "wholeTone", "jazz", "全音浮遊アウト・ターンアラウンド",
         "7thラインの後半で{d:6:♯4}・{d:8:♯5}の全音浮遊へ切り替えるおしゃれなアウト表現です。",
         [0, 4, 6, 8, 10, 12]),
        ("mixolydian", "hmp5Below", "fusion", "♭9＆♭13 マイナー解決V7",
         "ドミナントからマイナーへ解決する直前に{d:8:♭13}と{d:1:♭9}をレガートで響かせます。",
         [0, 4, 7, 8, 7, 4, 1, 0]),
    ]

    out: list[dict] = []
    for idx, (pri, sec, genre, title, tip, semis) in enumerate(combos, start=1):
        for inst, tag in (("guitar", "重ね技・実戦フレーズ"), ("bass", "重ね技・ベース実戦")):
            gs, go = (G_MID if inst == "guitar" else B_MID)[semis[0]]
            steps: list[dict] = [rest("8")]
            for s_i, semi in enumerate(semis):
                is_last = (s_i == len(semis) - 1)
                if s_i == 1:
                    steps.append(st(inst, semi, "8", "h"))
                elif s_i == 2:
                    steps.append(ghost(inst, gs, go, "16"))
                    steps.append(st(inst, semi, "16", "/"))
                elif is_last:
                    steps.append(st(inst, semi, "q", "~"))
                else:
                    steps.append(st(inst, semi, "8", "p" if s_i == len(semis) - 2 else ""))
            out.append({
                "id": f"pro-ov-{inst[0]}-{idx:02d}",
                "instrument": inst,
                "primaryScale": pri,
                "overlayScale": sec,
                "artistStyle": tag,
                "genre": genre,
                "difficulty": 3,
                "title": title,
                "tipTemplate": tip,
                "groove": "8",
                "bars": 2 if len(steps) > 8 else 1,
                "steps": steps,
                "sourceTag": "重ね技実戦",
            })
    return out


def validate_all(records: list[dict], label: str) -> None:
    # 1. Unique IDs
    ids = [r["id"] for r in records]
    assert len(ids) == len(set(ids)), f"Duplicate IDs in {label}!"

    # 2. Unique note signatures
    sigs = [note_signature(r) for r in records]
    if len(sigs) != len(set(sigs)):
        seen = set()
        dups = []
        for r, s in zip(records, sigs):
            if s in seen:
                dups.append(r["id"])
            seen.add(s)
        raise AssertionError(f"Duplicate note sequences in {label}: {dups[:10]}")

    # 3. Valid frets 0..22 across all 12 keys and valid {d:...} templates
    token_re = re.compile(r"\{[^}]+\}")
    valid_tok_re = re.compile(r"^\{d:\d+(:[^}]+)?\}$")
    for r in records:
        assert r["steps"], f"Empty steps in {r['id']}"
        for m in token_re.findall(r["tipTemplate"]):
            assert valid_tok_re.match(m), f"Invalid template token {m} in {r['id']}"
        max_s = 6 if r["instrument"] == "guitar" else 4
        offsets = []
        for step in r["steps"]:
            for n in step["n"]:
                assert 1 <= n["s"] <= max_s, f"Invalid string {n['s']} in {r['id']}"
                offsets.append(n["o"])
        if offsets:
            min_o, max_o = min(offsets), max(offsets)
            for root_pc in range(12):
                base_anchor = (root_pc - 4 + 12) % 12
                anchor = base_anchor + 12 if (base_anchor + min_o < 0) else base_anchor
                if anchor + max_o > 22 and (anchor - 12 + min_o) >= 0:
                    anchor -= 12
                assert 0 <= anchor + min_o and anchor + max_o <= 22, (
                    f"Fret out of 0..22 for {r['id']} in key {root_pc}: {anchor+min_o}..{anchor+max_o}"
                )


def main() -> None:
    single_path = RES_DIR / "licks_single.json"
    overlay_path = RES_DIR / "licks_overlay.json"

    existing_single: list[dict] = json.loads(single_path.read_text(encoding="utf-8"))
    existing_overlay: list[dict] = json.loads(overlay_path.read_text(encoding="utf-8"))

    # Remove previous pro-* entries for clean idempotency
    base_single = [r for r in existing_single if not r["id"].startswith("pro-")]
    base_overlay = [r for r in existing_overlay if not r["id"].startswith("pro-")]

    # Deduplicate any exact note-sequence overlaps in existing base lists
    def dedupe(records: list[dict]) -> tuple[list[dict], int]:
        seen: set[str] = set()
        kept: list[dict] = []
        removed = 0
        for r in records:
            sig = note_signature(r)
            if sig in seen:
                removed += 1
                continue
            seen.add(sig)
            kept.append(r)
        return kept, removed

    clean_single, rem_s = dedupe(base_single)
    clean_overlay, rem_o = dedupe(base_overlay)

    # Generate new pro phrases
    pro_guitar = build_pro_guitar_phrases()
    pro_bass = build_pro_bass_phrases()
    pro_overlay = build_distinct_overlay_replacements()

    # Merge & ensure zero duplicates against existing
    all_single, _ = dedupe(clean_single + pro_guitar + pro_bass)
    all_overlay, _ = dedupe(clean_overlay + pro_overlay)

    new_pro_all = [r for r in (all_single + all_overlay) if r["id"].startswith("pro-")]
    articulated = sum(1 for r in new_pro_all if has_articulation_or_rest(r))
    ratio = articulated / max(1, len(new_pro_all))

    validate_all(all_single, "licks_single.json")
    validate_all(all_overlay, "licks_overlay.json")
    assert ratio >= 0.80, f"Articulation/rest ratio {ratio:.1%} below 80%!"

    single_path.write_text(json.dumps(all_single, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    overlay_path.write_text(json.dumps(all_overlay, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"Removed duplicates -> single: {rem_s}, overlay: {rem_o}")
    print(f"Added pro phrases  -> guitar: {len(pro_guitar)}, bass: {len(pro_bass)}, overlay: {len(pro_overlay)} (total new: {len(new_pro_all)})")
    print(f"Articulation/rest coverage on new pro phrases: {articulated}/{len(new_pro_all)} ({ratio:.1%})")
    print(f"Final DB totals    -> single: {len(all_single)}, overlay: {len(all_overlay)}, GRAND TOTAL: {len(all_single) + len(all_overlay)}")


if __name__ == "__main__":
    main()
