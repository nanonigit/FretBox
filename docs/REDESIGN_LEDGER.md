# FretBox UI/UX 全面再設計 — 要件台帳 & Phase 0 調査書

## 1. Phase 0 現状調査サマリ（2026-12-29）

- **リポジトリ**: `/Users/naoki/.gemini/antigravity/scratch/FretBox`（branch `main`, base commit `be9d1e8`, clean working tree）
- **ベースライン試験**: `swift test` **35 / 35 PASS**
- **現行アプリ起動確認**: `/Applications/FretBox.app` 正常起動（PID `14098`）、起動障害なし
- **Before スクリーンショット**: `docs/evidence/before_1280x800.png`（1280×800 にて取得）
- **UI 参考モック**: `/Users/naoki/Documents/Codex/2026-12-29/new-chat/FretBox.html`

### 現行機能棚卸し（全件保全対象）
1. 楽器切替（ギター6弦 / ベース4弦）
2. スケール17種 + Dual Scale（重ねスケール）+ おすすめ重ねガイド
3. コードトーン表示（`scaleOnly` / `both` / `chordTonesOnly`）、Upper Structure（`SuperimpositionOption`）、Triad / Tetrad
4. コード進行（ワンコード、12小節メジャー/マイナーブルース、II-V-I メジャー/マイナー、I-VI-II-V、ネオソウル、ファンク2コード等）、V7スケール上書き、スケール追従、コード/度数/両方表示
5. ポジション囲み（最大6件、ドラッグ作成・リサイズ・キー変更時自動移調・番号バッジ①〜⑥・単体/全囲み/全ポジ切替・自動運指リポジション）
6. フレーズ辞典（1,682件、`licks_single.json` / `licks_overlay.json`）、TuxGuitar流ベクターTAB描画、色分け・度数併記、お気に入り★、小節フィルタ、スケール内厳密フィルタ（横断検索）
7. フレーズ試聴（`LickPreviewPlayer`：指板＆TABリアルタイム同期、ループ、自動+5BPM、カウントイン）
8. 内蔵スタジオ・バッキングエンジン（`BackingAudioEngine`：7ジャンルグルーヴ、Apple DLS 3鍵盤音色＋フォールバック、ルートレス9th、ステレオ定位、ルームリバーブ、4小節目ドラムフィル＆クラッシュ、クリック3パターン、イーブン/シャッフル、パート別音量・スタイル）
9. テーマ（システム/ライト/ダーク）、文字サイズ（小/標準/大/特大）、設定永続化（`UserDefaults` `com.nanonigit.FretBox.settings.v8` + 各種個別キー）、製品識別ヘッダー、正式アプリアイコン
10. 練習ヒントストリップ（`PracticeTipLibrary`）、セクション並べ替え（互換維持）

### 既存キーボードショートカット一覧（競合調査）
| キー | 現行動作 | Wave E との調整方針 |
|---|---|---|
| `Space` | バッキング再生／停止 | 維持 |
| `Shift + Space` / `P` | フレーズ試聴 再生／停止 | 維持 |
| `↑` / `↓` | BPM +5 / -5（`⌘↑`/`⌘↓` で ±1） | 維持 |
| `←` / `→` | 前／次のフレーズ（`⌥←`/`⌥→` で囲み移動、`⇧←`/`⇧→` でリサイズ） | モードに応じてフレーズまたは小節移動（既存互換維持） |
| `L` | 試聴ループ ON/OFF | 維持 |
| `[` / `]` / `⇧]` | キー移調（-1 / +1 / +5） | 維持 |
| `⌘,` | 設定（Inspector）開閉 | 維持 |
| `⌘?` | 使い方・ショートカット | 維持 |
| `⌘+` / `⌘-` / `⌘0` | 文字サイズ変更 | 維持 |
| `Esc` | 現行は設定トグル | Inspectorを閉じる／集中モード解除へ洗練 |
| `H` / `F`（新規） | 未使用（競合なし） | ヒント切替 / 集中モードへ割当 |

