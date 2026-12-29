# FretBox UI/UX 全面再設計 — 要件台帳（全39要件）

更新日: 2026-12-29（Wave B.1 + Wave C 完了時点）

## 1. 要件別ステータス台帳（39要件）

ステータス定義: `NOT_STARTED` / `IN_PROGRESS` / `IMPLEMENTED` / `TESTED` / `ACCEPTED` / `BLOCKED`

| ID | Wave | 要件名 | 状態 | 証跡・検証メモ |
|---|---|---|---|---|
| A01 | Wave A | メイン画面6領域構成 | ACCEPTED | 1280×800 / 1470×956 実機確認済 |
| A02 | Wave A | 一画面完結（縦スクロール不要） | ACCEPTED | 1280×800 / 1440×900 / 1470×956 縦スクロール無し確認済 |
| A03 | Wave A | 指板の固定表示（22F・インレイ・開放弦・囲み） | ACCEPTED | Inspector開閉・全モードで指板固定確認済 |
| A04 | Wave A | 右側開閉式 Inspector（8カテゴリ・共通状態） | ACCEPTED | `waveC_inspector_open.png` / `waveA1_1280x800_inspector.png` |
| A05 | Wave A | 共通 DesignSystem トークン（4/8pt・HIG準拠） | ACCEPTED | `DesignSystem.swift` |
| A06 | Wave A | 配色刷新（Dark/Light/System） | ACCEPTED | Dark/Light 両テーマ実機確認済 |
| A07 | Wave A.1 | TAB表示の欠落修正（1280×800 Inspector開閉双方） | ACCEPTED | `waveB1_guitar6_phrase.png` / `waveA1_1280x800_inspector.png` |
| A08 | Wave A.1 | 情報階層の再設計（Priority 1/2/3） | ACCEPTED | Popover / Inspector 階層整理済 |
| A09 | Wave A.1 | コード表示の大型化（30-34pt / 21-24pt） | ACCEPTED | `ProgressionTimelineView.swift` |
| A10 | Wave A.1 | 既存機能の回帰確認（`sectionOrder` 復元・移行） | ACCEPTED | カスタム配置モード＋自動移行復元済 |
| A11 | Wave A.1 | UI受入試験の強化 | TESTED | 46件テスト全PASS・1920×1080のみ物理ディスプレイ上限のため論理幅テスト済（実機未撮影） |
| B01 | Wave B | 練習モード6種 | ACCEPTED | `PracticeMode.swift` |
| B02 | Wave B | モード別UI最適化（設定・お気に入り・囲み非消失） | ACCEPTED | モード切替でデータ保持・再生非中断 |
| B03 | Wave B | Quick Start 6プリセット + 1クリック開始 + 復元 | ACCEPTED | 6プリセットテスト＆実機確認済 |
| B04 | Wave B | 練習目的を中心とする上部モードバー | ACCEPTED | `PracticeModeBarView.swift` |
| B05 | Wave B | モード別表示制御（ダミー無し） | ACCEPTED | 全6モード実機確認済 |
| B06 | Wave B | Quick Start（非モーダル・Space再開） | ACCEPTED | `waveB_quickstart.png`・Space開始/停止/再開確認済 |
| B07 | Wave B | 練習課題表示（日本語・自動判定なし） | ACCEPTED | `PracticeCoachingEngine` |
| B08 | Wave B | Progressive Disclosure | ACCEPTED | Popover / Inspector / TAB折りたたみ |
| B09 | Wave B.1 | 画面スペースの有効活用（モード別動的配分） | ACCEPTED | `waveB1_freeImprov.png` 等で空白解消・指板拡大確認済 |
| B10 | Wave B.1 | 1m視認性向上＋ポジション拡大ズーム（全22F維持） | ACCEPTED | `waveB1_position_zoom.png`（囲みを拡大／全22Fへ戻す） |
| B11 | Wave B.1 | Wave B実機受入補完（ギター6弦/暗記Lv5/再生等） | ACCEPTED | `waveB1_guitar6_phrase.png` / `waveB1_memory_lv5.png` 確認済 |
| C01 | Wave C | コード進行タイムライン（オーディオ基準・12小節対応） | ACCEPTED | `BackingAudioEngine` `onBeat` 駆動・UI独自タイマー不使用・`waveC_12bar_blues.png` |
| C02 | Wave C | ターゲットノート予告（常時/2拍前/1拍前/非表示・ポジション外明示） | ACCEPTED | `TargetTimingMode` テスト＋`waveC_chordChanges_voiceLeading.png` |
| C03 | Wave C | ターゲット選択8種（6thの7度非生成含む） | ACCEPTED | 独立期待値テスト `waveCExactChordTonesAndNonexistentDegrees` PASS |
| C04 | Wave C | 指板表現統一（ミントR・高コントラストCT・ゴールド二重リングTarget・◆共通音・外CT破線） | ACCEPTED | `waveC_chordChanges_voiceLeading.png` / `waveC_bass4_chordChanges.png` 確認済 |
| C05 | Wave C | Voice Leading Engine（音楽距離・運指距離分離、推定基準音明示） | ACCEPTED | 独立期待値テスト `waveCVoiceLeadingEdgeCases` PASS |
| C06 | Wave C | ガイドトーン練習（Route A/B・全12キー移調・動き分類） | ACCEPTED | 独立期待値テスト `waveCGuideToneRoutesGroundTruth` PASS・`waveC_guideTone.png` |
| C07 | Wave C | 指板上の音の移動表示（曲線矢印・4表示切替） | ACCEPTED | `waveC_bass4_chordChanges.png` で2弦5F→2弦4Fの曲線矢印確認済 |
| C08 | Wave C | アプローチノート練習（5種・スケール外経過音明示） | ACCEPTED | 独立期待値テスト `waveCApproachNotePatterns` PASS・`waveC_approachNote.png` |
| C09 | Wave C | コード変化の動的音楽理論解説（日本語） | ACCEPTED | `ChordChangeExplanationEngine`・実機確認済 |
| C10 | Wave C | 現在コードと次コードの構成音比較 | ACCEPTED | 独立期待値テスト `waveCChordComparisonGroundTruth` PASS・`waveC_chordComparison.png` |
| C11 | Wave C | ターゲットノート独立試聴（伴奏位置非リセット・独立音量） | ACCEPTED | `TargetNotePreviewPlayer` 実装・伴奏独立エンジン・Inspector/Hub双方に音量スライダー配置 |
| D01 | Wave D | 段階的暗記トレーニング（Level 1〜5 仕上げ） | NOT_STARTED | Wave B で5段階基盤実装済 |
| D02 | Wave D | Call & Response（小節境界同期） | NOT_STARTED | |
| D03 | Wave D | 練習課題バリエーション拡充 | NOT_STARTED | |
| E01 | Wave E | Focus Mode（集中モード） | NOT_STARTED | |
| E02 | Wave E | キーボード操作体系の最終統合 | NOT_STARTED | |
| F01 | Wave F | 練習履歴のローカル保存・日/週/月別集計 | NOT_STARTED | |

---

## 2. 進捗メトリクス（全39要件）

- **Feature Completion**: **33 / 39 (84.6%)**（A01〜A11, B01〜B11, C01〜C11 実装完了）
- **Test Completion**: **33 / 39 (84.6%)** — `swift test` **46 / 46 PASS**（Wave C 独立期待値テスト6群含む）
- **UI Acceptance**: **32 / 39 (82.1%)**（`A11` のみ 1920×1080 物理画面未撮影のため正直に `TESTED` 据置）
- **Product Readiness**: Wave A (`39212b0`) / Wave A.1 (`6c6bf0c`) / Wave B (`b0730e7`) / Wave B.1 (`b590aeb`) / Wave C 完了（ローカルコミット分離・未プッシュ・`/Applications/FretBox.app` 未上書き）→ 次は Wave D（実践トレーニング：暗記仕上げ・Call & Response・課題拡充）
