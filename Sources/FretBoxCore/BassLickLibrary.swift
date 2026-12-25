import Foundation

public enum BassLickLibrary {
    /// Native 4-string bass licks (string 1=G, 2=D, 3=A, 4=E; offset relative to root on 4th string E).
    public static func tips(
        for scale: ScaleType,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode
    ) -> [ScaleTipItem] {
        func tok(_ semitones: Int, fallbackDegree: String? = nil) -> String {
            switch labelMode {
            case .degree:
                return fallbackDegree ?? scale.degreeLabel(forInterval: semitones)
            case .noteName:
                let deg = fallbackDegree ?? scale.degreeLabel(forInterval: semitones)
                let noteName = root.transposed(by: semitones).displayName(preferFlat: preferFlat)
                return "\(deg)（\(noteName)）"
            }
        }

        // Helper: bass string 1..4 maps to guitar string 3..6 for identical G-D-A-E geometry
        func b(_ bassString: Int, _ offset: Int, _ suffix: String = "", rhythm: LickRhythm? = nil) -> LickStep {
            LickStep(bassString + 2, offset, suffix, rhythm: rhythm)
        }

        switch scale {
        case .minorPentatonic:
            return [
                ScaleTipItem(
                    styleName: "Marcus Miller 風",
                    text: "ルート（\(tok(0))）の低音とオクターブ上を行き来しつつ、\(tok(10)) → \(tok(0))のハンマリングを入れると極上スラップ／ファンク感が出ます。",
                    lickTitle: "オクターブ＆♭7ハンマリング・グルーヴ",
                    steps: [b(4, 0), b(2, 2), b(4, 0), b(2, 0, "h"), b(2, 2), b(1, 0), b(2, 2), b(2, 0)]
                ),
                ScaleTipItem(
                    styleName: "Flea 風",
                    text: "16分音符の跳ねるリズムで\(tok(0))・\(tok(10))・\(tok(7))を鋭く刻むと、バンド全体を牽引するドライブ感が生まれます。",
                    lickTitle: "16ビート・ファンキーペンタライン",
                    steps: [b(4, 0), b(4, 0), b(2, 0), b(2, 2), b(3, 2), b(3, 0), b(4, 3), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Pino Palladino 風",
                    text: "音数を詰め込みすぎず、\(tok(0))と\(tok(7))で深いポケットを作りながら小節末に\(tok(3))・\(tok(5))で歌うフィルを入れます。",
                    lickTitle: "ネオソウル・R&Bポケット＆フィル",
                    steps: [b(4, 0, "", rhythm: .quarter), b(3, 2, "", rhythm: .eighth), b(2, 2, "", rhythm: .eighth), b(1, 0, "h", rhythm: .eighth), b(1, 2, "", rhythm: .eighth), b(2, 2, "~", rhythm: .quarter)]
                ),
                ScaleTipItem(
                    styleName: "Joe Dart 風",
                    text: "16ビートの細かいアプローチで\(tok(5)) → \(tok(7)) → \(tok(10)) → \(tok(0))をタイトに駆け上がるとモダンファンクの定番フィルになります。",
                    lickTitle: "16ビート・タイトペンタフィル",
                    steps: [b(3, 0), b(3, 2), b(2, 0), b(2, 2), b(1, 0), b(1, 2), b(1, 0), b(2, 2, "~")]
                )
            ]

        case .majorPentatonic:
            return [
                ScaleTipItem(
                    styleName: "James Jamerson 風",
                    text: "コードの3度（\(tok(4))）と5度（\(tok(7))）を軸に、シンコペーションとスライドで歌うように繋ぐのがモータウン流です。",
                    lickTitle: "モータウン・歌うメジャーライン",
                    steps: [b(4, 0), b(3, -1), b(3, 2), b(2, -1), b(2, 2), b(2, -1), b(3, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Paul McCartney 風",
                    text: "\(tok(0)) → \(tok(4)) → \(tok(7)) → \(tok(9))と高音弦側へ跳躍してメロディのように動くと、楽曲が華やかになります。",
                    lickTitle: "メロディック・6度跳躍ライン",
                    steps: [b(4, 0), b(3, -1), b(3, 2), b(3, 4), b(2, 2), b(3, 4), b(3, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Nathan East 風（シティポップ）",
                    text: "\(tok(2))から\(tok(4))への滑らかなスライドとオクターブを組み合わせると、AOR／シティポップ風の洗練されたラインになります。",
                    lickTitle: "シティポップ・スムースフィル",
                    steps: [b(4, 0), b(2, 2), b(1, -1, "/"), b(1, 1), b(1, -1), b(2, 2), b(3, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Donald \"Duck\" Dunn 風",
                    text: "1拍目の\(tok(0))をしっかり支えつつ、\(tok(7))・\(tok(9))・\(tok(0))のシンプルな動きでソウルフルにうねらせます。",
                    lickTitle: "ソウル／R&B ボトムグルーヴ",
                    steps: [b(4, 0, "", rhythm: .quarter), b(3, 2), b(3, 4), b(2, 2), b(3, 4), b(3, 2), b(4, 0, "~", rhythm: .quarter)]
                )
            ]

        case .blues:
            return [
                ScaleTipItem(
                    styleName: "Tommy Shannon 風",
                    text: "テキサス・シャッフルの王道！3連符の跳ねるノリで\(tok(0)) → \(tok(4)) → \(tok(7)) → \(tok(9)) → \(tok(10))を力強くウォーキングします。",
                    lickTitle: "テキサス・シャッフル3連ウォーキング",
                    steps: [b(4, 0), b(3, -1), b(3, 2), b(3, 4), b(2, 0), b(3, 4), b(3, 2), b(3, -1)]
                ),
                ScaleTipItem(
                    styleName: "Willie Dixon 風",
                    text: "シカゴブルースの定番。4分音符で\(tok(0))・\(tok(3))・\(tok(5))・\(tok(6))・\(tok(7))をどっしり歩くと深いグルーヴが出ます。",
                    lickTitle: "シカゴブルース・4分ウォーキング",
                    steps: [b(4, 0, "", rhythm: .quarter), b(4, 3, "", rhythm: .quarter), b(3, 0, "", rhythm: .quarter), b(3, 1, "", rhythm: .quarter), b(3, 2, "~", rhythm: .half)]
                ),
                ScaleTipItem(
                    styleName: "Duck Dunn（Blues）風",
                    text: "ブルーノート\(tok(6))を5度（\(tok(7))）への半音アプローチとして1発だけ混ぜると、ソウルブルースの渋い味が出ます。",
                    lickTitle: "ブルーノート半音アプローチ・フィル",
                    steps: [b(4, 0), b(3, 0), b(3, 1), b(3, 2), b(2, 0), b(2, 2), b(2, 0), b(3, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Rocco Prestia 風",
                    text: "左手でしっかりミュートしながら16ビートで\(tok(0))・\(tok(5))・\(tok(6))・\(tok(7))を刻むとタイトなファンクブルースになります。",
                    lickTitle: "16ビート・フィンガーファンク",
                    steps: [b(4, 0), b(4, 0), b(3, 0), b(3, 1), b(3, 2), b(2, 0), b(3, 2), b(4, 0)]
                )
            ]

        case .major:
            return [
                ScaleTipItem(
                    styleName: "Ray Brown 風（ウォーキング）",
                    text: "1・3拍目にコードトーン（\(tok(0))・\(tok(4))・\(tok(7))）を置き、4拍目から次のルートへ半音で繋ぐのがウォーキングの基本です。",
                    lickTitle: "王道4分ウォーキング・ベース",
                    steps: [b(4, 0, "", rhythm: .quarter), b(3, -1, "", rhythm: .quarter), b(3, 2, "", rhythm: .quarter), b(2, 1, "", rhythm: .quarter), b(2, 2, "~", rhythm: .half)]
                ),
                ScaleTipItem(
                    styleName: "Paul McCartney（Major）風",
                    text: "ルート弾きに留まらず、\(tok(4)) → \(tok(5)) → \(tok(7)) → \(tok(11))と対旋律のように動くとポップスの推進力が上がります。",
                    lickTitle: "歌うメジャースケール・ベースライン",
                    steps: [b(4, 0), b(3, -1), b(3, 0), b(3, 2), b(2, 1), b(2, 2), b(3, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "亀田誠治 風",
                    text: "オクターブ跳躍と\(tok(2))・\(tok(9))を絡めたフィルインを小節末に入れると、J-POP／ロックの疾走感が出ます。",
                    lickTitle: "オクターブ＆9th 歌うフィルイン",
                    steps: [b(4, 0), b(2, 2), b(1, -1), b(1, 1), b(1, 2), b(1, 1), b(2, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "John Patitucci 風",
                    text: "1・5・9（\(tok(0))・\(tok(7))・\(tok(2))）のワイドなインターバルを使うと、フュージョン風の広がりあるラインになります。",
                    lickTitle: "ワイドインターバル・フュージョン",
                    steps: [b(4, 0), b(3, 2), b(1, -1), b(1, 1), b(2, 1), b(2, 2), b(3, 2), b(4, 0, "~")]
                )
            ]

        case .naturalMinor:
            return [
                ScaleTipItem(
                    styleName: "John Paul Jones 風",
                    text: "\(tok(0))・\(tok(3))・\(tok(5))・\(tok(7))で重心を低く保ちつつ、\(tok(8)) → \(tok(7))の半音下降でドラマチックな陰影をつけます。",
                    lickTitle: "ハードロック・♭6→5 グルーヴ",
                    steps: [b(4, 0), b(4, 3), b(3, 0), b(3, 2), b(3, 3), b(3, 2), b(4, 3), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Steve Harris 風",
                    text: "ギャロップ（跳ねるリズム）で\(tok(0))を刻みつつ、\(tok(10))・\(tok(8))・\(tok(7))の下降ラインで駆け抜けると強烈な疾走感が出ます。",
                    lickTitle: "ドライビング・マイナー下降ライン",
                    steps: [b(4, 0), b(2, 0), b(2, -2), b(3, 2), b(3, 0), b(4, 3), b(4, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Pino Palladino（Minor）風",
                    text: "\(tok(2))（9th）と\(tok(10))を滑らかに繋ぐと、切なくメロウなR&Bマイナーベースになります。",
                    lickTitle: "メロウ9th・マイナーR&Bライン",
                    steps: [b(4, 0), b(4, 2), b(4, 3), b(3, 2), b(2, 0), b(2, 2), b(1, -1), b(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Paul Chambers（Minor）風",
                    text: "マイナーの4分ウォーキングでは\(tok(0)) → \(tok(2)) → \(tok(3)) → \(tok(5))の順次進行が最も安定してスウィングします。",
                    lickTitle: "マイナー4分ウォーキング",
                    steps: [b(4, 0, "", rhythm: .quarter), b(4, 2, "", rhythm: .quarter), b(4, 3, "", rhythm: .quarter), b(3, 0, "", rhythm: .quarter), b(3, 2, "~", rhythm: .half)]
                )
            ]

        case .dorian:
            return [
                ScaleTipItem(
                    styleName: "Jaco Pastorius 風",
                    text: "特性音の\(tok(9))を16ビートの中で歌わせ、ハイポジション（1・2弦）へ駆け上がるとジャコ風のフュージョンサウンドになります。",
                    lickTitle: "16ビート・ドリアン6度ライン",
                    steps: [b(4, 0), b(2, 0), b(2, 2), b(1, 0), b(1, 2), b(2, -1), b(2, 0), b(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Bootsy Collins 風",
                    text: "1拍目の\(tok(0))を太く鳴らしたあと、\(tok(10)) → \(tok(0))と\(tok(9))を絡めると最高にファンキーな一発グルーヴになります。",
                    lickTitle: "ファンク・ワン（1拍目重視）グルーヴ",
                    steps: [b(4, 0, "", rhythm: .quarter), b(3, 4), b(2, 0), b(2, 2), b(2, 0), b(3, 4), b(3, 2), b(4, 0, "~")]
                ),
                ScaleTipItem(
                    styleName: "Pino Palladino（Dorian）風",
                    text: "マイナー一発のR&Bでは、\(tok(3))と\(tok(9))をさりげなく混ぜるだけで都会的な浮遊感が出ます。",
                    lickTitle: "都会的ドリアン・ポケットフィル",
                    steps: [b(4, 0), b(4, 3), b(3, 2), b(3, 4), b(2, 0), b(2, 2), b(1, 0), b(2, 2, "~")]
                ),
                ScaleTipItem(
                    styleName: "Thundercat 風",
                    text: "\(tok(2))（9th）と\(tok(9))（13th）を織り交ぜたメロディックなフィルで、モダンなネオソウル感を出せます。",
                    lickTitle: "ネオソウル・ハイポジション・ドリアン",
                    steps: [b(2, 2), b(1, -1), b(1, 0), b(1, 2), b(2, 0), b(2, -1), b(2, 2, "~")]
                )
            ]

        case .mixolydian:
            return [
                ScaleTipItem(
                    styleName: "Larry Graham 風",
                    text: "スラップの原点！\(tok(0))とオクターブ、さらに\(tok(10))を鋭くハンマリングして跳ねるファンクグルーヴを作ります。",
                    lickTitle: "スラップ・オクターブ＆♭7ファンク",
                    steps: [b(4, 0), b(2, 2), b(2, 0, "h"), b(2, 2), b(3, 2), b(3, 4), b(2, 0), b(4, 0)]
                ),
                ScaleTipItem(
                    styleName: "Bernard Edwards 風",
                    text: "ディスコ／ファンクの鉄板。\(tok(0))・\(tok(4))・\(tok(7))・\(tok(9))・\(tok(10))を16ビートで滑らかに繋ぎます。",
                    lickTitle: "ディスコファンク・7thグルーヴ",
                    steps: [b(4, 0), b(3, -1), b(3, 2), b(3, 4), b(2, 0), b(3, 4), b(3, 2), b(4, 0)]
                ),
                ScaleTipItem(
                    styleName: "Jaco Pastorius（7th）風",
                    text: "\(tok(3)) → \(tok(4))の半音アプローチを16分で混ぜると、ブルースとジャズファンクが融合した極上ラインになります。",
                    lickTitle: "♭3→3 クロマチック16ビート",
                    steps: [b(4, 0), b(4, 3, "h"), b(4, 4), b(3, 2), b(2, 0), b(2, 2), b(1, 0, "h"), b(1, 1, "~")]
                ),
                ScaleTipItem(
                    styleName: "Rocco Prestia（7th）風",
                    text: "長3度（\(tok(4))）と短7度（\(tok(10))）のトライトーンを意識して刻むと、ドミナント7thの推進力が最大化します。",
                    lickTitle: "16ビート・トライトーンファンク",
                    steps: [b(4, 0), b(3, -1), b(2, 0), b(3, 2), b(3, 4), b(2, 0), b(2, 2), b(4, 0)]
                )
            ]

        default:
            // All remaining modes & jazz scales get idiomatic 4-string bass walking & solo lines
            return jazzAndModalBassTips(scale: scale, root: root, preferFlat: preferFlat, labelMode: labelMode, b: b)
        }
    }

    private static func jazzAndModalBassTips(
        scale: ScaleType,
        root: PitchClass,
        preferFlat: Bool,
        labelMode: MarkerLabelMode,
        b: (Int, Int, String, LickRhythm?) -> LickStep
    ) -> [ScaleTipItem] {
        func tok(_ semitones: Int, _ fallbackDegree: String? = nil) -> String {
            switch labelMode {
            case .degree:
                return fallbackDegree ?? scale.degreeLabel(forInterval: semitones)
            case .noteName:
                let deg = fallbackDegree ?? scale.degreeLabel(forInterval: semitones)
                let noteName = root.transposed(by: semitones).displayName(preferFlat: preferFlat)
                return "\(deg)（\(noteName)）"
            }
        }
        switch scale {
        case .phrygian:
            return [
                ScaleTipItem(
                    styleName: "Carles Benavent 風",
                    text: "フラメンコベース流！\(tok(1)) → \(tok(0))の半音下降を低音弦で強調するとエキゾチックな緊張感が出ます。",
                    lickTitle: "フラメンコ・♭2→R ベースリフ",
                    steps: [b(4, 0, "", nil), b(4, 1, "", nil), b(4, 0, "", nil), b(3, 3, "", nil), b(3, 2, "", nil), b(3, 0, "", nil), b(4, 1, "", nil), b(4, 0, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "Cliff Burton 風",
                    text: "\(tok(0))をペダルにしつつ\(tok(1))・\(tok(3))・\(tok(8))を絡めるとダークで重厚なメタルリフになります。",
                    lickTitle: "ダーク・フリジアン・ドライブリフ",
                    steps: [b(4, 0, "", nil), b(4, 1, "", nil), b(4, 3, "", nil), b(3, 0, "", nil), b(3, 3, "", nil), b(3, 2, "", nil), b(4, 1, "", nil), b(4, 0, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "John Myung 風",
                    text: "規則的な8分／16分で\(tok(0))・\(tok(1))・\(tok(5))・\(tok(7))を駆け上がるとプログレ風のクールなラインになります。",
                    lickTitle: "プログレ・フリジアン上昇",
                    steps: [b(4, 0, "", nil), b(4, 1, "", nil), b(3, 0, "", nil), b(3, 2, "", nil), b(2, 0, "", nil), b(2, 2, "", nil), b(2, 3, "", nil), b(2, 2, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "Ron Carter（Phrygian）風",
                    text: "スパニッシュ系ジャズでは\(tok(0))と\(tok(7))の5度ペダルに\(tok(1))を添えると立体感が出ます。",
                    lickTitle: "スパニッシュ・モーダルウォーキング",
                    steps: [b(4, 0, "", .quarter), b(4, 1, "", .quarter), b(3, 2, "", .quarter), b(3, 3, "", .quarter), b(3, 2, "~", .half)]
                )
            ]

        case .lydian:
            return [
                ScaleTipItem(
                    styleName: "Jaco Pastorius（Lydian）風",
                    text: "特性音の\(tok(6, "♯4"))をハイポジションで歌わせると、浮遊感のあるモダンフュージョンベースになります。",
                    lickTitle: "♯4浮遊感・メロディックベース",
                    steps: [b(4, 0, "", nil), b(3, -1, "", nil), b(3, 1, "", nil), b(3, 2, "", nil), b(2, 1, "", nil), b(2, 2, "", nil), b(1, 1, "", nil), b(1, 3, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "Victor Wooten 風",
                    text: "\(tok(0))・\(tok(7))・\(tok(11))・\(tok(6, "♯4"))の広いインターバルを使うとコード感と広がりが両立します。",
                    lickTitle: "ワイドレンジ・リディアンアルペジオ",
                    steps: [b(4, 0, "", nil), b(3, 2, "", nil), b(2, 1, "", nil), b(1, 3, "", nil), b(1, 1, "", nil), b(2, 2, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "Steve Swallow 風",
                    text: "ピック弾きで\(tok(6, "♯4")) → \(tok(7))の半音解決をクリアに鳴らすと、ECMジャズ風の透明感が出ます。",
                    lickTitle: "クリア・♯4→5 解決ライン",
                    steps: [b(2, 2, "", nil), b(1, 1, "", nil), b(1, 3, "", nil), b(1, 4, "", nil), b(1, 3, "", nil), b(2, 2, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "John Patitucci（Lydian）風",
                    text: "全音上のトライアド（\(tok(2))・\(tok(6, "♯4"))・\(tok(9))）を分散させると洗練されたリディアンフィルになります。",
                    lickTitle: "アッパートライアド・ベースフィル",
                    steps: [b(4, 0, "", nil), b(4, 2, "", nil), b(3, 1, "", nil), b(3, 4, "", nil), b(2, 2, "~", nil)]
                )
            ]

        default:
            // Jazz walking & solo bass lines for Locrian / HarmonicMinor / MelodicMinor / Altered / HalfDim / WholeTone / CombDim / HMP5
            return [
                ScaleTipItem(
                    styleName: "Ron Carter 風（ウォーキング）",
                    text: "1拍目に\(tok(0))、3拍目にガイドトーンや5度を置き、4拍目から次のコードへ半音で滑らかに接続します。",
                    lickTitle: "ジャズ・4分ウォーキングライン",
                    steps: [b(4, 0, "", .quarter), b(4, 3, "", .quarter), b(3, 0, "", .quarter), b(3, 1, "", .quarter), b(3, 2, "~", .half)]
                ),
                ScaleTipItem(
                    styleName: "Paul Chambers 風（ビバップ）",
                    text: "スケール音を8分音符で滑らかに繋ぎ、次の小節の3度またはルートへ解決させるのがビバップベースの基本です。",
                    lickTitle: "ビバップ・8分アプローチライン",
                    steps: [b(4, 0, "", nil), b(4, 2, "", nil), b(4, 3, "", nil), b(3, 0, "", nil), b(3, 2, "", nil), b(2, 0, "", nil), b(2, 2, "~", nil)]
                ),
                ScaleTipItem(
                    styleName: "Christian McBride 風",
                    text: "力強い4分音符のスウィング感と、要所の3連符フィルを組み合わせると現代ジャズの躍動感が生まれます。",
                    lickTitle: "スウィング＆3連ベースフィル",
                    steps: [b(4, 0, "", .quarter), b(3, 0, "", .triplet), b(3, 1, "", .triplet), b(3, 2, "", .triplet), b(2, 0, "", .quarter), b(2, 2, "~", .quarter)]
                ),
                ScaleTipItem(
                    styleName: "John Patitucci（Jazz）風",
                    text: "高音弦（1・2弦）を使ってコードトーンとテンションを歌わせると、ベースソロでも説得力のあるラインになります。",
                    lickTitle: "ハイポジション・ジャズベースソロ",
                    steps: [b(2, 2, "", nil), b(1, 0, "", nil), b(1, 2, "", nil), b(1, 3, "", nil), b(1, 2, "", nil), b(1, 0, "", nil), b(2, 2, "~", nil)]
                )
            ]
        }
    }
}
