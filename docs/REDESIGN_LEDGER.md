# FretBox UI/UX 全面再設計 — 要件台帳（全29要件）

更新日: 2026-12-29（Wave A.1 + Wave B 完了時点）

## 1. 要件別ステータス台帳（29要件）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`

| ID | Wave | 要件名 | 状態 | 証跡・検証メモ |
|---|---|---|---|---|
| A01 | Wave A | メイン画面6領域構成 | ACCEPTED | `waveA1_1280x800.png` / `waveA1_1470x956.png` で6領域確認 |
| A02 | Wave A | 一画面完結（縦スクロール不要） | ACCEPTED | 1280×800 / 1440×900 / 1470×956 で外側縦スクロール無し確認 |
| A03 | Wave A | 指板の固定表示（22F・インレイ・開放弦・囲み） | ACCEPTED | Inspector開閉中・モード切替中も指板固定表示を確認 |
| A04 | Wave A | 右側開閉式 Inspector（8カテゴリ・共通状態） | ACCEPTED | `waveA1_1280x800_inspector.png` で8カテゴリ確認 |
| A05 | Wave A | 共通 DesignSystem トークン（4/8pt・HIG準拠） | ACCEPTED | `DesignSystem.swift` へ集約 |
| A06 | Wave A | 配色刷新（Dark `#101416`/`#181E22`/`#73E5C1`/`#FFCA73` + Light/System） | ACCEPTED | Dark/Light 両テーマ実機確認済 |
| A07 | Wave A.1 | TAB表示の欠落修正（1280×800 Inspector開閉双方） | ACCEPTED | `waveA1_1280x800.png`・`waveA1_1280x800_inspector.png`・`waveB_mode_phraseTraining.png` で全弦＋音価記号の完全表示を確認 |
| A08 | Wave A.1 | 情報階層の再設計（Priority 1/2/3 分離・Popover化） | ACCEPTED | グルーヴ・鍵盤・フレーズ絞り込みを Popover / Inspector へ集約 |
| A09 | Wave A.1 | コード表示の大型化（現在30-34pt / 次21-24pt・拍併記） | ACCEPTED | `ProgressionTimelineView.swift` 共通化・1m視認性確認済 |
| A10 | Wave A.1 | 既存機能の回帰確認（`sectionOrder` 並べ替え復元・移行） | ACCEPTED | `useCustomSectionOrder` モード＋`⋮⋮`ドラッグ並べ替え＋旧設定自動移行を復元 |
| A11 | Wave A.1 | UI受入試験の強化（回帰テスト・多解像度・Light） | TESTED | 40件テスト全PASS・1280×800/1440×900/1470×956/Light確認済（※1920×1080は論理幅テストのみ・外部モニタ実機撮影は未実施のため TESTED 計上） |
| B01 | Wave B | 練習モード6種（Free/ChordTone/Phrase/Position/ChordChanges/Memory） | ACCEPTED | `PracticeMode.swift` 実装・全6種テスト＆実機確認済 |
| B02 | Wave B | モード別UI最適化（設定・お気に入り・囲み非消失） | ACCEPTED | `switchPracticeMode` はお気に入り・囲み・設定を保持・再生非中断 |
| B03 | Wave B | Quick Start 6プリセット + 1クリック開始 + 前回状態復元 | ACCEPTED | 6プリセット一致テスト＆`waveB_quickstart.png` 実機確認済 |
| B04 | Wave B | 練習目的を中心とする上部モードバー | ACCEPTED | `PracticeModeBarView.swift` 上部配置・全6モード切替確認済 |
| B05 | Wave B | モード別表示制御（6モード固有レイアウト・ダミー無し） | ACCEPTED | 6モード全件の専用UIを実機スクリーンショットで確認済 |
| B06 | Wave B | Quick Start（非モーダル・Space再開） | ACCEPTED | 起動時モーダル強制なし・Space開始/停止/再開サイクル実機確認済 |
| B07 | Wave B | 練習課題表示（条件連動の自然な日本語・自動判定なし） | ACCEPTED | `PracticeCoachingEngine` 全6モード実機確認済 |
| B08 | Wave B | Progressive Disclosure（初期最小化・段階展開） | ACCEPTED | Popover / Inspector / TAB折りたたみで初級〜上級両立 |
| C01 | Wave C | コード進行タイムライン詳細 | NOT_STARTED | Wave A.1/B で基盤実装済み（Wave C で拡張） |
| C02 | Wave C | ターゲットノート予告表示 | NOT_STARTED | Wave B で3度プレビュー基盤実装済み（Wave C で本実装） |
| C03 | Wave C | ターゲット選択8種（Voice Leading 含む） | NOT_STARTED | |
| C04 | Wave C | 指板表示の意味統一（重ね・スケール外CT独立表現） | NOT_STARTED | |
| D01 | Wave D | 段階的暗記トレーニング（Level 1〜5 強化） | NOT_STARTED | Wave B で 5段階基盤実装済み（Wave D で統合仕上げ） |
| D02 | Wave D | Call & Response（小節境界同期） | NOT_STARTED | |
| D03 | Wave D | 練習課題バリエーション拡充 | NOT_STARTED | |
| E01 | Wave E | Focus Mode（集中モード） | NOT_STARTED | |
| E02 | Wave E | キーボード操作体系の最終統合 | NOT_STARTED | |
| F01 | Wave F | 練習履歴のローカル保存・日/週/月別集計 | NOT_STARTED | |

---

## 2. 進捗メトリクス（全29要件）

- **Feature Completion**: **19 / 29 (65.5%)**（A01〜A11, B01〜B08 実装完了）
- **Test Completion**: **19 / 29 (65.5%)**（`swift test` **40 / 40 PASS**）
- **UI Acceptance**: **18 / 29 (62.1%)**（`A11` のみ 1920×1080 実機撮影未実施のため `TESTED` 据置・その他18要件は実機目視 `ACCEPTED`）
- **Product Readiness**: Wave A / A.1 / B 完了（各Wave分離ローカルコミット済・未プッシュ・`/Applications/FretBox.app` 未上書き）→ 次は Wave C（ターゲットノート＆Voice Leading）
