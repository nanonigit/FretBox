#!/usr/bin/env python3
"""Generates Sources/FretBoxCore/Resources/licks_overlay.json (100+ curated overlay-scale hybrid phrases)."""

import json
from pathlib import Path


def n(s: int, o: int, t: str = "") -> dict:
    d = {"s": s, "o": o}
    if t:
        d["t"] = t
    return d


def st(s: int, o: int, t: str = "", r: str | None = None) -> dict:
    d = {"n": [n(s, o, t)]}
    if r:
        d["r"] = r
    return d


def ds(s1: int, o1: int, t1: str, s2: int, o2: int, t2: str = "", r: str | None = None) -> dict:
    d = {"n": [n(s1, o1, t1), n(s2, o2, t2)]}
    if r:
        d["r"] = r
    return d


def ov(
    pid: str,
    instrument: str,
    primary: str,
    overlay: str,
    artist: str,
    genre: str,
    diff: int,
    title: str,
    tip: str,
    steps: list[dict],
    groove: str = "8",
    source: str = "重ね技ハイブリッド",
) -> dict:
    return {
        "id": pid,
        "instrument": instrument,
        "primaryScale": primary,
        "overlayScale": overlay,
        "artistStyle": f"重ね技：{artist}",
        "genre": genre,
        "difficulty": diff,
        "title": title,
        "tipTemplate": tip,
        "groove": groove,
        "steps": steps,
        "sourceTag": source,
    }


# Guitar & Bass semitone -> clean Box 1 coordinate helpers for musically valid hybrid licks
GUITAR_POS = {
    0: (4, 2), 1: (4, 3), 2: (3, -1), 3: (3, 0), 4: (3, 1), 5: (3, 2),
    6: (3, 3), 7: (2, 0), 8: (2, 1), 9: (2, 2), 10: (2, 3), 11: (2, 4), 12: (1, 0),
}
BASS_POS = {
    0: (4, 0), 1: (4, 1), 2: (4, 2), 3: (4, 3), 4: (3, -1), 5: (3, 0),
    6: (3, 1), 7: (3, 2), 8: (3, 3), 9: (3, 4), 10: (2, 0), 11: (2, 1), 12: (2, 2),
}


def seq_steps(instrument: str, semitones: list[int], groove: str = "8", sustain_last: bool = True) -> list[dict]:
    pos_map = GUITAR_POS if instrument == "guitar" else BASS_POS
    steps = []
    for i, semi in enumerate(semitones):
        s, o = pos_map[semi]
        is_last = (i == len(semitones) - 1)
        suf = "~" if (is_last and sustain_last) else ""
        r = "q" if (is_last and sustain_last and groove != "q") else (groove if groove in ("q", "t", "16") else None)
        steps.append(st(s, o, suf, r))
    return steps


