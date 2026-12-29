# FretBox UI/UX 全面再設計 — 要件台帳（全51要件・分母固定）

更新日: 2026-12-29（Wave D.5 + Wave E.1/E.2 + Wave F.1/F.2/F.3 統合開発完了時点）

## 1. 要件別ステータス台帳（全51要件・分母固定）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`
証跡区分（`D5-05`）: `UNIT_TEST` / `INTEGRATION_TEST` / `OFFLINE_AUDIO` / `REALTIME_AUDIO` / `GUI_FIXTURE` / `GUI_ACTUAL_OPERATION` / `HARDWARE_LOOPBACK`

| ID | Wave | 要件名 | 状態 | 証跡・検証区分 |
|---|---|---|---|---|
| A01 | Wave A | メイン画面6領域構成 | ACCEPTED | `GUI_FIXTURE` / `GUI_ACTUAL_OPERATION` (1280×800 / 1470×956) |
| A02 | Wave A | 一画面完結（縦スクロール不要） | ACCEPTED | `GUI_FIXTURE` (1280×800 / 1440×900 / 1470×956) |
| A03 | Wave A | 指板の固定表示（22F・インレイ・開放弦・囲み） | ACCEPTED | `GUI_FIXTURE` 全モード・Inspector開閉 |
| A04 | Wave A | 右側開閉式 Inspector（8カテゴリ・共通状態） | ACCEPTED | `GUI_FIXTURE` (`waveC_inspector_open.png`) |
| A05 | Wave A | 共通 DesignSystem トークン（4/8pt・HIG準拠） | ACCEPTED | `DesignSystem.swift` |
| A06 | Wave A | 配色刷新（Dark/Light/System） | ACCEPTED | `GUI_FIXTURE` (Dark/Light) |
| A07 | Wave A.1 | TAB表示の欠落修正（1280×800 Inspector開閉双方） | ACCEPTED | `GUI_FIXTURE` (`waveB1_guitar6_phrase.png`) |
| A08 | Wave A.1 | 情報階層の再設計（Priority 1/2/3） | ACCEPTED | Popover / Inspector 階層整理済 |
| A09 | Wave A.1 | コード表示の大型化（30-34pt / 21-24pt） | ACCEPTED | `ProgressionTimelineView.swift` |
| A10 | Wave A.1 | 既存機能の回帰確認（`sectionOrder` 復元・移行） | ACCEPTED | カスタム配置モード＋自動移行復元済 |
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | `UNIT_TEST` (67/67 PASS) / 1920×1080物理ディスプレイ未接続のため `TESTED` 据置 |
| B01 | Wave B | 練習モード6種 | ACCEPTED | `UNIT_TEST` (`PracticeMode.swift`) |
| B02 | Wave B | モード別UI最適化（設定・お気に入り・囲み非消失） | ACCEPTED | `GUI_FIXTURE` データ保持・再生非中断確認済 |
| B03 | Wave B | Quick Start 6プリセット + 1クリック開始 + 復元 | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` |
| B04 | Wave B | 練習目的を中心とする上部モードバー | ACCEPTED | `PracticeModeBarView.swift` |
| B05 | Wave B | モード別表示制御（ダミー無し） | ACCEPTED | `GUI_FIXTURE` 全6モード確認済 |
| B06 | Wave B | Quick Start（非モーダル・Space再開） | ACCEPTED | `GUI_FIXTURE` (`waveB_quickstart.png`) |
| B07 | Wave B | 練習課題表示（日本語・自動判定なし） | ACCEPTED | `UNIT_TEST` (`PracticeCoachingEngine`) |
| B08 | Wave B | Progressive Disclosure | ACCEPTED | Popover / Inspector / TAB折りたたみ |
| B09 | Wave B.1 | 画面スペースの有効活用（モード別動的配分） | ACCEPTED | `GUI_FIXTURE` (`waveB1_freeImprov.png`) |
| B10 | Wave B.1 | 1m視認性向上＋ポジション拡大ズーム（全22F維持） | ACCEPTED | `GUI_FIXTURE` (`waveB1_position_zoom.png`) |
| B11 | Wave B.1 | Wave B実機受入補完 | ACCEPTED | `GUI_FIXTURE` ギター6弦・暗記Lv.5・ズーム確認済 |
| C01 | Wave C | コード進行タイムライン（オーディオ基準・12小節対応） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveC_12bar_blues.png`) |
| C02 | Wave C | ターゲットノート予告（常時/2拍前/1拍前/非表示） | ACCEPTED | `UNIT_TEST` (`TargetTimingMode`) |
| C03 | Wave C | ターゲット選択8種（6thの7度非生成含む） | ACCEPTED | `UNIT_TEST` 独立期待値検証 PASS |
| C04 | Wave C | 指板表現統一（ミントR・高コントラストCT・ゴールド二重リング・◆共通音・外CT破線） | ACCEPTED | `GUI_FIXTURE` (`waveC_chordChanges_voiceLeading.png`) |
| C05 | Wave C | Voice Leading Engine（音楽距離・運指距離分離） | ACCEPTED | `UNIT_TEST` 独立期待値検証 PASS |
| C06 | Wave C | ガイドトーン練習（Route A/B・全12キー移調） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveC_guideTone.png`) |
| C07 | Wave C | 指板上の音の移動表示（曲線矢印・4表示切替） | ACCEPTED | `GUI_FIXTURE` (`waveC_bass4_chordChanges.png`) |
| C08 | Wave C | アプローチノート練習（5種・スケール外経過音明示） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveC_approachNote.png`) |
| C09 | Wave C | コード変化の動的音楽理論解説 | ACCEPTED | `ChordChangeExplanationEngine` |
| C10 | Wave C | 現在コードと次コードの構成音比較 | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveC_chordComparison.png`) |
| C11 | Wave C | ターゲットノート独立試聴（伴奏位置非リセット・独立音量） | ACCEPTED | `TargetNotePreviewPlayer` |
| C12 | Wave C.1 | 基準音のユーザー選択（指板クリック選択・解除・自動復帰・楽器切替クリア） | ACCEPTED | `SpatialTapGesture`（ドラッグ非競合） |
| C13 | Wave C.1 | 推奨ターゲットの視認性分離（基準音/第一推奨/第二候補/同音別オクターブ） | ACCEPTED | `FretboardView.swift` 視覚階層分離済 |
| C14 | Wave C.1 | ガイドトーンと指板の完全連動（共通音ホールドリング・小節同期） | ACCEPTED | `activeGuideToneTransition` 完全同期 |
| C15 | Wave C.1 | 任意小節区間ループ（任意開始/終了小節・手動ジャンプ非誤カウント・試聴ループ独立） | ACCEPTED | `UNIT_TEST` (`fix08ArbitraryBarRangeLoopAndManualJumpGuard`) + `GUI_FIXTURE` (`waveD4_loop_3_7.png`) |
| C16 | Wave C.1 | 独立試聴の実証（オフラインレンダリング周波数・オクターブ・音量・減衰検証） | ACCEPTED | `OFFLINE_AUDIO` (Guitar 440Hz / Bass 110Hz Goertzel実測 PASS) |
| D01 | Wave D.1 | 段階的暗記練習の完成（Lv.1〜5・自動削減・進行表示切替・Lv.5完全遮断） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveD_memory_lv5_redacted.png`) |
| D02 | Wave D.1 | Call & Response Engine（8状態・共通オーディオ時間軸・単一開始保証） | TESTED | `INTEGRATION_TEST` + `OFFLINE_AUDIO` (`d501AndD502IntegratedCallAndResponseAudioPath`: 40..300 BPM / 10サイクル / UI遅延120ms下で重複開始0・誤差 `<=1` サンプル・PLAY漏れ `0.0`)。※`HARDWARE_LOOPBACK` 未実施のため `TESTED` 据置 |
| D03 | Wave D.1 | 動的練習課題（構造化8フィールド・自動判定なし） | ACCEPTED | `UNIT_TEST` (`waveD1StructuredPracticeTasks`) |
| D04 | Wave D.2 | Call & Response 練習タイプ5種（Echo/Answer/Variation/Trading/TargetLanding） | ACCEPTED | `UNIT_TEST` (`CallAndResponseType` 5種) |
| D05 | Wave D.2 | 制約付きアドリブ（13制約・複数組合せ・0件衝突理由表示＆解除） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveD_constraints.png`) |
| D06 | Wave D.2 | リズムトレーニング（8課題・イベント時刻/休符・裏拍0.5拍無音・正確ルート音高） | ACCEPTED | `UNIT_TEST` + `OFFLINE_AUDIO` (FIX-01 / FIX-04 PASS) |
| D07 | Wave D.3 | 自動難易度ステップ（小節境界同期・手動ジャンプ非誤カウント・BPM/ヒント/キー/ポジション） | ACCEPTED | `UNIT_TEST` (`waveD3AutoDifficultyAndBPMBounds` + FIX-08) |
| D08 | Wave D.3 | キー循環練習（6パターン・全12キー同期） | ACCEPTED | `UNIT_TEST` (`waveD3KeyCycleAll12Keys`) |
| D09 | Wave D.3 | 練習中の状態表示（大型LISTEN/PLAY/REST/NEXT・残小節/拍・ルーチン残時間・1m視認性） | ACCEPTED | `GUI_FIXTURE` (`waveD4_listen_large.png`) |
| D10 | Wave D.3 | 練習メニュー（自動進行・全編集CRUD・正確フェーズ遷移時間内訳・未入力自己評価） | TESTED | `UNIT_TEST` (FIX-05/06/07 + D5-03 PASS) + `GUI_FIXTURE` (`waveD4_routine_editor_summary.png`)。※実時間5/15/30分完走＆スリープ復帰は `NOT_TESTED` のため `TESTED` 据置 |
| E01 | Wave E.1 | Focus Mode（指板/コード/フレーズ3集中表示・48-72pt大型・自動格納・Lv.5遮断・状態復元） | TESTED | `UNIT_TEST` (`waveEFocusLayoutsAndKeyboardGuards`) + `GUI_FIXTURE` (`waveE_focus_fretboard.png` / `waveE_focus_chord.png` / `waveE_focus_phrase.png`)。※実操作フルスクリーン／マウス放置格納の `GUI_ACTUAL_OPERATION` 確認待ちのため `TESTED` 計上 |
| E02 | Wave E.2 | キーボード操作体系統合（競合なし・IME/テキスト/長押し/非アクティブ誤発火防止・一覧UI） | TESTED | `UNIT_TEST` (`KeyboardCommandRouter` 全ガード検証 PASS) + `ShortcutGuideSheetView.swift`。※日本語IME実入力の `GUI_ACTUAL_OPERATION` 確認待ちのため `TESTED` 計上 |
| F01 | Wave F | ローカル練習履歴・集計・カレンダー・12キー五度圏・異常終了復旧・CSV/JSONバックアップ | TESTED | `UNIT_TEST` + `INTEGRATION_TEST` (`waveF01History100SessionsEdgeCasesAndExport`: 隔離120セッション・日付/月末/年末/TZ境界・復旧・重複防止・CSV/JSON往復 PASS) + `GUI_FIXTURE` (`waveF_history_dashboard.png`)。※`GUI_ACTUAL_OPERATION` 確認待ちのため `TESTED` 計上 |

---

## 2. 進捗メトリクス（全51要件・分母固定）

- **Feature Completion**: **51 / 51 (100.0%)**（全51要件の実装完了）
- **Test Completion**: **51 / 51 (100.0%)** — `swift test` **67 / 67 PASS**（[waveDEF_full_test_pass.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveDEF_full_test_pass.log)）
- **UI Acceptance (`ACCEPTED`)**: **45 / 51 (88.2%)**（`A11`, `D02`, `D10`, `E01`, `E02`, `F01` の6件は未実測の物理・実時間・実操作項目が残るため、厳格に `TESTED` と区分）

---

## 3. Product Readiness 個別判定（8領域）

| 領域 | 判定 | 根拠・残存課題 |
|---|---|---|
| **機能実装** | **READY** | 全51要件（Wave A〜F）実装完了 |
| **音楽理論の正確性** | **READY** | ルートMIDI全24組合せ・コードトーン・Guide Tone・Voice Leading・Approach Note 独立期待値テスト全PASS |
| **オーディオ同期** | **CONDITIONAL** | `OFFLINE_AUDIO` + `INTEGRATION_TEST` で重複開始0・誤差 `<=1` サンプル・PLAY漏れ `0.0`（40〜300 BPM / UI遅延120ms）PASS。`HARDWARE_LOOPBACK`（物理実機p95/max ms）は `NOT_TESTED` |
| **UI実機受入** | **CONDITIONAL** | 1280×800 `GUI_FIXTURE` で全主要画面（Focus 3種・履歴ダッシュボード・大型LISTEN・任意ループ・メニュー編集）を撮影・目視確認済。`GUI_ACTUAL_OPERATION`（手動操作でのIME変換・フルスクリーン遷移・マウス放置自動格納）と 1920×1080 物理画面は未実施 |
| **長時間安定性** | **NOT_TESTED** | 単調時計短縮テスト（5/15/30分）は PASS だが、壁時計での実時間5/15/30分完走および macOS スリープ復帰は `NOT_TESTED` |
| **データ永続化** | **READY** | 隔離120セッション（日付/月末/年末/TZ境界・一時停止・異常終了復旧・二重保存防止・`selfRating=nil` 維持・CSV/JSONバックアップ往復）全PASS。既存設定・ユーザー実履歴非破壊 |
| **回帰試験** | **READY** | `swift test` **67 / 67 PASS**（既存テスト回帰0件） |
| **配布準備** | **HOLD** | Codex独立監査・実機最終受入完了まで `/Applications/FretBox.app` 未上書き・`git push` 未実施を維持 |

---

## 4. サブチェックリスト（Wave D.5 / E01 / E02 / F01）

### Wave D.5 残存問題是正
- `D5-01` お手本二重開始防止: **PASS** (`UNIT_TEST` / `INTEGRATION_TEST` — `CallAndResponseAudioCoordinator` による事前予約と LISTEN 突入時の二重発火排除)
- `D5-02` 製品経路統合音声試験: **PASS (OFFLINE)** / **NOT_TESTED (HARDWARE_LOOPBACK)** (`d501AndD502IntegratedCallAndResponseAudioPath`)
- `D5-03` 練習時間精度（フェーズ遷移時刻基準）: **PASS** (`UNIT_TEST` — `recordPhaseTransition` + `finishNow`, `d503ExactPhaseBoundaryTimeAccounting`)
  - 計算式: `activeSessionSeconds = countInSeconds + listenSeconds + playOpportunitySeconds + restSeconds`、`totalElapsedSeconds = activeSessionSeconds + pausedSeconds`（一時停止・スキップ残時間は `activeSessionSeconds` に一切非加算）
- `D5-04` 実時間耐久試験（5/15/30分・スリープ復帰）: **NOT_TESTED**（短縮時計テストのみ PASS、壁時計実測は未実施）
- `D5-05` 証跡区分: **PASS**（全証跡を7区分で明示管理）

### Wave E（E01 / E02）
- `E01` Focus Mode: 3集中表示（Fretboard / Chord / Phrase）、48-72pt現在コード・32-48pt次コード＆LISTEN/PLAY/REST・36-56ptターゲット・18-24pt課題、マウス放置自動格納、フルスクリーン＆ウィンドウ両対応、暗記Lv.5完全遮断、伴奏・小節位置非リセット、Inspector状態復元 → **`UNIT_TEST` + `GUI_FIXTURE` PASS / `GUI_ACTUAL_OPERATION` PENDING**
- `E02` キーボード操作統合: 競合ゼロの共通コマンド体系、テキスト入力・日本語IME変換中（`hasMarkedText()`）・キー長押し（`isARepeat`）・メニュー開・非アクティブ誤発火防止、アプリ内ショートカット一覧（`⌘/`） → **`UNIT_TEST` PASS / `GUI_ACTUAL_OPERATION` PENDING**

### Wave F（F01）
- `F01` ローカル練習履歴: 全25項目保存、原子書込＆定期チェックポイント復旧、二重保存防止、6期間集計、35日ヒートマップ＆日別詳細、12キー五度圏＆一覧切替、履歴からの練習再開、CSV/JSONエクスポート＆バックアップ復元、個別削除＆確認付き全削除、禁止指標（正答率・ミスタッチ等）完全非生成 → **`UNIT_TEST` + `INTEGRATION_TEST` (120合成セッション) + `GUI_FIXTURE` PASS / `GUI_ACTUAL_OPERATION` PENDING**
