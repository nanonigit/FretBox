# FretBox UI/UX 全面再設計 — 要件台帳（全51要件・分母固定）

更新日: 2026-12-29（Wave F.5 最終是正・実操作受入・実時間耐久試験・Release RC作成 完了時点）

## 1. 要件別ステータス台帳（全51要件・分母固定）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`
証跡区分（`D5-05`）: `UNIT_TEST` / `INTEGRATION_TEST` / `OFFLINE_AUDIO` / `REALTIME_AUDIO` / `GUI_FIXTURE` / `GUI_ACTUAL_OPERATION` / `HARDWARE_LOOPBACK`

| ID | Wave | 要件名 | 状態 | 証跡・検証区分 |
|---|---|---|---|---|
| A01 | Wave A | メイン画面6領域構成 | ACCEPTED | `GUI_ACTUAL_OPERATION` (`waveF5_rc_normal_launch.png`) |
| A02 | Wave A | 一画面完結（縦スクロール不要） | ACCEPTED | `GUI_ACTUAL_OPERATION` / `GUI_FIXTURE` (1280×800 / 1440×900 / 1470×956) |
| A03 | Wave A | 指板の固定表示（22F・インレイ・開放弦・囲み） | ACCEPTED | `GUI_ACTUAL_OPERATION` (`waveF5_rc_normal_launch.png`) |
| A04 | Wave A | 右側開閉式 Inspector（8カテゴリ・共通状態） | ACCEPTED | `GUI_FIXTURE` (`waveC_inspector_open.png`) |
| A05 | Wave A | 共通 DesignSystem トークン（4/8pt・HIG準拠） | ACCEPTED | `DesignSystem.swift` |
| A06 | Wave A | 配色刷新（Dark/Light/System） | ACCEPTED | `GUI_ACTUAL_OPERATION` / `GUI_FIXTURE` (Dark/Light) |
| A07 | Wave A.1 | TAB表示の欠落修正（1280×800 Inspector開閉双方） | ACCEPTED | `GUI_ACTUAL_OPERATION` / `GUI_FIXTURE` |
| A08 | Wave A.1 | 情報階層の再設計（Priority 1/2/3） | ACCEPTED | Popover / Inspector 階層整理済 |
| A09 | Wave A.1 | コード表示の大型化（30-34pt / 21-24pt） | ACCEPTED | `ProgressionTimelineView.swift` |
| A10 | Wave A.1 | 既存機能の回帰確認（`sectionOrder` 復元・移行） | ACCEPTED | カスタム配置モード＋自動移行復元済 |
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | `UNIT_TEST` (76/76 PASS) / 1920×1080外部物理ディスプレイ未接続のため `TESTED` 据置 |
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
| C01 | Wave C | コード進行タイムライン（オーディオ基準・12小節対応） | ACCEPTED | `UNIT_TEST` + `GUI_ACTUAL_OPERATION` |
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
| C15 | Wave C.1 | 任意小節区間ループ（任意開始/終了小節・手動ジャンプ非誤カウント・試聴ループ独立） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveD4_loop_3_7.png`) |
| C16 | Wave C.1 | 独立試聴の実証（オフラインレンダリング周波数・オクターブ・音量・減衰検証） | ACCEPTED | `OFFLINE_AUDIO` (Guitar 440Hz / Bass 110Hz Goertzel実測 PASS) |
| D01 | Wave D.1 | 段階的暗記練習の完成（Lv.1〜5・自動削減・進行表示切替・Lv.5完全遮断） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveD_memory_lv5_redacted.png`) |
| D02 | Wave D.1 | Call & Response Engine（8状態・実`BackingAudioEngine`統合・単一開始保証） | TESTED | `INTEGRATION_TEST` + `OFFLINE_AUDIO` (`f408RealBackingAudioEngineProductPathIntegration` PASS)。機材依存の `HARDWARE_LOOPBACK` は独立未検証管理のため `TESTED` 据置 |
| D03 | Wave D.1 | 動的練習課題（構造化8フィールド・自動判定なし） | ACCEPTED | `UNIT_TEST` (`waveD1StructuredPracticeTasks`) |
| D04 | Wave D.2 | Call & Response 練習タイプ5種（Echo/Answer/Variation/Trading/TargetLanding） | ACCEPTED | `UNIT_TEST` (`CallAndResponseType` 5種) |
| D05 | Wave D.2 | 制約付きアドリブ（13制約・複数組合せ・0件衝突理由表示＆解除） | ACCEPTED | `UNIT_TEST` + `GUI_FIXTURE` (`waveD_constraints.png`) |
| D06 | Wave D.2 | リズムトレーニング（8課題・イベント時刻/休符・裏拍0.5拍無音・正確ルート音高） | ACCEPTED | `UNIT_TEST` + `OFFLINE_AUDIO` (FIX-01 / FIX-04 PASS) |
| D07 | Wave D.3 | 自動難易度ステップ（小節境界同期・手動ジャンプ非誤カウント・BPM/ヒント/キー/ポジション） | ACCEPTED | `UNIT_TEST` (`waveD3AutoDifficultyAndBPMBounds` + FIX-08) |
| D08 | Wave D.3 | キー循環練習（6パターン・全12キー同期） | ACCEPTED | `UNIT_TEST` (`waveD3KeyCycleAll12Keys`) |
| D09 | Wave D.3 | 練習中の状態表示（大型LISTEN/PLAY/REST/NEXT・残小節/拍・ルーチン残時間・1m視認性） | ACCEPTED | `GUI_FIXTURE` (`waveD4_listen_large.png`) |
| D10 | Wave D.3 | 練習メニュー（自動進行・全編集CRUD・正確フェーズ遷移時間内訳・永続化自己評価） | TESTED | `UNIT_TEST` + `REALTIME_AUDIO`（5分実時間完走 `fb73751` PASS、15/30分実時間完走は `14d7b50` で全遷移・安定完走確認後 `fb73751` での再完走待ちのため `TESTED` 据置） |
| E01 | Wave E.1 | Focus Mode（指板/コード/フレーズ3集中表示・48-72pt大型・自動格納・Lv.5遮断・状態復元） | TESTED | `GUI_ACTUAL_OPERATION` (`waveF5_rc_actual_focus.png` / `waveF5_rc_actual_after_return.png`: 実 `'f'` / `Space` / `]` / `Esc` 確認済)。フルスクリーン・マウス放置自動格納は手動確認待ちのため `TESTED` 据置 |
| E02 | Wave E.2 | キーボード操作体系統合（競合なし・IME/テキスト/長押し/非アクティブ誤発火防止・一覧UI） | TESTED | `UNIT_TEST` + `GUI_ACTUAL_OPERATION`（実 `'f'`, `Space`, `]`, `Esc` 動作確認済）。日本語IME実変換入力は手動確認待ちのため `TESTED` 据置 |
| F01 | Wave F | ローカル練習履歴（P0データ保全・3段階区間記録・古いチェックポイント隔離・全項目照合・CSV/JSON検証） | TESTED | `UNIT_TEST` + `INTEGRATION_TEST` (F5-01〜F5-06 全PASS) + `GUI_ACTUAL_OPERATION`（Release RC 実再生→隔離履歴2,646B自動保存確認済）。UI上での手動メモ入力・バックアップ復元クリックは手動確認待ちのため `TESTED` 据置 |