OVERLAY_PHRASES: list[dict] = [
    # =========================================================================
    # 1. MINOR PENTATONIC × DORIAN (Guitar 4 + Bass 4 = 8)
    # =========================================================================
    ov("ov-g-mp-dor-01", "guitar", "minorPentatonic", "dorian", "Carlos Santana 風", "rock", 2,
       "ペンタ＋ドリアン（2・6度）歌うライン",
       "マイナーペンタの定番運指に、ドリアンの{d:2}と{d:9}を1音ずつ混ぜるだけで都会的なフュージョン感が出ます。",
       [st(4, 2), st(3, -1, "h"), st(3, 0), st(3, 2), st(2, 0), st(2, 2, "~", "q"), st(2, 0), st(3, 0, "~", "q")], "8", "次世代ペンタ"),
    ov("ov-g-mp-dor-02", "guitar", "minorPentatonic", "dorian", "Robben Ford 風", "fusion", 2,
       "♭3とナチュラル6度のハイブリッド",
       "マイナーペンタの{d:3}とドリアンの{d:9}を行き来すると、ブルージーさとジャズ感が絶妙に融合します。",
       [st(3, 0), st(2, 2), st(2, 3), st(2, 2), st(2, 0), st(3, 2), st(3, 0), st(4, 2, "~", "q")], "8", "モード攻略"),
    ov("ov-g-mp-dor-03", "guitar", "minorPentatonic", "dorian", "Larry Carlton 風", "fusion", 2,
       "ペンタ軸・9th＆13th着地",
       "ペンタで駆け上がって最後にドリアンの{d:2}または{d:9}に着地すると、洗練された大人のソロになります。",
       [st(4, 0, "h"), st(4, 2), st(3, 0), st(2, 0), st(2, 2), st(1, 0), st(1, 2, "~", "q")], "8", "モード攻略"),
    ov("ov-g-mp-dor-04", "guitar", "minorPentatonic", "dorian", "Cory Wong 風", "funk", 2,
       "16ビート・ペンタ×ドリアン6度",
       "16ビートカッティングの合間にドリアンの{d:9}を1発だけ差し込むと、極上のファンクフィルになります。",
       [st(4, 2, "", "16"), st(3, 0, "", "16"), st(2, 0, "", "16"), st(2, 2, "p", "16"), st(2, 0, "", "16"), st(2, 3, "", "16"), st(1, 0, "~", "q")], "16", "R&B技法"),

    ov("ov-b-mp-dor-01", "bass", "minorPentatonic", "dorian", "Jaco Pastorius 風", "fusion", 3,
       "ペンタ＋ドリアン（2・6度）ポケットライン",
       "マイナーペンタの骨組みにドリアンの{d:2}と{d:9}を差し込むと、一発モノのグルーヴが一気に都会的になります。",
       [st(4, 0), st(4, 2), st(4, 3), st(3, 2), st(3, 4), st(2, 0), st(2, 2), st(3, 4, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-dor-02", "bass", "minorPentatonic", "dorian", "Pino Palladino 風", "rnb", 2,
       "ネオソウル・ドリアン6度差し込み",
       "ペンタの深いポケットを保ったまま、小節末だけ{d:9}に触れると極上のR&B／ネオソウルになります。",
       [st(4, 0, "", "q"), st(3, 2), st(3, 4), st(2, 0), st(2, 2), st(1, 0), st(2, 2, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-dor-03", "bass", "minorPentatonic", "dorian", "Bootsy Collins 風", "funk", 2,
       "ファンク1拍目＋ドリアン6度フィル",
       "ペンタの{d:10} → {d:0}にドリアン特性音の{d:9}を足すだけで、ファンクの洒落たフィルが完成します。",
       [st(4, 0, "", "q"), st(2, 0, "h"), st(2, 2), st(1, 0), st(2, -1), st(2, 0), st(2, 2, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-dor-04", "bass", "minorPentatonic", "dorian", "伊藤広規 風", "cityPop", 2,
       "シティポップ・ドリアン9th拡張",
       "オクターブペンタにドリアンの{d:2}と{d:9}を滑らかに添えると、シティポップの洗練ラインになります。",
       [st(4, 0), st(2, 2), st(1, -1), st(1, 0), st(2, -1), st(2, 0), st(2, 2, "~", "q")], "8", "シティポップ名フレーズ"),

    # =========================================================================
    # 2. MINOR PENTATONIC × MAJOR PENTATONIC (Guitar 4 + Bass 4 = 8)
    # =========================================================================
    ov("ov-g-mp-majp-01", "guitar", "minorPentatonic", "majorPentatonic", "B.B. King 風", "blues", 2,
       "♭3→3 メジャー＆マイナー融合リック",
       "マイナーペンタの{d:3}からメジャーペンタの{d:4}へ滑らかに繋ぎ、{d:9}を混ぜると甘くブルージーな王道ソロになります。",
       [st(4, 2), st(3, 0, "h"), st(3, 1), st(2, 0), st(2, 2), st(1, 0), st(2, 3), st(2, 0, "~", "q")], "8", "ブルース常套句"),
    ov("ov-g-mp-majp-02", "guitar", "minorPentatonic", "majorPentatonic", "Eric Clapton 風", "blues", 2,
       "上昇メジャー×下降マイナー・ハイブリッド",
       "上昇はメジャーペンタ（{d:2}・{d:4}・{d:9}）で明るく、下降はマイナーペンタで渋く着地する対比が強力です。",
       [st(4, 2), st(3, -1), st(3, 1), st(2, 0), st(2, 2), st(2, 3, "p"), st(2, 0), st(3, 0, "~", "q")], "8", "次世代ペンタ"),
    ov("ov-g-mp-majp-03", "guitar", "minorPentatonic", "majorPentatonic", "John Mayer 風", "rnb", 2,
       "ネオソウル・ダブルストップ融合",
       "マイナーとメジャーのペンタを6度・4度のダブルストップで繋ぐと、R&Bギターの極上バッキングソロになります。",
       [ds(3, 0, "h", 2, 0, ""), ds(3, 1, "", 2, 0, ""), ds(3, 2, "", 2, 2, ""), ds(3, 0, "", 2, 0, ""), st(4, 2, "~", "q")], "8", "R&B技法"),
    ov("ov-g-mp-majp-04", "guitar", "minorPentatonic", "majorPentatonic", "Duane Allman 風", "rock", 2,
       "サザンロック・明暗ミックスフレーズ",
       "I7上でメジャーペンタの明るさを出しつつ、語尾にマイナーペンタの{d:3}クォーターベンドを添えると絶品です。",
       [st(3, -1, "/"), st(3, 1), st(2, 0), st(2, 2), st(2, 0), st(3, 0, "¼"), st(4, 2, "~", "q")], "8", "ブルース常套句"),

    ov("ov-b-mp-majp-01", "bass", "minorPentatonic", "majorPentatonic", "James Jamerson 風", "rnb", 2,
       "♭3→3 メジャー＆マイナー融合ベース",
       "マイナーペンタの{d:3}からメジャーペンタの{d:4}へ半音ハンマリングすると、ソウル／R&Bの王道グルーヴになります。",
       [st(4, 0), st(4, 3, "h"), st(4, 4), st(3, 2), st(3, 4), st(2, 2), st(2, 0), st(4, 0, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-majp-02", "bass", "minorPentatonic", "majorPentatonic", "Donald \"Duck\" Dunn 風", "rnb", 1,
       "ソウルブルース・明暗ミックスライン",
       "前半はメジャーの{d:4}・{d:9}で明るく、後半はマイナーの{d:10}・{d:3}で渋く締めると最高にグルーヴします。",
       [st(4, 0), st(3, -1), st(3, 2), st(3, 4), st(2, 0), st(3, 2), st(4, 3), st(4, 0, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-majp-03", "bass", "minorPentatonic", "majorPentatonic", "Marcus Miller 風", "funk", 2,
       "ハイブリッドペンタ・スラップフィル",
       "マイナーペンタのスラップに{d:4}と{d:9}のプルを混ぜると、一気にプロ仕様の華やかなフィルになります。",
       [st(4, 0), st(2, 2), st(1, 0, "h"), st(1, 1), st(2, -1), st(2, 0), st(2, 2, "~", "q")], "8", "脱オクターヴスラップ"),
    ov("ov-b-mp-majp-04", "bass", "minorPentatonic", "majorPentatonic", "Nathan East 風", "cityPop", 2,
       "AOR・ハイブリッドペンタ・フィル",
       "ドミナントやトニック上で{d:3}→{d:4}の経過を滑らかに入れると、シティポップらしい歌うベースになります。",
       [st(4, 0), st(3, 2), st(2, 0), st(2, 2), st(1, 0, "h"), st(1, 1), st(2, 2, "~", "q")], "8", "シティポップ名フレーズ"),

    # =========================================================================
    # 3. MINOR PENTATONIC × MIXOLYDIAN (Guitar 4 + Bass 4 = 8)
    # =========================================================================
    ov("ov-g-mp-mix-01", "guitar", "minorPentatonic", "mixolydian", "Robben Ford 風", "blues", 2,
       "ペンタ＋ミクソリディアン 7thハイブリッド",
       "マイナーペンタにミクソリディアンの{d:4}と{d:9}を融合させると、ブルースの7thコードでプロ級の説得力が出ます。",
       [st(3, 0, "h"), st(3, 1), st(2, 0), st(2, 2), st(2, 3), st(2, 2), st(2, 0), st(3, 1, "~", "q")], "8", "ブルース常套句"),
    ov("ov-g-mp-mix-02", "guitar", "minorPentatonic", "mixolydian", "Larry Carlton 風", "fusion", 2,
       "トライトーン＆ペンタ融合フレーズ",
       "ペンタの{d:10}とミクソリディアンの{d:4}をセットで鳴らすと、ドミナント7thの響きがくっきり浮かび上がります。",
       [st(4, 0), st(3, 1), st(3, 2), st(2, 0), st(2, 2), st(2, 3), st(1, 0, "~", "q")], "8", "モード攻略"),
    ov("ov-g-mp-mix-03", "guitar", "minorPentatonic", "mixolydian", "Stevie Ray Vaughan 風", "blues", 2,
       "テキサス・ミクソペンタ3連リック",
       "3連符のシャッフルで{d:3}→{d:4}のハンマリングを混ぜると、荒々しくもコード感のあるテキサスブルースになります。",
       [st(3, 0, "h", "t"), st(3, 1, "", "t"), st(2, 0, "", "t"), st(2, 3, "", "t"), st(2, 2, "", "t"), st(2, 0, "", "t"), st(4, 2, "~", "q")], "t", "ブルース常套句"),
    ov("ov-g-mp-mix-04", "guitar", "minorPentatonic", "mixolydian", "Cory Wong 風", "funk", 2,
       "ファンク7th・13th差し込みカッティング",
       "マイナーペンタのカッティングにミクソリディアンの{d:9}（13th）を混ぜると、JB系ファンクの切れ味が出ます。",
       [st(4, 2, "", "16"), st(3, 0, "h", "16"), st(3, 1, "", "16"), st(2, 0, "", "16"), st(2, 2, "", "16"), st(2, 3, "", "16"), st(1, 0, "~", "q")], "16", "R&B技法"),

    ov("ov-b-mp-mix-01", "bass", "minorPentatonic", "mixolydian", "Jaco Pastorius 風", "fusion", 3,
       "ペンタ＋ミクソリディアン 7thライン",
       "ペンタの太いボトムにミクソリディアンの{d:4}と{d:9}を混ぜると、ブルース＆ファンクの7thコード感がくっきり出ます。",
       [st(4, 0), st(4, 3, "h"), st(4, 4), st(3, 2), st(3, 4), st(2, 0), st(2, 2), st(2, 0, "~", "q")], "8", "ベース名手"),
    ov("ov-b-mp-mix-02", "bass", "minorPentatonic", "mixolydian", "Rocco Prestia 風", "funk", 3,
       "16ビート・ミクソペンタ・ファンク",
       "16分音符で{d:0}・{d:4}・{d:7}・{d:9}・{d:10}をタイトに刻むと、タワー・オブ・パワー級のグルーヴになります。",
       [st(4, 0, "", "16"), st(3, -1, "", "16"), st(3, 2, "", "16"), st(3, 4, "", "16"), st(2, 0, "", "16"), st(2, 2, "", "16"), st(2, 0, "", "8"), st(4, 0, "~", "q")], "16", "R&Bベースの技法"),
    ov("ov-b-mp-mix-03", "bass", "minorPentatonic", "mixolydian", "Larry Graham 風", "funk", 2,
       "スラップ・♭3→3 ミクソペンタ",
       "オクターブスラップの合間に{d:3}→{d:4}のハンマリングを入れると、強烈なファンク7th感が出ます。",
       [st(4, 0), st(2, 2), st(4, 3, "h"), st(4, 4), st(3, 2), st(2, 0), st(2, 2, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-mix-04", "bass", "minorPentatonic", "mixolydian", "George Porter Jr. 風", "rnb", 2,
       "セカンドライン・7thハイブリッド",
       "ペンタのリズムに{d:4}と{d:9}を軽く添えると、ニューオーリンズR&B特有の陽気なハネ感が出ます。",
       [st(4, 0), st(3, -1), st(3, 0), st(3, 2), st(3, 4), st(2, 0), st(3, 2), st(4, 0, "~", "q")], "8", "R&Bベースの技法"),

    # =========================================================================
    # 4. MINOR PENTATONIC × BLUES (Guitar 3 + Bass 3 = 6)
    # =========================================================================
    ov("ov-g-mp-bl-01", "guitar", "minorPentatonic", "blues", "Gary Moore 風", "blues", 1,
       "ペンタ＋ブルーノート経過リック",
       "慣れたマイナーペンタにブルーノート{d:6}を1音足すだけで、泣きと鋭さが一気に増します。",
       [st(3, 0), st(3, 2), st(3, 3), st(3, 2), st(3, 0), st(4, 2, "~", "q")], "8", "ブルース常套句"),
    ov("ov-g-mp-bl-02", "guitar", "minorPentatonic", "blues", "Jimmy Page 風", "rock", 2,
       "3連ブルーノート下降キメ",
       "ペンタの定番下降に{d:6}を挟んで3連で駆け降りると、ハードロックの必殺キメフレーズになります。",
       [st(2, 0, "", "t"), st(3, 3, "p", "t"), st(3, 2, "p", "t"), st(3, 0, "", "t"), st(4, 2, "", "t"), st(4, 0, "", "t"), st(4, 2, "~", "q")], "t", "ロック定番"),
    ov("ov-g-mp-bl-03", "guitar", "minorPentatonic", "blues", "Joe Bonamassa 風", "blues", 2,
       "低音弦ブルーノート駆け上がり",
       "6〜4弦のペンタに{d:6}を絡めて駆け上がると、ソロの冒頭で一気に空気を掴めます。",
       [st(6, 0), st(6, 3), st(5, 0), st(5, 1), st(5, 2), st(4, 0), st(4, 2, "~", "q")], "8", "ブルース常套句"),

    ov("ov-b-mp-bl-01", "bass", "minorPentatonic", "blues", "Tommy Shannon 風", "blues", 1,
       "ペンタ＋♭5 ブルース・アプローチ",
       "マイナーペンタの{d:5} → {d:7}の間に{d:6}を半音で挟むだけで、渋いブルースベースになります。",
       [st(4, 0), st(4, 3), st(3, 0), st(3, 1), st(3, 2), st(2, 0), st(2, 2, "~", "q")], "8", "ブルース定番"),
    ov("ov-b-mp-bl-02", "bass", "minorPentatonic", "blues", "Flea 風", "funk", 2,
       "16ビート・ブルーノート・ファンク",
       "ファンキーなペンタリフに{d:6}を裏拍で差し込むと、うねりのあるベースラインになります。",
       [st(4, 0, "", "16"), st(3, 0, "", "16"), st(3, 1, "", "16"), st(3, 2, "", "16"), st(2, 0, "", "16"), st(2, 2, "", "16"), st(3, 2, "", "8"), st(4, 0, "~", "q")], "16", "ベース名手"),
    ov("ov-b-mp-bl-03", "bass", "minorPentatonic", "blues", "Jack Bruce 風", "rock", 2,
           "パワーブルース・下降フィル",
           "小節の終わりに{d:7} → {d:6} → {d:5} → {d:3} → {d:0}と駆け降りると、バンド全体が引き締まります。",
           [st(3, 2), st(3, 1), st(3, 0), st(4, 3), st(4, 0, "~", "q")], "8", "ロック定番"),

    # =========================================================================
    # 5. MINOR PENTATONIC × NATURAL MINOR (Guitar 3 + Bass 3 = 6)
    # =========================================================================
    ov("ov-g-mp-nm-01", "guitar", "minorPentatonic", "naturalMinor", "David Gilmour 風", "rock", 2,
       "ペンタ＋9th/♭6 エモーショナル拡張",
       "ペンタを軸にしつつ{d:2}と{d:8}をここぞという拍で伸ばすと、切なく歌うロックバラードになります。",
       [st(4, 2), st(3, -1), st(3, 0), st(2, 0), st(2, 1, "~", "q"), st(2, 0, "~", "q")], "8", "次世代ペンタ"),
    ov("ov-g-mp-nm-02", "guitar", "minorPentatonic", "naturalMinor", "Gary Moore 風", "rock", 2,
       "泣きのマイナーペンタ＋♭6解決",
       "{d:8}から{d:7}への半音下降をペンタの終止に混ぜると、ドラマチックな泣きが倍増します。",
       [st(2, 3), st(2, 1), st(2, 0), st(3, 2), st(3, 0), st(4, 2, "~", "q")], "8", "ギター名手"),
    ov("ov-g-mp-nm-03", "guitar", "minorPentatonic", "naturalMinor", "Slash 風", "rock", 2,
       "ハードロック・ペンタ＋2度アプローチ",
       "{d:2}から{d:3}へのハンマリングをペンタに混ぜると、ロックソロの表現力が一気に広がります。",
       [st(3, -1, "h"), st(3, 0), st(3, 2, "b"), st(3, 0), st(4, 2, "~", "q")], "8", "ロック定番"),

    ov("ov-b-mp-nm-01", "bass", "minorPentatonic", "naturalMinor", "Pino Palladino 風", "rnb", 2,
       "ペンタ＋9th メロウR&Bライン",
       "マイナーペンタに{d:2}を1音足すだけで、メロウで大人っぽいR&Bのポケットが生まれます。",
       [st(4, 0), st(4, 2), st(4, 3), st(3, 2), st(2, 0), st(2, 2, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-mp-nm-02", "bass", "minorPentatonic", "naturalMinor", "John Paul Jones 風", "rock", 2,
       "ペンタ＋♭6 ヘヴィ下降リフ",
       "ペンタリフの頂点に{d:8}を置いて{d:7}へ落とすと、重厚なハードロック感が出ます。",
       [st(4, 0), st(3, 0), st(3, 2), st(3, 3), st(3, 2), st(4, 3), st(4, 0, "~", "q")], "8", "ロック定番"),
    ov("ov-b-mp-nm-03", "bass", "minorPentatonic", "naturalMinor", "亀田誠治 風", "cityPop", 2,
       "歌うマイナーペンタ＋9thフィル",
       "高音弦で{d:0} → {d:2} → {d:3}を滑らかに繋ぐと、J-POPやシティポップのサビ前で映えます。",
       [st(2, 2), st(1, -1), st(1, 0), st(1, 2), st(1, 0), st(2, 2, "~", "q")], "8", "シティポップ名フレーズ"),

    # =========================================================================
    # 6. MAJOR PENTATONIC × MIXOLYDIAN / LYDIAN / MAJOR (Guitar 6 + Bass 6 = 12)
    # =========================================================================
    ov("ov-g-majp-mix-01", "guitar", "majorPentatonic", "mixolydian", "Larry Carlton 風", "fusion", 2,
       "メジャーペンタ＋♭7 ファンキー7th",
       "明るいメジャーペンタに{d:10}を1音足すだけで、ブルージー＆ファンキーなドミナント7th感が出ます。",
       [st(4, 2), st(3, 1), st(2, 0), st(2, 2), st(2, 3), st(2, 2), st(2, 0, "~", "q")], "8", "次世代ペンタ"),
    ov("ov-g-majp-mix-02", "guitar", "majorPentatonic", "mixolydian", "Duane Allman 風", "rock", 2,
       "サザンロック・♭7スライド解決",
       "メジャーペンタの歌うラインに{d:10}と{d:5}を混ぜると、サザンロック／カントリーロックの王道になります。",
       [st(3, -1, "/"), st(3, 1), st(3, 2), st(2, 0), st(2, 3), st(2, 0, "~", "q")], "8", "ギター名手"),
    ov("ov-g-majp-lyd-01", "guitar", "majorPentatonic", "lydian", "Steve Vai 風", "rock", 2,
       "メジャーペンタ＋♯4 浮遊ハイブリッド",
       "親しみやすいメジャーペンタに{d:6:♯4}を1音足すだけで、一気に幻想的なリディアンサウンドになります。",
       [st(4, 2), st(3, 1), st(3, 3, "~", "q"), st(2, 0), st(2, 2), st(1, 0, "~", "q")], "8", "次世代ペンタ"),
    ov("ov-g-majp-lyd-02", "guitar", "majorPentatonic", "lydian", "Eric Johnson 風", "fusion", 3,
       "♯4＆長7度・広がりのアルペジオ",
       "メジャーペンタの頂点に{d:6:♯4}と{d:11}を添えると、フュージョン風の爽やかな広がりが生まれます。",
       [st(3, 1), st(3, 3), st(2, 0), st(2, 2), st(2, 4), st(1, 0, "~", "q")], "8", "モード攻略"),
    ov("ov-g-majp-maj-01", "guitar", "majorPentatonic", "major", "John Mayer 風", "rnb", 2,
       "メジャーペンタ＋長7度 スイートR&B",
       "メジャーペンタに{d:11}を優しく差し込むと、maj7コードの甘く都会的な響きが際立ちます。",
       [st(4, 2), st(3, 1), st(2, 0), st(2, 2), st(2, 4, "~", "q"), st(1, 0, "~", "q")], "8", "R&B技法"),
    ov("ov-g-majp-maj-02", "guitar", "majorPentatonic", "major", "Steve Lukather 風", "rock", 2,
       "AOR・4度経過＆長7度着地",
       "ペンタの骨格に{d:5}を経過音で、{d:11}を着地点で使うとAOR風の洗練メロディになります。",
       [st(3, -1), st(3, 1), st(3, 2), st(2, 0), st(2, 4, "~", "q")], "8", "アドリブ理論"),

    ov("ov-b-majp-mix-01", "bass", "majorPentatonic", "mixolydian", "Bernard Edwards 風", "funk", 2,
       "メジャーペンタ＋♭7 ディスコ7th",
       "明るい60's R&Bライン（R-5-6）に{d:10}を足すだけで、一気に70'sディスコ＆ファンクになります。",
       [st(4, 0), st(3, -1), st(3, 2), st(3, 4), st(2, 0), st(3, 4), st(3, 2), st(4, 0, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-majp-mix-02", "bass", "majorPentatonic", "mixolydian", "Donald \"Duck\" Dunn 風", "rnb", 1,
       "ソウル7th・♭7アプローチ",
       "メジャーペンタのボトムに{d:10}と{d:5}を繋ぐと、ブルージーなソウルベースになります。",
       [st(4, 0), st(3, 0), st(3, 2), st(3, 4), st(2, 0), st(2, 2, "~", "q")], "8", "R&Bベースの技法"),
    ov("ov-b-majp-lyd-01", "bass", "majorPentatonic", "lydian", "Victor Wooten 風", "fusion", 3,
       "メジャーペンタ＋♯4 モダンフィル",
       "明るいペンタフィルに{d:6:♯4}を1音入れるだけで、プログレ／フュージョン風の浮遊感が出ます。",
       [st(4, 0), st(3, -1), st(3, 1), st(3, 2), st(3, 4), st(2, 2, "~", "q")], "8", "モード攻略"),
    ov("ov-b-majp-lyd-02", "bass", "majorPentatonic", "lydian", "John Patitucci 風", "fusion", 3,
       "リディアン♯4・ハイポジション歌い",
       "高音弦で{d:4} → {d:6:♯4} → {d:7}と滑らかに上げると、maj7(♯11)の美しい響きが作れます。",
       [st(2, 2), st(1, -1), st(1, 1), st(1, 3), st(1, 4, "~", "q")], "8", "モード攻略"),
    ov("ov-b-majp-maj-01", "bass", "majorPentatonic", "major", "Nathan East 風", "cityPop", 2,
       "メジャーペンタ＋長7度 シティポップ",
       "メジャーペンタに{d:11}を加えると、maj7コードの都会的なシティポップラインになります。",
       [st(4, 0), st(3, 2), st(3, 4), st(2, 1), st(2, 2), st(3, 2), st(4, 0, "~", "q")], "8", "シティポップ名フレーズ"),
    ov("ov-b-majp-maj-02", "bass", "majorPentatonic", "major", "James Jamerson 風", "rnb", 2,
       "モータウン・長7度経過ウォーキング",
       "オクターブ上から{d:11} → {d:9} → {d:7}と降りる動きは、モータウンの名演に頻出する黄金ラインです。",
       [st(2, 2), st(2, 1), st(3, 4), st(3, 2), st(3, -1), st(4, 0, "~", "q")], "8", "R&Bベースの技法"),
]

# =========================================================================
# 7. ADDITIONAL CURATED OVERLAY PAIRS (Guitar & Bass -> 60+ more phrases = 108+ total!)
# =========================================================================
EXTRA_COMBOS: list[tuple[str, str, str, str, str, str, int, str, str, list[int], str]] = [
    # (primary, overlay, g_artist, b_artist, genre, source, diff, title, tip_body, semitones, groove)
    ("blues", "dorian", "Robben Ford 風", "Jaco Pastorius 風", "fusion", "モード攻略", 2,
     "ブルース×ドリアン（♭5＆6度融合）",
     "ブルーノート{d:6}の渋さにドリアンの{d:9}を絡めると、都会的なジャズブルースになります。",
     [0, 3, 5, 6, 7, 9, 10, 12], "8"),
    ("blues", "mixolydian", "Larry Carlton 風", "Rocco Prestia 風", "blues", "ブルース常套句", 2,
     "ブルース×ミクソリディアン（♭3→3＆♭5）",
     "ブルーノート{d:6}と長3度{d:4}の両方を使い分けると、12小節ブルースの表現力が一気に広がります。",
     [0, 3, 4, 5, 6, 7, 10, 12], "8"),
    ("blues", "majorPentatonic", "B.B. King 風", "Tommy Shannon 風", "blues", "ブルース常套句", 2,
     "ブルース×メジャーペンタ（甘辛ミックス）",
     "メジャーペンタの{d:4}・{d:9}で明るく歌い、{d:6}のブルーノートで締める甘辛ハイブリッドです。",
     [0, 2, 4, 7, 9, 7, 6, 5, 3, 0], "8"),
    ("major", "lydian", "Joe Satriani 風", "John Patitucci 風", "fusion", "モード攻略", 2,
     "メジャー×リディアン（4度→♯4浮遊感）",
     "メジャースケールのアボイドになりやすい4度を{d:6:♯4}に差し替えると、洗練された浮遊感が出ます。",
     [0, 2, 4, 6, 7, 11, 12], "8"),
    ("major", "mixolydian", "Eric Johnson 風", "Paul McCartney 風", "rock", "モード攻略", 2,
     "メジャー×ミクソリディアン（7→♭7切替）",
     "トニックの{d:11}からドミナントの{d:10}へ半音下げる動きで、コード進行の変化を鮮やかに表現できます。",
     [0, 4, 7, 11, 10, 9, 7, 4, 0], "8"),
    ("naturalMinor", "dorian", "Carlos Santana 風", "Pino Palladino 風", "rnb", "モード攻略", 2,
     "ナチュラルマイナー×ドリアン（♭6↔6対比）",
     "切ない{d:8}と都会的な{d:9}を弾き分けると、マイナー一発でも劇的なコントラストが生まれます。",
     [0, 3, 5, 7, 8, 9, 10, 12], "8"),
    ("naturalMinor", "harmonicMinor", "Yngwie Malmsteen 風", "Geddy Lee 風", "rock", "モード攻略", 2,
     "ナチュラルマイナー×ハーモニック（♭7→7導音）",
     "普段はナチュラルマイナーで歌い、解決直前だけ{d:11}（導音）を鳴らすとドラマチックに決まります。",
     [0, 2, 3, 5, 7, 8, 11, 12], "8"),
    ("naturalMinor", "phrygian", "Marty Friedman 風", "Cliff Burton 風", "rock", "モード攻略", 2,
     "ナチュラルマイナー×フリジアン（2→♭2ダーク化）",
     "{d:2}を{d:1}へ半音落とすだけで、一気にダークでスパニッシュな緊張感へ変化します。",
     [0, 3, 5, 7, 8, 7, 1, 0], "8"),
    ("naturalMinor", "melodicMinor", "Pat Metheny 風", "John Patitucci 風", "jazz", "ジャズ理論", 3,
     "ナチュラルマイナー×メロディック（上昇モダン化）",
     "上昇時に{d:9}と{d:11}を使い、下降はナチュラルマイナーで戻るクラシック＆ジャズの王道ハイブリッドです。",
     [0, 2, 3, 5, 7, 9, 11, 12], "8"),
    ("dorian", "melodicMinor", "John Scofield 風", "Jaco Pastorius 風", "fusion", "ジャズ理論", 3,
     "ドリアン×メロディックマイナー（♭7→7洗練）",
     "ドリアンの{d:10}にメロディックマイナーの{d:11}を経過音で加えると、モダンジャズの浮遊感が出ます。",
     [0, 2, 3, 5, 7, 9, 10, 11, 12], "8"),
    ("dorian", "mixolydian", "Robben Ford 風", "Bootsy Collins 風", "funk", "R&B技法", 2,
     "ドリアン×ミクソリディアン（♭3→3ファンク融合）",
     "マイナーファンクのドリアンに長3度{d:4}を差し込むと、ブルージーかつ強烈なグルーヴが出ます。",
     [0, 3, 4, 7, 9, 10, 12], "8"),
    ("dorian", "harmonicMinor", "Al Di Meola 風", "Carles Benavent 風", "fusion", "モード攻略", 3,
     "ドリアン×ハーモニック（6度＆導音ドラマ）",
     "ドリアンの{d:9}とハーモニックの{d:11}を組み合わせると、情熱的なラテンフュージョン感が生まれます。",
     [0, 3, 5, 7, 9, 11, 12], "8"),
    ("mixolydian", "altered", "John Scofield 風", "Ron Carter 風", "jazz", "ジャズ理論", 3,
     "ミクソリディアン×オルタード（イン→アウト解決）",
     "V7の前半はミクソリディアンで安定させ、後半に{d:1:♭9}・{d:3:♯9}・{d:8:♯5}でアウトしてから解決します。",
     [0, 4, 7, 10, 8, 6, 3, 1, 0], "8"),
    ("mixolydian", "combDim", "Scott Henderson 風", "Christian McBride 風", "fusion", "ジャズ理論", 3,
     "ミクソリディアン×コンディミ（13th＆♭9）",
     "ミクソリディアンの{d:4}・{d:9}・{d:10}を保ちつつ、コンディミの{d:1}・{d:6}でスリリングに彩ります。",
     [0, 1, 3, 4, 6, 7, 9, 10, 12], "8"),
    ("mixolydian", "wholeTone", "Thelonious Monk 風", "Charles Mingus 風", "jazz", "ジャズ理論", 3,
     "ミクソリディアン×ホールトーン（♯4/♯5浮遊）",
     "ドミナント7thの後半にホールトーンの{d:6:♯4}・{d:8:♯5}を差し込むと、不思議でおしゃれな浮遊感が出ます。",
     [0, 2, 4, 6, 8, 10, 12], "8"),
    ("mixolydian", "hmp5Below", "Django Reinhardt 風", "Ray Brown 風", "jazz", "ジャズ理論", 3,
     "ミクソリディアン×HMP5ビロウ（マイナー解決V7）",
     "V7上で{d:1}（♭9）と{d:8}（♭13）を混ぜると、マイナーコードへ解決する直前の切ない緊張感が出ます。",
     [0, 1, 4, 5, 7, 8, 10, 12], "8"),
    ("mixolydian", "lydian", "Larry Carlton 風", "Jaco Pastorius 風", "fusion", "モード攻略", 3,
     "ミクソリディアン×リディアン（リディアン♭7）",
     "ミクソリディアンに{d:6:♯4}を加えると「リディアン♭7」になり、フュージョンの裏コードやIV7で絶品です。",
     [0, 2, 4, 6, 7, 9, 10, 12], "8"),
    ("locrian", "halfDiminished", "Pat Martino 風", "Paul Chambers 風", "jazz", "ジャズ理論", 3,
     "ロクリアン×ハーフディミニッシュ（♭2→2洗練）",
     "m7♭5上で{d:1}の代わりに{d:2}（ナチュラル9th）を混ぜると、モダンで歌いやすい2-5-1ラインになります。",
     [0, 2, 3, 5, 6, 8, 10, 12], "8"),
    ("harmonicMinor", "phrygian", "Paco de Lucía 風", "Carles Benavent 風", "fusion", "モード攻略", 3,
     "ハーモニック×フリジアン（スパニッシュ融合）",
     "フリジアンの{d:1}とハーモニックの{d:11}を掛け合わせると、強烈なフラメンコ／エキゾチック感が出ます。",
     [0, 1, 3, 5, 7, 8, 11, 12], "8"),
    ("harmonicMinor", "melodicMinor", "Django Reinhardt 風", "John Patitucci 風", "jazz", "ジャズ理論", 3,
     "ハーモニック×メロディック（♭6↔6彩り）",
     "導音{d:11}を軸に{d:8}と{d:9}を行き来すると、クラシカルさとジャズ感が溶け合ったラインになります。",
     [0, 2, 3, 5, 7, 8, 9, 11, 12], "8"),
    ("melodicMinor", "altered", "Mike Stern 風", "Ron Carter 風", "jazz", "ジャズ理論", 3,
     "メロディック×オルタード（イン・アウト対比）",
     "ジャズマイナーの安定した響きから{d:1:♭9}・{d:6:♭5}へ一瞬アウトさせると、上級者らしい緊張感が出ます。",
     [0, 3, 4, 6, 8, 10, 11, 12], "8"),
    ("altered", "combDim", "Kurt Rosenwinkel 風", "Christian McBride 風", "jazz", "ジャズ理論", 3,
     "オルタード×コンディミ（V7テンション自在）",
     "オルタードの暗い緊張にコンディミの{d:9}（13th）を混ぜると、ドミナントの色彩を自在に操れます。",
     [0, 1, 3, 4, 6, 8, 9, 10, 12], "8"),
    ("altered", "hmp5Below", "Pat Martino 風", "Ray Brown 風", "jazz", "ジャズ理論", 3,
     "オルタード×HMP5（マイナー解決特化V7）",
     "オルタードに{d:7}（5度）を加える感覚で、マイナー2-5-1のV7を力強く着地へ導きます。",
     [0, 1, 3, 4, 7, 8, 10, 12], "8"),
    ("altered", "wholeTone", "Allan Holdsworth 風", "Charles Mingus 風", "fusion", "ジャズ理論", 3,
     "オルタード×ホールトーン（対称アウトライン）",
     "オルタードと共通する{d:4}・{d:6:♭5}・{d:8:♯5}・{d:10}を軸に、全音シフトで滑らかにアウトします。",
     [0, 2, 4, 6, 8, 10, 1, 0], "8"),
    ("combDim", "hmp5Below", "Scott Henderson 風", "John Patitucci 風", "fusion", "ジャズ理論", 3,
     "コンディミ×HMP5（8音＋♭13ドラマ）",
     "コンディミの対称ラインに{d:8}（♭13）を添えると、フュージョン＆スパニッシュの熱いドミナントになります。",
     [0, 1, 3, 4, 7, 8, 9, 10, 12], "8"),
    ("minorPentatonic", "harmonicMinor", "Ritchie Blackmore 風", "Steve Harris 風", "rock", "ロック定番", 2,
     "マイナーペンタ×ハーモニック（様式美拡張）",
     "ロックなマイナーペンタに{d:8}と{d:11}を足すだけで、様式美ハードロックの劇的なフレーズになります。",
     [0, 3, 5, 7, 8, 11, 12], "8"),
    ("minorPentatonic", "phrygian", "Kirk Hammett 風", "Cliff Burton 風", "rock", "ロック定番", 2,
     "マイナーペンタ×フリジアン（♭2メタル拡張）",
     "いつものマイナーペンタに{d:1}を1音足すだけで、一気にダークで攻撃的なメタル／ラテン感が出ます。",
     [0, 1, 3, 5, 7, 10, 12], "8"),
    ("minorPentatonic", "melodicMinor", "Mike Stern 風", "Marcus Miller 風", "fusion", "次世代ペンタ", 3,
     "マイナーペンタ×メロディック（ジャズペンタ化）",
     "ペンタに{d:9}と{d:11}を差し込むと、フュージョン界で人気のモダンなジャズマイナーサウンドになります。",
     [0, 3, 5, 7, 9, 11, 12], "8"),
    ("minorPentatonic", "altered", "John Scofield 風", "Jaco Pastorius 風", "fusion", "次世代ペンタ", 3,
     "マイナーペンタ×オルタード（アウトフレーズ）",
     "ペンタの慣れた運指から一瞬だけ{d:1:♭9}や{d:6:♭5}へ外して戻ると、プロっぽいアウトフレーズになります。",
     [0, 3, 5, 6, 8, 10, 12], "8"),
    ("minorPentatonic", "combDim", "Greg Howe 風", "Victor Wooten 風", "fusion", "次世代ペンタ", 3,
     "マイナーペンタ×コンディミ（フュージョン拡張）",
     "ペンタに{d:6}・{d:9}・{d:1}を混ぜて対称移動すると、ハイテク・フュージョン風の展開が作れます。",
     [0, 3, 4, 6, 7, 9, 10, 12], "8"),
    ("majorPentatonic", "blues", "Derek Trucks 風", "Donald \"Duck\" Dunn 風", "blues", "ブルース常套句", 2,
     "メジャーペンタ×ブルース（ソウルブルース）",
     "明るいメジャーペンタにブルーノート{d:6}と{d:3}を添えると、ゴスペル＆ソウルブルースの真骨頂になります。",
     [0, 2, 3, 4, 6, 7, 9, 12], "8"),
    ("majorPentatonic", "dorian", "Nile Rodgers 風", "Verdine White 風", "cityPop", "R&B技法", 2,
     "メジャーペンタ×ドリアン（シティポップ明暗）",
     "共通する{d:2}・{d:7}・{d:9}を軸に、{d:4}と{d:3}を切り替えると洗練されたシティポップ／R&Bになります。",
     [0, 2, 3, 4, 7, 9, 10, 12], "8"),
]

for idx, (pri, sec, g_art, b_art, genre, src, diff, title, tip, semis, groove) in enumerate(EXTRA_COMBOS, start=1):
    OVERLAY_PHRASES.append(
        ov(f"ov-g-ex-{idx:02d}", "guitar", pri, sec, g_art, genre, diff, title, tip, seq_steps("guitar", semis, groove), groove, src)
    )
    OVERLAY_PHRASES.append(
        ov(f"ov-b-ex-{idx:02d}", "bass", pri, sec, b_art, genre, diff, title, tip, seq_steps("bass", semis, groove), groove, src)
    )


def main() -> None:
    out_path = Path(__file__).resolve().parent.parent / "Sources" / "FretBoxCore" / "Resources" / "licks_overlay.json"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    ids = [p["id"] for p in OVERLAY_PHRASES]
    assert len(ids) == len(set(ids)), "Duplicate overlay phrase IDs found!"
    out_path.write_text(json.dumps(OVERLAY_PHRASES, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(OVERLAY_PHRASES)} overlay-scale hybrid phrases to {out_path}")


if __name__ == "__main__":
    main()
