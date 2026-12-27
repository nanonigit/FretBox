# macOS ネイティブアプリアイコン共通実装ガイド（macOS 15〜27対応）

本ガイドは、以下の4製品で共通のアイコン品質・ビルド方式・macOS 26/27（Liquid Glass）ネイティブ表示を統一するための標準仕様です。

- **FretBox**（基準実装済み）
- **NetworkISPR Mac**
- **NetworkPNTR Mac**
- **RepoAUDT Mac**

---

## 1. macOS 26/27 でグレー外枠（二重角丸）が発生する原因と対策

- **原因**：macOS 26/27（Tahoe / Liquid Glass）の `IconServices` は、旧来の `.icns` 単体やフラットな `AppIcon.appiconset` のみのアプリをレガシーアイコンと判定し、特に大サイズ（`192pt` / `256pt` / `512pt`・Dock拡大・Quick Look等）でアイコンを縮小して **グレーの角丸プレート（いわゆる Squircle Jail）** の内側に配置します。
- **解決策**：Apple 公式の **Icon Composer 形式（`AppIcon.icon` バンドル）** を **フルブリード 1024×1024 PNG** で構成し、Xcode の `xcrun actool` で `Assets.car` と `AppIcon.icns` の両方を生成し、`Info.plist` に `CFBundleIconName` と `CFBundleIconFile` の両方を指定します。

---

## 2. 推奨画像仕様（サイズ・背景・透過・角丸）

| 項目 | 推奨仕様 |
|---|---|
| **原本PNG保存** | デザイナー／提供元の原本 `1024×1024` PNG・ICNS は `Resources/AppIcon/` に無改変で保存 |
| **`.icon` 用レイヤー画像** | **1024×1024 px・sRGB・不透明フルブリード PNG**（四隅に透明余白や焼き込み角丸を入れない） |
| **背景と透過の扱い** | 背景グラデーション／ベタ塗りをキャンバス端（0〜1024px）まで全面に延長する。外周の角丸マスクは OS に委ねる |
| **角丸とマスクの扱い** | 原本が macOS 11〜15 用の事前角丸PNG（中央 `~824×824`＋外周約 `100px` 透明余白）の場合、中央の有効領域（目安 `inset ≈ 108〜109px`）を `1024×1024` へ拡大し、四隅のみ原本の背景色でシームレス補完する。これによりシンボル比率と色彩を変えずに OS マスクと完全一致する |
| **推奨ファイル形式** | ソース：`AppIcon.icon`（`icon.json` ＋ `Assets/*.png`）／バンドル出力：`Assets.car` ＋ `AppIcon.icns` |

---

## 3. 標準ディレクトリ構成

```text
<RepoRoot>/
├── Resources/
│   ├── AppIcon/
│   │   ├── <AppName>.png                 # 提供原本（1024x1024・無改変保管）
│   │   ├── AppIcon.icns                  # 提供原本ICNS（無改変保管・フォールバック用）
│   │   └── AppIcon.icon/                 # macOS 26/27 ネイティブ Icon Composer バンドル
│   │       ├── icon.json
│   │       └── Assets/
│   │           └── <AppName>FullBleed.png # 1024x1024 フルブリードPNG
│   └── Assets.xcassets/                  # 補助アセットカタログ（フォールバック用）
│       ├── Contents.json
│       └── AppIcon.appiconset/
└── scripts/
    └── build-app.sh
```

### `Resources/AppIcon/AppIcon.icon/icon.json` テンプレート

```json
{
  "fill" : {
    "linear-gradient" : [
      "srgb:0.20000,0.22000,0.28000,1.00000",
      "srgb:0.08000,0.09000,0.14000,1.00000"
    ]
  },
  "groups" : [
    {
      "layers" : [
        {
          "glass" : false,
          "image-name" : "<AppName>FullBleed.png",
          "name" : "<AppName>FullBleed"
        }
      ],
      "shadow" : {
        "kind" : "none",
        "opacity" : 0
      },
      "translucency" : {
        "enabled" : false,
        "value" : 0
      }
    }
  ],
  "supported-platforms" : {
    "squares" : [
      "macOS"
    ]
  }
}
```

