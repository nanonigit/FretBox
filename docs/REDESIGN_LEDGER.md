# FretBox UI/UX 全面再設計 — 要件台帳（全51要件）

更新日: 2026-12-29（Wave C.1 + Wave D.1 / D.2 / D.3 完了時点）

## 1. 要件別ステータス台帳（51要件）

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
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | 56件テスト全PASS・1920×1080のみ物理モニタ上限のため論理幅テスト済 |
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
| C15 | Wave C.1 | 任意小節区間ループ（1/2/4小節・9-12小節・解除・試聴ループ独立） | ACCEPTED | `BackingAudioConfig.loopBarRange` テスト PASS・`waveD_callResponse_live.png` でメニュー確認 |
| C16 | Wave C.1 | 独立試聴の実証（オフラインレンダリング周波数・オクターブ・音量・減衰検証） | ACCEPTED | `waveC1OfflineAudioFrequencyAndOctave`（Guitar 440Hz / Bass 110Hz Goertzel実測 PASS） |
| D01 | Wave D.1 | 段階的暗記練習の完成（Lv.1〜5・自動削減・進行表示切替・Lv.5完全遮断） | ACCEPTED | `waveD1MemoryAutoStepDown` PASS・`waveD_memory_lv5_redacted.png` で完全遮断確認 |
| D02 | Wave D.1 | Call & Response Engine（8状態・小節境界同期・UIタイマー不使用） | TESTED | `waveD1CallAndResponseStateMachine` PASS・`waveD_callResponse_live.png` 確認（※30分連続再生耐久試験は未実施のため TESTED 計上） |
| D03 | Wave D.1 | 動的練習課題（構造化8フィールド・自動判定なし） | ACCEPTED | `waveD1StructuredPracticeTasks` PASS・課題詳細 Popover 実装済 |
| D04 | Wave D.2 | Call & Response 練習タイプ5種（Echo/Answer/Variation/Trading/TargetLanding） | ACCEPTED | `CallAndResponseType` 5種テスト＆設定 Popover 実装済 |
| D05 | Wave D.2 | 制約付きアドリブ（13制約・複数組合せ・0件衝突理由表示＆解除） | ACCEPTED | `waveD2ConstraintsAndConflictDetection` PASS・`waveD_constraints.png` で0件衝突警告＆解除ボタン確認 |
| D06 | Wave D.2 | リズムトレーニング（8課題・拍グリッド・グルーヴ整合・試聴） | ACCEPTED | `waveD2RhythmAndCallResponseTypes` PASS・`rhythmTrainingPopover` 実装済 |
| D07 | Wave D.3 | 自動難易度ステップ（小節境界同期・BPM/ヒント/キー/ポジション・偽判定なし） | ACCEPTED | `waveD3AutoDifficultyAndBPMBounds` PASS（40〜300 BPM 検証済） |
| D08 | Wave D.3 | キー循環練習（6パターン・全12キー同期） | ACCEPTED | `waveD3KeyCycleAll12Keys` PASS |
| D09 | Wave D.3 | 練習中の状態表示（LISTEN/PLAY/REST/NEXT・残小節/拍・1m視認性・非色依存） | ACCEPTED | `waveD_callResponse_live.png` でバナー確認済 |
| D10 | Wave D.3 | 練習メニュー（5分/15分/30分・一時停止/スキップ/再開・終了サマリ＆自己評価） | ACCEPTED | `waveD3PracticeRoutinesLifecycle` PASS・`waveD_routine_menu.png` 確認済 |
| E01 | Wave E | Focus Mode（集中モード） | NOT_STARTED | |
| E02 | Wave E | キーボード操作体系の最終統合 | NOT_STARTED | |
| F01 | Wave F | 練習履歴のローカル保存・日/週/月別集計 | NOT_STARTED | Wave D10 の `PracticeRoutineSummary` と連携準備済 |

---

## 2. 進捗メトリクス（全51要件）

- **Feature Completion**: **48 / 51 (94.1%)**（A01〜A11, B01〜B11, C01〜C16, D01〜D10 実装完了）
- **Test Completion**: **48 / 51 (94.1%)** — `swift test` **56 / 56 PASS**（オフライン周波数検証・独立期待値テスト含む）
- **UI Acceptance**: **46 / 51 (90.2%)**（`A11`: 1920×1080物理画面未撮影、`D02`: 30分連続耐久試験未実施のため正直に `TESTED` 据置）
- **Product Readiness**: Wave A → A.1 → B → B.1 → C → C.1 (`d83b66a`) → D.1 (`cd06735`) → D.2 (`4b12dbb`) → D.3 完了（ローカルコミット分離・未プッシュ・`/Applications/FretBox.app` 未上書き）→ 次は Wave E（集中モード＆キーボード統合）＋ Wave F（練習履歴）