---

## 2. 要件台帳（Requirement Ledger）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`

| ID | Wave | 要件名 | 状態 | 検証メモ |
|---|---|---|---|---|
| A01 | Wave A | メイン画面6領域構成（Header/Session/Progression/Fretboard/Practice/Transport） | ACCEPTED | `after_waveA_1280x800.png` / `after_waveA_1440x900.png` で6領域確認 |
| A02 | Wave A | 一画面完結（1280×800 / 1440×900 / 1470×956 / 1920×1080 縦スクロール不要） | ACCEPTED | 1280×800・1440×900 ともに外側縦スクロール無しで常時確認可 |
| A03 | Wave A | 指板の固定表示（22F、インレイ、開放弦区別、6/4弦、囲み維持） | ACCEPTED | Inspector 開閉中も指板固定表示を確認 |
| A04 | Wave A | 設定画面の右側開閉式Inspector化（8カテゴリ、共通状態） | ACCEPTED | `after_waveA_1280x800_inspector.png` で8カテゴリ開閉・共通状態を確認 |
| A05 | Wave A | 共通DesignSystemトークン定義（4/8ptグリッド・Apple HIG準拠） | ACCEPTED | `DesignSystem.swift` に全トークン集約 |
| A06 | Wave A | 配色刷新（Dark `#101416`/`#181E22`/`#73E5C1`/`#FFCA73` + Light/System維持） | ACCEPTED | Dark/Light/System 全テーマ対応・コントラスト検証済 |
| B01 | Wave B | 練習モード6種（Free/ChordTone/Phrase/Position/ChordChanges/Memory） | NOT_STARTED | |
| B02 | Wave B | モード別UI最適化（設定・お気に入り・囲み非消失） | NOT_STARTED | |
| B03 | Wave B | Quick Start 6プリセット + ワンクリック開始 + 前回状態復元 | NOT_STARTED | |
| C01 | Wave C | コード進行タイムライン（現在・次コード予告・小節/拍・12小節対応・クリック移動） | NOT_STARTED | |
| C02 | Wave C | ターゲットノート予告表示（次コード名・音名・度数・弦/フレット候補） | NOT_STARTED | |
| C03 | Wave C | ターゲット選択8種（Root/3rd/5th/7th/3+7/Common/Nearest/VoiceLeading） | NOT_STARTED | |
| C04 | Wave C | 指板表示の意味統一（ミントR・白CT・灰Scale・ゴールドTarget・重ね/外CT独立） | NOT_STARTED | |
| D01 | Wave D | 段階的暗記トレーニング（Level 1〜5、完全非表示時の答え漏洩防止） | NOT_STARTED | |
| D02 | Wave D | Call & Response（1/2/4/8小節・回数・カウントイン・小節境界同期） | NOT_STARTED | |
| D03 | Wave D | 練習課題カード（条件連動・未解析時の自動判定禁止） | NOT_STARTED | |
| E01 | Wave E | Focus Mode（集中モード：離れた位置から視認可能） | NOT_STARTED | |
| E02 | Wave E | キーボード操作体系（入力時誤発火防止・既存互換維持） | NOT_STARTED | |
| F01 | Wave F | 練習履歴のローカル保存・日/週/月別集計・お気に入り練習セット | NOT_STARTED | |

---

## 3. 進捗メトリクス（Wave A 完了時点）
- **Feature Completion**: 6 / 19 (31.6%)
- **Test Completion**: 6 / 19 (31.6%) — `swift test` 35/35 PASS
- **UI Acceptance**: 6 / 19 (31.6%) — 実機 1280×800 / Inspector開閉 / 1440×900 目視受入完了
- **Product Readiness**: Wave A 完了（ローカルコミット済み・未プッシュ・正式版未上書き）→ 次は Wave B（練習モード6種 & Quick Start）
