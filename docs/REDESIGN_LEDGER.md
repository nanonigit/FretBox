# FretBox UI/UX 全面再設計 — 要件台帳（全51要件・分母固定）

更新日: 2026-12-29（Wave F.4 データ保全・履歴精度是正・最終受入準備 完了時点）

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
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | `UNIT_TEST` (73/73 PASS) / 1920×1080物理ディスプレイ未接続のため `TESTED` 据置 |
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
| D02 | Wave D.1 | Call & Response Engine（8状態・実`BackingAudioEngine`統合・単一開始保証） | TESTED | `INTEGRATION_TEST` + `OFFLINE_AUDIO` (`f408RealBackingAudioEngineProductPathIntegration` PASS・実 `SynthRenderState` 早期発火バグ修正済)。※`HARDWARE_LOOPBACK` 未実施のため `TESTED` 据置 |
| D03 | Wave D.1 | 動的練習課題（構造化8フィールド・自動判定なし） | ACCEPTED | `UNIT_TEST` (`waveD1StructuredPracticeTasks`) |
| D04 | Wave D.2 | Call & Response 練習タイプ5種（Echo/Answer/Variation/Trading/TargetLanding） | ACCEPTED | `UNIT_TEST` (`CallAndResponseType` 5種) |
| D05 | Wave D.2 | 制約付きアドリブ（13制約・複数組合せ・0件衝突理由表示＆解除） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveD_constraints.png`) |
| D06 | Wave D.2 | リズムトレーニング（8課題・イベント時刻/休符・裏拍0.5拍無音・正確ルート音高） | ACCEPTED | `UNIT_TEST` + `OFFLINE_AUDIO` (FIX-01 / FIX-04 PASS) |
| D07 | Wave D.3 | 自動難易度ステップ（小節境界同期・手動ジャンプ非誤カウント・BPM/ヒント/キー/ポジション） | ACCEPTED | `UNIT_TEST` (`waveD3AutoDifficultyAndBPMBounds` + FIX-08) |
| D08 | Wave D.3 | キー循環練習（6パターン・全12キー同期） | ACCEPTED | `UNIT_TEST` (`waveD3KeyCycleAll12Keys`) |
| D09 | Wave D.3 | 練習中の状態表示（大型LISTEN/PLAY/REST/NEXT・残小節/拍・ルーチン残時間・1m視認性） | ACCEPTED | `GUI_FIXTURE` (`waveD4_listen_large.png`) |
| D10 | Wave D.3 | 練習メニュー（自動進行・全編集CRUD・正確フェーズ遷移時間内訳・永続化自己評価） | TESTED | `UNIT_TEST` (FIX-05/06/07 + D5-03 + F4-03 PASS) + `GUI_FIXTURE`。※壁時計5/15/30分実時間耐久＆スリープ復帰は `NOT_TESTED` のため `TESTED` 据置 |
| E01 | Wave E.1 | Focus Mode（指板/コード/フレーズ3集中表示・48-72pt大型・自動格納・Lv.5遮断・状態復元） | TESTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveE_focus_*.png`)。※`GUI_ACTUAL_OPERATION` 未実施のため `TESTED` 据置 |
| E02 | Wave E.2 | キーボード操作体系統合（競合なし・IME/テキスト/長押し/非アクティブ誤発火防止・一覧UI） | TESTED | `UNIT_TEST` (`KeyboardCommandRouter` 全ガード PASS)。※日本語IME実操作 `GUI_ACTUAL_OPERATION` 未実施のため `TESTED` 据置 |
| F01 | Wave F | ローカル練習履歴（P0データ保全・チェックポイント5段階確定・区間集計・13項目復元・CSV/JSON検証） | TESTED | `UNIT_TEST` + `INTEGRATION_TEST` (F4-01〜F4-07/F4-11 全PASS) + 隔離 `GUI_FIXTURE` (`waveF4_isolated_history_ui.png`)。※`GUI_ACTUAL_OPERATION` 未実施のため `TESTED` 据置 |

---

## 2. 進捗メトリクス（全51要件・分母固定）

- **Feature Completion**: **51 / 51 (100.0%)**（全51要件実装済）
- **Test Completion**: **49 / 51 (96.1%)** — `swift test` **73 / 73 PASS**（[waveF4_full_test_pass.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF4_full_test_pass.log)）。`D02`（`HARDWARE_LOOPBACK` 未実施）および `D10`（`F4-10` 実時間5/15/30分耐久未実施）を正直に除外し、100%としない。
- **UI Acceptance (`ACCEPTED`)**: **45 / 51 (88.2%)**（`A11`, `D02`, `D10`, `E01`, `E02`, `F01` の6件は物理実測・実時間耐久・実操作受入が残るため `TESTED` 区分）

---

## 3. Wave F.4 個別判定表（`F4-01` 〜 `F4-11`）

