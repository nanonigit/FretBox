import Foundation

public struct PracticeTip: Equatable, Sendable, Identifiable {
    public let id: String
    public let category: String
    public let instrument: Instrument? // nil = common to both guitar & bass
    public let title: String
    public let body: String

    public init(id: String, category: String, instrument: Instrument? = nil, title: String, body: String) {
        self.id = id
        self.category = category
        self.instrument = instrument
        self.title = title
        self.body = body
    }
}

public enum PracticeTipLibrary {
    public static let allTips: [PracticeTip] = [
        // リズム・グルーヴ（『原因の90%はリズム感』『前ノリ、後ノリのコツ』等より実践整理）
        PracticeTip(id: "pt-01", category: "リズム", title: "2拍目・4拍目を体で感じる",
                    body: "1・3拍目ではなく2・4拍目（スネアの位置）に意識を置いてクリックを聴くと、同じフレーズでも一気にグルーヴが出ます。"),
        PracticeTip(id: "pt-02", category: "リズム", title: "休符（間）も立派なフレーズ",
                    body: "音数を詰め込むほどアマチュアっぽく聴こえがち。2小節弾いたら1〜2拍しっかり休むと、フレーズが歌い始めます。"),
        PracticeTip(id: "pt-03", category: "リズム", title: "前ノリと後ノリを聴き分ける",
                    body: "ロックやパンクは拍の少し前（前ノリ）、R&Bやブルースは拍の少し後ろ（後ノリ／レイドバック）に置くとジャンル感が出ます。"),
        PracticeTip(id: "pt-04", category: "リズム", title: "遅いテンポ（BPM 60〜75）で練習する",
                    body: "速く弾くより遅いテンポで拍の間隔を正確に取る方が難しいもの。BPM 65でズレずに弾けると、速い曲も安定します。"),
        PracticeTip(id: "pt-05", category: "リズム", title: "1音だけでリズムのバリエーションを作る",
                    body: "まずはルート1音だけを使い、8分・16分・3連・シンコペーションだけで4小節遊んでみると、リズム語彙が劇的に増えます。"),
        PracticeTip(id: "pt-06", category: "リズム", title: "拍のアタマを外して裏拍から入る",
                    body: "毎小節1拍目のアタマから弾き始めると単調になります。1拍目の裏（&）や2拍目から入ると一気にこなれた印象になります。"),

        // アドリブ思考（『スケールを覚えないでアドリブをはじめる方法』『最後まで読み通せるアドリブ理論の本』等より）
        PracticeTip(id: "pt-07", category: "アドリブ", title: "最初は3音だけでソロを組み立てる",
                    body: "スケール全音を使おうとせず、まずはルート・3度・5度の3音だけに絞って抑揚とリズムで歌わせるのが上達の近道です。"),
        PracticeTip(id: "pt-08", category: "アドリブ", title: "「問いかけ」と「答え」（コール＆レスポンス）",
                    body: "1〜2小節目で短いモチーフ（問いかけ）を弾き、3〜4小節目で語尾だけ変えて返す（答え）と、まとまりのあるソロになります。"),
        PracticeTip(id: "pt-09", category: "アドリブ", title: "同じフレーズを2回繰り返して3回目で崩す",
                    body: "良いモチーフが浮かんだらすぐ捨てずに2回繰り返し、3回目で音程やリズムを少し変えると聴き手の心に残ります。"),
        PracticeTip(id: "pt-10", category: "アドリブ", title: "フレーズの「終わりの音」をコードトーンにする",
                    body: "途中にスケール外の経過音が混ざっても、最後にコードの3度・5度・7度へ着地できれば音楽的に破綻しません。"),
        PracticeTip(id: "pt-11", category: "アドリブ", title: "歌いながら弾く（口に出したメロディをなぞる）",
                    body: "手癖で指を動かす前に、頭や口で鼻歌を歌ってから指板で探すと、本当にメロディックなアドリブが身につきます。"),
        PracticeTip(id: "pt-12", category: "アドリブ", title: "1本の弦だけで横移動アドリブしてみる",
                    body: "ボックスの縦移動に慣れたら、あえて1本の弦だけを使って横に弾いてみると、音程感覚とスライド表現が飛躍的に伸びます。"),
        PracticeTip(id: "pt-13", category: "アドリブ", title: "テンションは「不安感→解決」で使う",
                    body: "9th・11th・13thやオルタード音は緊張感を作るスパイス。少し不安定な響きを作ってからコードトーンへ戻すと映えます。"),
        PracticeTip(id: "pt-14", category: "アドリブ", title: "「隠す」モードで指板を見ずにルートだけ確認",
                    body: "ポジションを覚えたら「隠す」ボタンでルート以外を消し、耳と指先の感覚だけでスケールを弾く練習が定着に一番効きます。"),

        // ギター特化（『ギター上達100の裏ワザ』『次世代ペンタ』『R&Bギターの技法』等より）
        PracticeTip(id: "pt-15", category: "ギター奏法", instrument: .guitar, title: "チョーキングは目標の音程を先に弾いて耳に覚えさせる",
                    body: "チョーキングが甘くなるときは、まず2フレット先（全音上）の実音を弾いて確認し、同じピッチに合うまで上げる練習が効果的です。"),
        PracticeTip(id: "pt-16", category: "ギター奏法", instrument: .guitar, title: "ピッキングの強弱（ダイナミクス）で表情をつける",
                    body: "すべて同じ音量で弾くと機械的に聴こえます。フレーズの頂点だけ強く弾き、経過音は軽く触れるだけで一気にプロっぽくなります。"),
        PracticeTip(id: "pt-17", category: "ギター奏法", instrument: .guitar, title: "左手と右手の余弦ミュートを徹底する",
                    body: "歪ませたギターほど不要な開放弦の共振が濁りの原因に。右手の手刀で低音弦、左手人差し指の腹で高音弦を常に軽く触れておきます。"),
        PracticeTip(id: "pt-18", category: "ギター奏法", instrument: .guitar, title: "ダブルストップでコード感と厚みを出す",
                    body: "単音ソロの合間に6度や4度の2音同時弾き（ダブルストップ）を挟むと、R&Bやブルースの奥行きが一段上がります。"),
        PracticeTip(id: "pt-19", category: "ギター奏法", instrument: .guitar, title: "ビブラートは曲のテンポに合わせて揺らす",
                    body: "伸ばす音のビブラートを8分音符や3連符など曲のパルスに合わせて揺らすと、音程が安定して艶のあるトーンになります。"),
        PracticeTip(id: "pt-20", category: "ギター奏法", instrument: .guitar, title: "隣り合う2つの囲みをスライドで往復する",
                    body: "5〜8フレットと12〜15フレットなど、離れた囲み同士を1本の弦のスライドで繋ぐと、指板全体が1つの地図として繋がります。"),

        // ベース特化（『プロとアマを分けるミュート技術』『R&Bベースの技法』『ウォーキング・ベース超入門』等より）
        PracticeTip(id: "pt-21", category: "ベース奏法", instrument: .bass, title: "音の「止め方（ミュート）」がグルーヴの8割を決める",
                    body: "ベースは音を出す瞬間より「いつ切るか」でノリが決まります。次の休符で左手を浮かせて音をスパッと止める練習が最重要です。"),
        PracticeTip(id: "pt-22", category: "ベース奏法", instrument: .bass, title: "バスドラム（キック）と1拍目のアタックを揃える",
                    body: "リズムを「ドラム」にして、キック（1・3拍目）とベースのアタックが完全に1つの塊になるように意識するとバンド全体が締まります。"),
        PracticeTip(id: "pt-23", category: "ベース奏法", instrument: .bass, title: "ウォーキングの4拍目は次のルートへの「半音アプローチ」",
                    body: "次の小節のルートの半音上または半音下を4拍目に置くだけで、ジャズやブルースのウォーキングが驚くほど滑らかに繋がります。"),
        PracticeTip(id: "pt-24", category: "ベース奏法", instrument: .bass, title: "ルートと♭7度だけでも十分グルーヴする",
                    body: "R&Bやファンクでは音を詰め込まず、ルートと♭7度の2音＋ゴーストノート（ミュート音）だけで強いポケットを作るのが鉄則です。"),
        PracticeTip(id: "pt-25", category: "ベース奏法", instrument: .bass, title: "フィルインは小節の後半2拍に収めて1拍目に戻る",
                    body: "おかず（フィル）を入れても次の小節の1拍目ルートにピタッと戻れれば大成功。戻る着地点を先に決めてからフィルを始めましょう。"),
        PracticeTip(id: "pt-26", category: "ベース奏法", instrument: .bass, title: "弦移動時の余弦ノイズを右手の親指・薬指で消す",
                    body: "高音弦（1・2弦）を弾くとき、右手の親指を3・4弦の上に移動させてミュート（フローティングサム）すると濁りのないクリアな低音になります。"),

        // 耳コピ・音感（『耳コピ上達100の裏ワザ』『ギターを弾いているだけで音感がアップする方法』等より）
        PracticeTip(id: "pt-27", category: "音感・耳コピ", title: "音名ではなく「度数（響きの役割）」で覚える",
                    body: "「Cの音」ではなく「ルートに対して♭3度の切ない響き」と度数で覚えると、どのキーに転調しても瞬時に対応できるようになります。"),
        PracticeTip(id: "pt-28", category: "音感・耳コピ", title: "ベース音（最低音）から聴き取る癖をつける",
                    body: "コード進行を耳コピするときは、まず一番低いベース音の動きだけを追うと、ルート進行（1-6-2-5やブルース）がすぐ見えます。"),
        PracticeTip(id: "pt-29", category: "音感・耳コピ", title: "1日5分、毎回違うキーで同じフレーズを弾く",
                    body: "気に入ったフレーズを★お気に入り登録して、キーをA→C→G→E♭と変えて弾くだけで指板把握と相対音感が一気に鍛えられます。"),
        PracticeTip(id: "pt-30", category: "練習法", title: "1フレーズを「3つのテンポ」で仕上げる",
                    body: "新しいフレーズは①ゆっくり（BPM 70）で正確さ確認 → ②標準（BPM 108）でノリ確認 → ③少し速め（BPM 130）で脱力確認の3段階が効率的です。"),
    ]

    public static func tips(for instrument: Instrument) -> [PracticeTip] {
        allTips.filter { $0.instrument == nil || $0.instrument == instrument }
    }
}