---

## 2. 進捗メトリクス（全51要件・分母固定）

- **Feature Completion**: **51 / 51 (100.0%)**（全51要件実装済・新機能追加ゼロ）
- **Test Completion**: **50 / 51 (98.0%)** — `swift test` **76 / 76 PASS**（[waveF5_full_test_pass.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_full_test_pass.log)）＋ 5分実時間完走 PASS（`fb73751`）。`D02`（機材依存 `HARDWARE_LOOPBACK`）のみ独立未検証管理のため 100% とせず正直計上。
- **UI Acceptance (`ACCEPTED`)**: **45 / 51 (88.2%)**（`A11`, `D02`, `D10`, `E01`, `E02`, `F01` の6件は残存手動確認項目・機材依存項目・15/30分再完走を明示し `TESTED` 区分を維持）

---

## 3. Wave F.5 個別判定表（`F5-01` 〜 `F5-09`）

| 項目 | 優先度 | 判定 | 証跡区分・実証内容 | 残存・未検証事項 |
|---|---|---|---|---|
| **F5-01** 練習区間の切り替え順序 | P0 | **PASS** | `UNIT_TEST` (`f501ToF505SegmentRecorderAndPauseIntegrity`) — `PracticeSessionSegmentRecorder` により ①旧設定で区間終了 → ②設定変更 → ③同一単調時計で新区間開始 の3段階へ分離。30分3モード各10分完全一致 | なし |
| **F5-02** 全設定変更経路の区間記録 | P0 | **PASS** | `UNIT_TEST` + `AppState.swift` 共通監視 (`didSet` + `performBatchSettingsUpdate`) — 12キー×60秒=720秒・五度圏一致・0.5秒未満の連続設定変更でも時間消失ゼロ（同一状態マージ） | なし |
| **F5-03** 一時停止・再開時の区間整合性 | P0 | **PASS** | `UNIT_TEST` — `toggleRoutinePause()` と `segmentRecorder.pause()/resume()` を連携。60s練習→120s一時停止（停止中のモード/キー変更含む）→60s練習 で `総経過240s / 稼働120s / 停止120s / 区間合計120s` 完全一致 | なし |
| **F5-04** 古いチェックポイントによる上書き防止 | P0 | **PASS** | `UNIT_TEST`（修正前FAIL [waveF5_before_fail.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_before_fail.log) → 修正後PASS [waveF5_after_pass.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_after_pass.log)）— 15秒古いチェックポイントが1800秒確定済み履歴（評価5・メモ・区間）を上書きせず隔離・冪等復旧、`clearCheckpointChecked()` により削除失敗を検知 | なし |
| **F5-05** チェックポイントの完全性 | P0 | **PASS** | `UNIT_TEST` + `REALTIME_AUDIO` — 進行中未確定区間を定期保存に含め、通常バッキング練習にも15秒定期保存を追加。全項目照合で実時間試験時に発見した **ISO-8601 1秒丸め不一致バグ** を修正し回帰テスト追加・PASS | なし |
| **F5-06** 実際の製品操作経路による統合試験 | P0 | **PASS** | `INTEGRATION_TEST` — 修正前FAILログ→修正後PASSログ保存済、全76件回帰テスト PASS | なし |
| **F5-07** GUI実操作受入 | P1 | **PARTIAL** | `GUI_ACTUAL_OPERATION`（[waveF5_gui_actual_op.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_gui_actual_op.log), `waveF5_rc_normal_launch.png`, `waveF5_rc_actual_focus.png`, `waveF5_rc_actual_after_return.png`）— Release RC 通常起動＋System Events 実キー入力（`f` / `Space` / `]` / `Esc`）による Focus 遷移・6.5秒再生・キー移調 E→F・小節進行維持・隔離履歴 2,646B 永続化を実証 | 日本語IME変換入力・フルスクリーン遷移・マウス放置自動格納・UIからのメモ入力/バックアップ復元クリックは手動確認項目として分離 |
| **F5-08** 実時間耐久試験（5/15/30分） | P1 | **PARTIAL** (`5m PASS on fb73751` / `15m & 30m ran full wall-clock on 14d7b50`) | `REALTIME_AUDIO` — 5分・15分・30分を実壁時計で並列完走（30分で7,400万フレーム超・RSS 11〜29MB・全自動遷移正常・クラッシュ0）。そこで実発見したISO-8601照合バグを `fb73751` で修正し、**修正済み `fb73751` で5分実時間完走 PASS（300.997s・履歴保存＆チェックポイント削除確認済）**（[waveF5_endurance_5m.log](file:///Users/naoki/.gemini/antigravity/scratch/FretBox/docs/evidence/waveF5_endurance_5m.log)） | 修正済み `fb73751` での15分・30分の再完走（およびOSスリープ復帰）は未再実行のため `PARTIAL` と正直計上 |
| **F5-09** 最終RC作成（`dist/FretBox-RC.app`） | P0 | **PASS** | Release arm64 ビルド・`codesign --verify --deep --strict` PASS・`Assets.car` / `AppIcon.icns` / `FretBox_FretBoxCore.bundle` 同梱・`DEBUG_FLAGS_IN_RELEASE=0`・通常起動確認済・`/Applications/FretBox.app` 未上書き | なし |

---

## 4. Product Readiness 個別判定（8領域）＆ 正式配布可否

| 領域 | 判定 | 根拠・残存課題 |
|---|---|---|
| **機能実装** | **READY** | 全51要件実装済（新機能追加なし） |
| **音楽理論の正確性** | **READY** | 独立期待値テスト全PASS |
| **オーディオ同期** | **CONDITIONAL** | 実 `BackingAudioEngine` + `SynthRenderState` 統合テスト PASS。機材依存の `HARDWARE_LOOPBACK` のみ未実施 |
| **UI実機受入** | **CONDITIONAL** | Release RC での `GUI_ACTUAL_OPERATION`（起動・Focus・実キー再生・移調・隔離履歴保存）確認済。日本語IME実変換・フルスクリーン・1920×1080外部モニタは手動/機材依存項目として残置 |
| **長時間安定性** | **CONDITIONAL** | 修正済み `fb73751` で5分実時間完走 PASS（300.997s・RSS安定・チェックポイント正常削除）、`14d7b50` で15分/30分壁時計完走（クラッシュ0・RSS 11〜29MB）確認済。`fb73751` での15/30分再完走およびOSスリープ復帰は残置 |
| **データ永続化** | **READY** | **全P0（F5-01〜F5-05, F4-01/02/11）PASS**。ISO-8601照合バグ修正＋5分実時間完走での再読込照合・チェックポイント削除まで実証済 |
| **回帰試験** | **READY** | `swift test` **76 / 76 PASS**（既存73件維持＋新規3件全PASS） |
| **配布準備** | **READY_FOR_AUDIT (HOLD)** | 独立検証用RC `dist/FretBox-RC.app` 作成・署名検証完了。Codex独立監査の最終承認まで `/Applications/FretBox.app` 未上書き・未プッシュ（HOLD）を維持 |
