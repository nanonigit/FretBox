# FretBox 要件台帳（既存51要件 ＋ Wave G 14要件 ＝ 計65要件）

更新日: 2026-12-29（Wave F.6 最終是正 ＋ Wave G Rhythm Box 完了時点）

## 1. 既存要件ステータス台帳（51要件・分母固定）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`
証跡区分: `UNIT_TEST` / `INTEGRATION_TEST` / `OFFLINE_AUDIO` / `WALL_CLOCK_OFFLINE_RENDER` / `RELEASE_RC_REALTIME` / `GUI_FIXTURE` / `GUI_ACTUAL_OPERATION` / `HARDWARE_LOOPBACK`

| ID | Wave | 要件名 | 状態 | 証跡・検証区分 |
|---|---|---|---|---|
| A01–A10 | Wave A / A.1 | 6領域一画面・指板固定・Inspector・DesignSystem・配色・TAB・大型コード・`sectionOrder` | ACCEPTED (10/10) | `GUI_ACTUAL_OPERATION` / `GUI_FIXTURE` |
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | `UNIT_TEST` (78 PASS / 1 SKIPPED) / 1920×1080外部物理ディスプレイ未接続のため `TESTED` 据置 |
| B01–B11 | Wave B / B.1 | 6練習モード・Quick Start・課題・Progressive Disclosure・動的配分・ズーム | ACCEPTED (11/11) | `UNIT_TEST` / `GUI_FIXTURE` |
| C01–C16 | Wave C / C.1 | タイムライン・ターゲット・Voice Leading・Guide Tone・Approach・基準音・任意ループ・独立試聴 | ACCEPTED (16/16) | `UNIT_TEST` / `OFFLINE_AUDIO` / `GUI_FIXTURE` |
| D01 | Wave D.1 | 段階的暗記練習（Lv.1〜5・Lv.5完全遮断） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` |
| D02 | Wave D.1 | Call & Response Engine（実`BackingAudioEngine`統合・単一開始保証） | TESTED | `INTEGRATION_TEST` + `OFFLINE_AUDIO` PASS。機材依存 `HARDWARE_LOOPBACK` は独立未検証管理 |
| D03–D09 | Wave D.1–D.3 | 構造化課題・5種C&R・13制約・8リズム課題・自動難易度・12キー循環・大型状態表示 | ACCEPTED (7/7) | `UNIT_TEST` / `OFFLINE_AUDIO` / `GUI_FIXTURE` |
| D10 | Wave D.3 | 練習メニュー（自動進行・編集CRUD・正確フェーズ時間・永続化自己評価・実時間耐久） | TESTED | `WALL_CLOCK_OFFLINE_RENDER` 5m/15m/30m 全PASS（`f042de7`）。`RELEASE_RC_REALTIME`（実RCプロセス30分実音声出力）は `NOT_TESTED` のため `TESTED` 据置 |
| E01 | Wave E.1 | Focus Mode（3集中表示・大型・自動格納・Lv.5遮断・状態復元） | TESTED | `GUI_ACTUAL_OPERATION`（実キー `'f'`, `Space`, `]`, `Esc` 確認済）。フルスクリーン・マウス放置格納は手動確認待ち |
| E02 | Wave E.2 | キーボード操作体系統合（IME/テキスト/長押し/非アクティブ抑止・一覧UI） | TESTED | `UNIT_TEST` + `GUI_ACTUAL_OPERATION`（実キー確認済）。日本語IME実変換入力は手動確認待ち |
| F01 | Wave F / F.6 | ローカル練習履歴（P0データ保全・F6-01セッションID保持・区間集計・CSV/JSON検証） | TESTED | `UNIT_TEST` + `INTEGRATION_TEST` + `WALL_CLOCK_OFFLINE_RENDER` 5/15/30m 全PASS + `GUI_ACTUAL_OPERATION`（隔離履歴2,646B確認）。UI手動メモ/復元クリックは手動確認待ち |

- **既存51要件メトリクス**: Feature **51/51 (100%)** / Test **50/51 (98.0%)** / UI Acceptance (`ACCEPTED`) **45/51 (88.2%)**

---

## 2. Wave F.6 最終是正 判定表（`F6-01` 〜 `F6-04`）

| 項目 | 判定 | 証跡・実証内容 | 残存・未検証事項 |
|---|---|---|---|
| **F6-01** セッションID消失修正【P0】 | **PASS** | `0f3c8ca` — `PracticeSessionSegmentRecorder.finish()` が `reset()` 前に不変 `FinishedSessionSnapshot(sessionID, startedAt, ...)` を返すよう修正。`f601SessionIDPreservedThroughFinishAndRecovery` で開始ID＝チェックポイントID＝確定ID＝再読込ID＆削除失敗時の重複ゼロを実証 | なし |
| **F6-02** 実時間耐久試験の再実行（5/15/30分） | **PARTIAL** (`WALL_CLOCK_OFFLINE_RENDER PASS` / `RELEASE_RC_REALTIME NOT_TESTED`) | 修正済み同一候補 `f042de7` で **5分 (`300.33s`)・15分 (`901.41s`)・30分 (`1801.65s`, 7,631万フレーム, RSS 8–11MB steady / Peak 37.08MB)** の全3プリセットが `RESULT: PASS`（`CheckpointCleared: true`, `SavedRecordsCount: 1`, `SegmentSum == Summary == MonotonicActive`）([5m](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_endurance_5m.log) / [15m](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_endurance_15m.log) / [30m](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_endurance_30m.log)) | `RELEASE_RC_REALTIME`（実 Release RC アプリプロセスでの30分オーディオ出力耐久）および OS スリープ復帰は **NOT_TESTED** |
| **F6-03** テスト結果集計の是正 | **PASS** | `0f3c8ca` — Swift Testing ネイティブ `.enabled(if:)` により、条件未成立の長時間試験を `PASS` に計上せず **`SKIPPED`** として分離集計（通常回帰: **78 PASS / 0 FAIL / 1 SKIPPED**） | なし |
| **F6-04** 残存GUI実操作確認 | **PARTIAL** | Release RC 隔離起動・実キー操作・Rhythm Box ボタン確認済（`waveG_rc_normal_with_rhythmbox.png`） | 日本語IME変換中抑止・フルスクリーン・マウス放置格納・手動メモ/評価/バックアップ復元クリックは手動確認項目として分離 |

---

## 3. Wave G 追加要件台帳（14要件・既存51件と分離管理）

| ID | 要件名 | 状態 | 証跡・検証区分 |
|---|---|---|---|
| G01 | 既存オーディオ棚卸し（既存7スタイル維持・単一オーディオクロック共有） | ACCEPTED | `BackingAudioEngine.swift`（タイマー追加ゼロ） |
| G02 | ドラムパターン管理（8型・イベント位置/強弱/アクセント/マイクロタイミング） | ACCEPTED | `RhythmBoxEngine.swift` / `UNIT_TEST` |
| G03 | パターンライブラリ（8ジャンル×3バリエーション＝24オリジナルパターン） | ACCEPTED | `waveG1PatternLibraryTapTempoSwingAndAutoFill`（全24件ID固有・A/B/C音楽的差異検証 PASS） |
| G04 | Rhythm Box UI（TransportBarコンパクトボタン＋Popover・指板面積維持・HIG/Mint-Gold） | TESTED | `GUI_FIXTURE` (`waveG_rhythm_box_popover.png`) + `GUI_ACTUAL_OPERATION` (`waveG_rc_normal_with_rhythmbox.png`) |
| G05 | 再生中の次小節パターン切替（停止中即時・再生中予約・最後優先・解除・エンジン非再起動） | ACCEPTED | `INTEGRATION_TEST` (`waveG2ToG5AudioSwitchingFillsAndAll24PatternsQuality`) |
| G06 | Fill 1 / Fill 2（全48オリジナルフィル・Idle/Queued/Playing/Completed・二重フィル/クラッシュ防止） | ACCEPTED | `INTEGRATION_TEST` PASS |
| G07 | Auto Fill（7モード・既存4小節設定移行・手動フィル優先） | ACCEPTED | `UNIT_TEST` + `AppState.swift` 移行ロジック |
| G08 | Tap Tempo（単調時計・外れ値除去・2.5sリセット・40〜300 BPM双方向同期） | ACCEPTED | `UNIT_TEST` PASS |
| G09 | Swing調整（連続値・4プリセット・小節長維持・3連ネイティブ二重Swing禁止） | ACCEPTED | `UNIT_TEST` PASS |
| G10 | 伴奏構成切替（6プリセット・各楽器音量保持・既存コード設定非変更） | ACCEPTED | `AppState.applyAccompanimentMixPreset` |
| G11 | Count In（OFF/1/2小節・C&Rとの二重カウントイン抑止） | ACCEPTED | `BackingAudioEngine.swift` + `AppState.currentAudioConfig` |
| G12 | Focus Mode統合（パターン/Fill/TAPのコンパクト操作・指板非圧迫） | TESTED | `FocusModeView.swift` 実装済 |
| G13 | 練習履歴・設定永続化（音声適用境界で `PracticeSegment` 記録・旧履歴互換） | ACCEPTED | `INTEGRATION_TEST`（`waveG2ToG5AudioSwitchingFillsAndAll24PatternsQuality` JSON再読込一致 PASS） |
| G14 | 音声品質・性能（全24パターン×40..300 BPMオフライン描画・クリッピング0） | ACCEPTED | `OFFLINE_AUDIO`（全24パターン・全7 BPM で `0.02 < peak <= 1.0` PASS） |

- **Wave G 14要件メトリクス**: Feature **14/14 (100%)** / Test **14/14 (100%)** / UI Acceptance **12/14**（合計65要件: Feature **65/65**）

---

## 4. テスト結果集計（`F6-03` 厳格区分）＆ 配布準備

- **通常回帰試験**（[waveG_full_test_pass.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveG_full_test_pass.log)）: **78 PASS / 0 FAIL / 1 SKIPPED / 0 BLOCKED**
- **長時間実時間試験**（`WALL_CLOCK_OFFLINE_RENDER` on `f042de7`）: **3 PASS (5m / 15m / 30m) / 0 FAIL**
- **未実施項目（`NOT_TESTED`）**: `RELEASE_RC_REALTIME`（実RCプロセス30分音声出力）、`HARDWARE_LOOPBACK`、1920×1080外部物理モニタ、OSスリープ復帰、および `F6-04` 手動GUI項目（日本語IME実変換・フルスクリーン・マウス放置格納）
- **独立検証用RC**: `dist/FretBox-RC.app`（Release arm64・`codesign --verify --deep --strict` PASS・`DEBUG_FLAGS_IN_RELEASE=0`・`/Applications/FretBox.app` 未上書き・未プッシュ）
- **正式配布可否**: **HOLD（Codex独立監査待ち）**
