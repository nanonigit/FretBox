# FretBox UI/UX 全面再設計 — 要件台帳（全51要件）

更新日: 2026-12-29（Wave D.4 独立監査是正・実動作保証 完了時点）

## 1. 要件別ステータス台帳（51要件・分母固定）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`

| ID | Wave | 要件名 | 状態 | 証跡・検証メモ |
|---|---|---|---|---|
| A01 | Wave A | メイン画面6領域構成 | ACCEPTED | 1280×800 / 1470×956 実機確認済 |
| A02 | Wave A | 一画面完結（縦スクロール不要） | ACCEPTED | 1280×800 / 1440×900 / 1470×956 縦スクロール無し確認済 |
| A03 | Wave A | 指板の固定表示（22F・インレイ・開放弦・囲み） | ACCEPTED | 全モード・Inspector開閉中も指板固定確認済 |
| A04 | Wave A | 右側開閉式 Inspector（8カテゴリ・共通状態） | ACCEPTED | `waveC_inspector_open.png` |
| A05 | Wave A | 共通 DesignSystem トークン（4/8pt・HIG準拠） | ACCEPTED | `DesignSystem.swift` |
| A06 | Wave A | 配色刷新（Dark/Light/System） | ACCEPTED | Dark/Light 実機確認済 |
| A07 | Wave A.1 | TAB表示の欠落修正（1280×800 Inspector開閉双方） | ACCEPTED | `waveB1_guitar6_phrase.png` / `waveA1_1280x800_inspector.png` |
| A08 | Wave A.1 | 情報階層の再設計（Priority 1/2/3） | ACCEPTED | Popover / Inspector 階層整理済 |
| A09 | Wave A.1 | コード表示の大型化（30-34pt / 21-24pt） | ACCEPTED | `ProgressionTimelineView.swift` |
| A10 | Wave A.1 | 既存機能の回帰確認（`sectionOrder` 復元・移行） | ACCEPTED | カスタム配置モード＋自動移行復元済 |
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | 63件テスト全PASS・1920×1080物理ディスプレイ未接続のため論理幅検証のみ |
| B01 | Wave B | 練習モード6種 | ACCEPTED | `PracticeMode.swift` |
| B02 | Wave B | モード別UI最適化（設定・お気に入り・囲み非消失） | ACCEPTED | データ保持・再生非中断確認済 |
| B03 | Wave B | Quick Start 6プリセット + 1クリック開始 + 復元 | ACCEPTED | 6プリセットテスト＆実機確認済 |
| B04 | Wave B | 練習目的を中心とする上部モードバー | ACCEPTED | `PracticeModeBarView.swift` |
| B05 | Wave B | モード別表示制御（ダミー無し） | ACCEPTED | 全6モード実機確認済 |
| B06 | Wave B | Quick Start（非モーダル・Space再開） | ACCEPTED | `waveB_quickstart.png`・Space開始/停止/再開確認済 |
| B07 | Wave B | 練習課題表示（日本語・自動判定なし） | ACCEPTED | `PracticeCoachingEngine` |
| B08 | Wave B | Progressive Disclosure | ACCEPTED | Popover / Inspector / TAB折りたたみ |
| B09 | Wave B.1 | 画面スペースの有効活用（モード別動的配分） | ACCEPTED | `waveB1_freeImprov.png` |
| B10 | Wave B.1 | 1m視認性向上＋ポジション拡大ズーム（全22F維持） | ACCEPTED | `waveB1_position_zoom.png` |
| B11 | Wave B.1 | Wave B実機受入補完 | ACCEPTED | ギター6弦・暗記Lv.5・ズーム確認済 |
| C01 | Wave C | コード進行タイムライン（オーディオ基準・12小節対応） | ACCEPTED | `BackingAudioEngine` `onBeat` 駆動・`waveC_12bar_blues.png` |
| C02 | Wave C | ターゲットノート予告（常時/2拍前/1拍前/非表示） | ACCEPTED | `TargetTimingMode` テスト＋実機確認済 |
| C03 | Wave C | ターゲット選択8種（6thの7度非生成含む） | ACCEPTED | 独立期待値テスト PASS |
| C04 | Wave C | 指板表現統一（ミントR・高コントラストCT・ゴールド二重リング・◆共通音・外CT破線） | ACCEPTED | `waveC_chordChanges_voiceLeading.png` / `waveC_bass4_chordChanges.png` |
| C05 | Wave C | Voice Leading Engine（音楽距離・運指距離分離） | ACCEPTED | 独立期待値テスト PASS |
| C06 | Wave C | ガイドトーン練習（Route A/B・全12キー移調） | ACCEPTED | 独立期待値テスト PASS・`waveC_guideTone.png` |
| C07 | Wave C | 指板上の音の移動表示（曲線矢印・4表示切替） | ACCEPTED | `waveC_bass4_chordChanges.png` |
| C08 | Wave C | アプローチノート練習（5種・スケール外経過音明示） | ACCEPTED | 独立期待値テスト PASS・`waveC_approachNote.png` |
| C09 | Wave C | コード変化の動的音楽理論解説 | ACCEPTED | `ChordChangeExplanationEngine` |
| C10 | Wave C | 現在コードと次コードの構成音比較 | ACCEPTED | 独立期待値テスト PASS・`waveC_chordComparison.png` |
| C11 | Wave C | ターゲットノート独立試聴（伴奏位置非リセット・独立音量） | ACCEPTED | `TargetNotePreviewPlayer` |
| C12 | Wave C.1 | 基準音のユーザー選択（指板クリック選択・解除・自動復帰・楽器切替クリア） | ACCEPTED | `SpatialTapGesture`（ドラッグ非競合）・次を基準音に・自動推定復帰実装済 |
| C13 | Wave C.1 | 推奨ターゲットの視認性分離（基準音/第一推奨/第二候補/同音別オクターブ） | ACCEPTED | `FretboardView.swift` 視覚階層分離済 |
| C14 | Wave C.1 | ガイドトーンと指板の完全連動（共通音ホールドリング・小節同期） | ACCEPTED | `activeGuideToneTransition` により指板矢印/ホールドリング完全同期 |
| C15 | Wave C.1 | 任意小節区間ループ（任意開始/終了小節・手動ジャンプ非誤カウント・試聴ループ独立） | ACCEPTED | FIX-08 で任意開始/終了小節ピッカー実装・`fix08ArbitraryBarRangeLoopAndManualJumpGuard` PASS・`waveD4_loop_3_7.png` |
| C16 | Wave C.1 | 独立試聴の実証（オフラインレンダリング周波数・オクターブ・音量・減衰検証） | ACCEPTED | `waveC1OfflineAudioFrequencyAndOctave`（Guitar 440Hz / Bass 110Hz Goertzel実測 PASS） |
| D01 | Wave D.1 | 段階的暗記練習の完成（Lv.1〜5・自動削減・進行表示切替・Lv.5完全遮断） | ACCEPTED | `waveD1MemoryAutoStepDown` PASS・`waveD_memory_lv5_redacted.png` で完全遮断確認 |
| D02 | Wave D.1 | Call & Response Engine（8状態・共通オーディオ時間軸・複音/休符維持） | TESTED | FIX-02/03 により共通オーディオ時間軸へ統合・オフライン同期誤差 `<=1` サンプル＆PLAY漏れ振幅 `0.0`（40〜300 BPM）確認済（※物理ループバック実機p95測定は未実施のため `TESTED` 据置） |
| D03 | Wave D.1 | 動的練習課題（構造化8フィールド・自動判定なし） | ACCEPTED | `waveD1StructuredPracticeTasks` PASS・課題詳細 Popover 実装済 |
| D04 | Wave D.2 | Call & Response 練習タイプ5種（Echo/Answer/Variation/Trading/TargetLanding） | ACCEPTED | `CallAndResponseType` 5種テスト＆設定 Popover 実装済 |
| D05 | Wave D.2 | 制約付きアドリブ（13制約・複数組合せ・0件衝突理由表示＆解除） | ACCEPTED | `waveD2ConstraintsAndConflictDetection` PASS・`waveD_constraints.png` で0件衝突警告＆解除ボタン確認 |
| D06 | Wave D.2 | リズムトレーニング（8課題・イベント時刻/休符・裏拍0.5拍無音・正確ルート音高） | ACCEPTED | FIX-01/04 により全24組合せルート音高＆全8課題イベント時刻検証 PASS |
| D07 | Wave D.3 | 自動難易度ステップ（小節境界同期・手動ジャンプ非誤カウント・BPM/ヒント/キー/ポジション） | ACCEPTED | `waveD3AutoDifficultyAndBPMBounds` + `fix08ArbitraryBarRangeLoopAndManualJumpGuard` PASS |
| D08 | Wave D.3 | キー循環練習（6パターン・全12キー同期） | ACCEPTED | `waveD3KeyCycleAll12Keys` PASS |
| D09 | Wave D.3 | 練習中の状態表示（大型LISTEN/PLAY/REST/NEXT・残小節/拍・ルーチン残時間・1m視認性） | ACCEPTED | FIX-09 により 20pt 大型バッジ化・`waveD4_listen_large.png` 実機確認済 |
| D10 | Wave D.3 | 練習メニュー（自動進行・全編集CRUD・正確時間内訳・未入力自己評価） | TESTED | FIX-05/06/07 実装＆単調時計テスト PASS・`waveD4_routine_editor_summary.png` 確認済（※5分/15分/30分の実時間完走＆macOSスリープ復帰実測は未実施のため `TESTED` へ厳格再評価） |
| E01 | Wave E | Focus Mode（集中モード） | NOT_STARTED | Wave D.4 独立監査承認後に着手予定 |
| E02 | Wave E | キーボード操作体系の最終統合 | NOT_STARTED | Wave D.4 独立監査承認後に着手予定 |
| F01 | Wave F | 練習履歴のローカル保存・日/週/月別集計 | NOT_STARTED | `PracticeRoutineSummary`（FIX-07 拡張済）と連携準備済 |