| 項目 | 優先度 | 判定 | 証跡区分・実証内容 | 未検証・制約 |
|---|---|---|---|---|
| **F4-01** 履歴読み込み失敗時のデータ保全 | P0 | **PASS** | `UNIT_TEST` (`f401AndF411DataSafetyAndNegativeTests`) — 7状態（初回/空/正常/読込失敗/JSON破損/非対応v999/マイグレーション失敗）を明確区別、異常時上書き禁止、世代バックアップ作成＆復元一致、UIエラー通知＋再試行/復元ボタン実装 | なし |
| **F4-02** チェックポイント保全 | P0 | **PASS** | `UNIT_TEST` (`f402CheckpointPreservedOnSaveFailure`) — 検証→原子書込→再読込照合→確定→削除の5段階プロトコル実装。保存失敗時のチェックポイント保持・エラー通知・再試行・二重保存防止・`try?` 黙殺廃止を確認 | なし |
| **F4-03** 自己評価・メモの永続化 | P1 | **PASS** | `UNIT_TEST` (`f403AndF406RatingMemoAndFullResumePersistence`) + 隔離 `GUI_FIXTURE` — 完了サマリ＆履歴ダッシュボード双方での設定/変更/解除(`nil`維持)・メモ追加/編集/削除を実装し、JSON再読込後の完全一致を検証 | `GUI_ACTUAL_OPERATION` による実クリック確認は F4-09 にて管理 |
| **F4-04** 練習履歴の区間別集計 | P1 | **PASS** | `UNIT_TEST` (`f404SegmentBasedAggregationAndMidnightSplit`) — `PracticeSegment` 導入。30分3モード各10分集計・12キー各1分集計・日付跨ぎ比例分割・一時停止除外・旧v1履歴の非捏造互換を検証 | なし |
| **F4-05** 全練習開始・終了経路の統合 | P1 | **PASS** | コード統合（`AppState.swift`）— 6開始経路・6終了経路（最終項目スキップ・`NSApplication.willTerminateNotification`含む）を単一セッション管理へ統合、モード切替時の重複セッション防止、5秒未満の単発試聴除外基準を明示 | 実操作経路のE2E確認は F4-09 にて管理 |
| **F4-06** 履歴からの設定復元 | P1 | **PASS** | `UNIT_TEST` (`f403AndF406RatingMemoAndFullResumePersistence`) — `PracticeResumeSnapshot` により13項目すべてを構造化保存・復元し一致を検証 | なし |
| **F4-07** CSV・JSON・バックアップ検証 | P1 | **PASS** | `UNIT_TEST` (`f407IndependentRFC4180CSVVerification` + `f401AndF411DataSafetyAndNegativeTests`) — 独立RFC 4180パーサーで全27列・日本語/カンマ/引用符/改行/絵文字/数式インジェクション防御(`'`前置)/nilを検証、JSON復元失敗時のロールバック検証 | なし |
| **F4-08** オーディオ統合試験の独立性 | P1 | **PASS** | `INTEGRATION_TEST` + `OFFLINE_AUDIO` (`f408RealBackingAudioEngineProductPathIntegration`) — 実 `BackingAudioEngine` + `SynthRenderState.renderNextStereoSample()` を駆動し、`targetBarSequenceIndex` 欠如による次小節予約早期発火バグを実発見・修正・全PASS | `HARDWARE_LOOPBACK` は独立管理（`NOT_TESTED`） |
| **F4-09** GUI実操作受入 | P1 | **PARTIAL** (`GUI_FIXTURE` PASS / `GUI_ACTUAL_OPERATION` NOT_TESTED) | 隔離 `--history-dir` プロファイルでの UI 撮影（`waveF4_isolated_history_ui.png`）完了 | 通常起動後の手動クリック・日本語IME実入力・フルスクリーン遷移・マウス放置格納は **NOT_TESTED**（`GUI_FIXTURE` で代用せず） |
| **F4-10** 実時間耐久試験（5/15/30分） | P1 | **NOT_TESTED** | 短縮時計による代替は禁止基準に従い計上せず | 壁時計での5分・15分・30分実時間完走・CPU/メモリ推移・バックグラウンド・スリープ復帰は **NOT_TESTED** |
| **F4-11** データ破壊防止の負の試験 | P0 | **PASS** | `UNIT_TEST` (`f401AndF411DataSafetyAndNegativeTests` + `f402CheckpointPreservedOnSaveFailure`) — 破損JSON/途中切断/権限拒否(chmod 000)/非対応スキーマv999/復旧失敗/二重終了/バックアップ破損のすべてで既存正常データ消失0・不正削除0・重複0・黙殺0を実証 | なし |

---

## 4. Product Readiness 個別判定（8領域）＆ 正式配布可否

| 領域 | 判定 | 根拠・残存課題 |
|---|---|---|
| **機能実装** | **READY** | 全51要件実装済 |
| **音楽理論の正確性** | **READY** | 独立期待値テスト全PASS |
| **オーディオ同期** | **CONDITIONAL** | 実 `BackingAudioEngine` + `SynthRenderState` 統合テスト PASS（早期発火バグ修正済）。`HARDWARE_LOOPBACK` は `NOT_TESTED` |
| **UI実機受入** | **CONDITIONAL** | 1280×800 `GUI_FIXTURE` 目視確認済。`GUI_ACTUAL_OPERATION`（F4-09）および 1920×1080 物理画面は `NOT_TESTED` |
| **長時間安定性** | **NOT_TESTED** | `F4-10`（壁時計5/15/30分実時間完走・スリープ復帰）未実施 |
| **データ永続化** | **READY** | `F4-01/02/03/04/06/07/11` 全PASS（隔離環境負の試験・世代バックアップ・5段階チェックポイント確定・独立CSVパーサー全検証済） |
| **回帰試験** | **READY** | `swift test` **73 / 73 PASS** |
| **配布準備** | **HOLD** | `F4-09`（実操作受入）・`F4-10`（実時間耐久）未完了および Codex 独立監査前のため **正式配布は HOLD 維持**（`/Applications/FretBox.app` 未上書き・未プッシュ） |