---

## 4. `Info.plist` 必須設定

```xml
<key>CFBundleIconFile</key>
<string>AppIcon</string>
<key>CFBundleIconName</key>
<string>AppIcon</string>
<key>NSHighResolutionCapable</key>
<true/>
```

- `CFBundleIconName`：macOS 26/27（および macOS 11+）が `Assets.car` 内の `AppIcon` を参照するために必須。
- `CFBundleIconFile`：macOS 15 以前やレガシーユーティリティが `Contents/Resources/AppIcon.icns` を参照するための互換キー。

---

## 5. ビルドスクリプト（`scripts/build-app.sh`）標準処理

1. **ステージング先（`.build/staging/<AppName>.app`）に組み立てる**（直接 `/Applications` を壊さない）。
2. **`actool` で `.icon` をコンパイル**：
   ```bash
   xcrun actool "${ROOT_DIR}/Resources/AppIcon/AppIcon.icon" \
       --compile "${STAGING_BUNDLE}/Contents/Resources" \
       --platform macosx \
       --minimum-deployment-target 15.0 \
       --app-icon AppIcon \
       --enable-on-demand-resources NO \
       --output-partial-info-plist "${ROOT_DIR}/.build/assetcatalog_generated_info.plist"
   ```
   - これにより `Contents/Resources/Assets.car` と `Contents/Resources/AppIcon.icns` の両方が自動生成されます。
3. **旧 macOS 互換**：`AppIcon.icns` が生成されていない場合のみ原本 `Resources/AppIcon/AppIcon.icns` をコピー。
4. **SwiftPM リソースバンドル配置の注意点**：
   - `.bundle` は **`Contents/Resources/` のみ** にコピーすること。`.app/` ルート直下に置くと `codesign` が `unsealed contents present in the bundle root` で失敗します。

---

## 6. コード署名と検証

```bash
# ステージング署名＆厳格検証
codesign --force --deep --sign - "${STAGING_BUNDLE}"
codesign --verify --deep --strict --verbose=2 "${STAGING_BUNDLE}"

# 正式版へ昇格後の再検証
codesign --verify --deep --strict --verbose=2 "/Applications/<AppName>.app"
```

- 配布用 Developer ID 署名を使う環境では `--sign -` を適切な証明書 ID へ差し替えます。
- 既存の `CFBundleIdentifier` は変更しません。

---

## 7. 安全なアイコンキャッシュ更新

OS 全体のキャッシュを破壊せず、対象アプリのみ LaunchServices へ再登録します。

```bash
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/<AppName>.app"
touch "/Applications/<AppName>.app"
```

---

## 8. 実機検証方法

1. `NSWorkspace.shared.icon(forFile: "/Applications/<AppName>.app")` を用いて、`16pt / 32pt / 48pt / 64pt / 128pt / 192pt / 256pt / 512pt` をライト・ダーク両背景に描画し、`/System/Applications/Calculator.app` および `/System/Applications/Notes.app` と並列比較する。
2. Finder（アイコン表示・リスト表示）、Dock（通常・拡大）、`Command + Tab`、「このアプリについて」、Quick Look で以下を確認する：
   - グレー外枠・二重角丸・過剰な透明余白がないこと
   - 標準アプリと視覚的な大きさが揃っていること
   - `16pt` でもシンボルが識別できること

---

## 9. 今後のアイコン差し替え・他3製品への横展開手順

1. 新しい `1024×1024` 原本PNGと `.icns` を対象リポジトリの `Resources/AppIcon/` へ保存。
2. 原本PNGからフルブリード `1024×1024` PNG（`<AppName>FullBleed.png`）を作成し、`Resources/AppIcon/AppIcon.icon/Assets/` へ配置して `icon.json` を用意。
3. 対象リポジトリのビルドスクリプトへ第5節の `xcrun actool` ステップと `Info.plist` の `CFBundleIconName` を組み込む。
4. 既存正式版をバックアップ → ステージングビルド＆署名・表示検証 → 正式版昇格 → 再検証 → アイコン関連のみコミット＆プッシュ。