---

## 2. 進捗メトリクス（全51要件）

- **Feature Completion**: **48 / 51 (94.1%)**（A01〜A11, B01〜B11, C01〜C16, D01〜D10 実装済）
- **Test Completion**: **48 / 51 (94.1%)** — `swift test` **63 / 63 PASS**（`docs/evidence/waveD4_test_pass.log`）
- **UI Acceptance**: **45 / 51 (88.2%)**（`A11`: 1920×1080物理画面未接続、`D02`: 物理ループバック実機p95未測定、`D10`: 5/15/30分実時間完走＆スリープ復帰未実測のため、いずれも `ACCEPTED` に計上せず `TESTED` と厳格区分）
- **Product Readiness**: Wave D.4 独立監査是正完了（ローカル分離コミット済・未プッシュ・`/Applications/FretBox.app` 未上書き）

---

## 3. Wave D.4 独立監査是正 10項目ステータス表（FIX-01 〜 FIX-10）

| 項目 | 内容 | 判定 | 実証済み内容 | 未検証・制約（正直な区分） |
|---|---|---|---|---|
| **FIX-01** | ルート音の算出修正（`Instrument.referenceRootMidi(for:)`） | **PASS** | 全12キー×2楽器（24組合せ）の `midi % 12 == key.rawValue`、オクターブ妥当性（Bass 40..51 / Guitar 52..63）、C4=261.63Hz Goertzel周波数検証 PASS (`fix01RootMidiAll24Combinations`) | なし |
| **FIX-02** | Call & Response の複音・休符・音価・境界クリップ修正 | **PASS** | `ScheduledDemoEvent.from(steps:maxBeats:)` で単音・ダブルストップ（同時発音数2）・明示的休符・シンコペーション・LISTEN境界クリップ・PLAY区間振幅 `0.0` を全BPM（40〜300）で検証 PASS | なし |
| **FIX-03** | 共通オーディオ時間軸スケジュール（`PolyphonicDemoVoiceBank`） | **PARTIAL** (`OFFLINE PASS` / `HW_LOOPBACK NOT_TESTED`) | `BackingAudioEngine` 内の `SynthRenderState` に直接組み込み、MainActor 経由とレンダースレッド動的確保を排除。オフライン描画で 40/60/90/120/180/240/300 BPM 全域で予定発音位置との差 **`<= 1` サンプル**、重複発音0、PLAY区間漏れ0を実証 (`fix02And03PolyphonicSyncAndNoSpillover`) | 物理オーディオ出力のループバック録音による実機相対誤差（p95 / max ms）測定は測定治具未接続のため **NOT_TESTED**（推定値を実測値として報告しない） |
| **FIX-04** | イベントベース・リズムトレーニング修正（8課題） | **PASS** | `ScheduledRhythmEvent`（`onsetBeat`, `durationBeats`, `isRest`, `midiNotes`, `velocity`, `accent`）へ刷新。全8課題の `visualGrid` 一致、裏拍の冒頭0.5拍完全無音＆ `0.5 / 1.5 / 2.5 / 3.5` 拍発音をオフライン描画で実証 (`fix04RhythmEventsExactOnsetsAndLeadingRest`) | なし |
| **FIX-05** | 練習メニュー単調時計自動進行（5/15/30分） | **PARTIAL** (`ACCELERATED PASS` / `WALL_CLOCK NOT_TESTED`) | `ProcessInfo.processInfo.systemUptime` 基準の単調時計ランナー＋0.5秒自動進行ループ実装。短縮時計自動テストで 5/15/30分全3プリセットの無操作完走・自動モード切替・一時停止/スキップ非加算・負の時刻ジャンプ耐性を検証 PASS (`fix05AutoRoutineProgressionAndMonotonicClock`) | 5分/15分/30分の**実時間（壁時計）完走**および macOS バックグラウンド／スリープ復帰実測は **NOT_TESTED** |
| **FIX-06** | 練習メニュー編集機能（CRUD・永続化・復元） | **PASS** | 追加・削除・並べ替え（↑↓）・時間変更・モード変更・メニュー名変更・複製・UserDefaults保存/再読込・デフォルト復元・`totalMinutes` 自動計算を実装＆Codable往復テスト PASS (`fix06RoutineCodablePersistenceAndTotals`)、`waveD4_routine_editor_summary.png` 確認済 | なし |
| **FIX-07** | 時間内訳の正確化＆自己評価デフォルト未入力 | **PASS** | `totalElapsedSeconds` / `activeSessionSeconds` / `listenSeconds` / `playOpportunitySeconds`（演奏機会時間）/ `restSeconds` / `countInSeconds` / `pausedSeconds` 分離。0.1分強制切上げ撤廃（0秒は0.0分）。`selfRating: Int? = nil`（未入力デフォルト）をテスト＆実機確認 PASS (`fix07SummaryAccuracyAndUnsetSelfRating`) | なし |
| **FIX-08** | 任意開始/終了小節ループ＆手動ジャンプ非誤カウント | **PASS** | 開始/終了小節ピッカー Popover で任意区間（3–7, 4–6, 8–11, 12のみ等）指定可能。`didNaturallyWrapLoop(from:to:wasManualJump:)` により手動小節クリックをループ完走として誤カウントしないことを検証 PASS (`fix08ArbitraryBarRangeLoopAndManualJumpGuard`)、`waveD4_loop_3_7.png` 確認済 | なし |
| **FIX-09** | 1m視認 `LISTEN/PLAY/REST` 大型化＆実機UI証跡 | **PASS** | 1280×800 実機で 20pt 大型 `LISTEN` バナー (`waveD4_listen_large.png`)、任意3–7小節ループ (`waveD4_loop_3_7.png`)、練習メニュー編集＆未入力自己評価サマリ (`waveD4_routine_editor_summary.png`) を撮影・目視確認済 | なし |
| **FIX-10** | 総合回帰試験・修正前後ログ・台帳更新・分離コミット | **PASS** | 修正前再現ログ `docs/evidence/waveD4_before_fail.log` → 修正後全63件PASSログ `docs/evidence/waveD4_test_pass.log`、本台帳更新、未プッシュのローカル分離コミット完了、`/Applications/FretBox.app`・`handoff/` 非改変 | なし |
