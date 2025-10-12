# Render へのデプロイガイド

## Renderとは
- **無料プラン**あり（クレジットカード不要）
- Dockerコンテナをそのまま使える
- GitHubと連携で自動デプロイ
- HTTPS自動設定

## 制限事項（無料プラン）
- 15分間アクセスがないとスリープ（初回リクエストは起動に時間がかかる）
- 月750時間まで（実質ほぼ無制限）
- 帯域幅100GB/月

---

## デプロイ手順

### 1. GitHubにコードをプッシュ

```bash
cd /Users/mikayu/hackathon/hs_2506

# まだGitリポジトリでない場合
git init
git add .
git commit -m "Initial commit"

# GitHubにリポジトリを作成してプッシュ
git remote add origin https://github.com/your-username/your-repo.git
git branch -M main
git push -u origin main
```

### 2. Renderアカウントを作成

1. [Render](https://render.com/)にアクセス
2. GitHubアカウントで登録（無料）

### 3. 新しいWebサービスを作成

1. Renderダッシュボードで「New +」→「Web Service」
2. GitHubリポジトリを接続
3. 以下の設定:

| 項目 | 値 |
|------|-----|
| Name | `taskecho-api` |
| Region | `Singapore` (一番近い) |
| Branch | `main` |
| Root Directory | `back_end` |
| Environment | `Docker` |
| Plan | `Free` |

### 4. 環境変数を設定

「Environment」タブで以下を追加:

- `GEMINI_API_KEY` = あなたのGemini APIキー
- `NOTION_API_KEY` = あなたのNotion APIキー
- `NOTION_DATABASE_ID` = あなたのNotion Database ID

### 5. デプロイ

「Create Web Service」をクリック → 自動的にデプロイ開始

数分後、URLが発行されます:
```
https://taskecho-api.onrender.com
```

---

## テスト

```bash
# デプロイ後のURLでテスト
curl https://taskecho-api.onrender.com/summarize \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{
    "text": "テストテキストです。これを要約してください。",
    "keyword": "test"
  }'
```

---

## Firebase認証との連携

バックエンドがどこにあっても、Firebaseの認証は使えます：

### Flutterアプリ側:
```dart
// Firebase Authenticationは既存のFirebaseプロジェクトを使用
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);

// バックエンドAPIは別のURL
const String API_BASE_URL = "https://taskecho-api.onrender.com";
```

### バックエンド側で認証トークンを検証する場合（オプション）:

Firebaseプロジェクトは別でも、Firebase Admin SDKで認証トークンを検証できます。

---

## 注意点

### スリープ対策（無料プラン）
15分間アクセスがないとスリープします。対策:

1. **定期的にPingする**（外部サービス）
   - [UptimeRobot](https://uptimerobot.com/)（無料）で5分ごとにpingを送る

2. **有料プラン**に移行（$7/月）
   - スリープなし

### 初回アクセスが遅い場合
スリープから復帰に30秒程度かかります。アプリ側でローディング表示を追加:

```dart
// Flutter側でタイムアウトを長めに設定
final response = await http.post(
  Uri.parse('$API_BASE_URL/summarize'),
  // ...
).timeout(Duration(seconds: 60)); // 60秒待つ
```

---

## その他の無料デプロイ先

### Railway（$5クレジット付き）
- 月$5分まで無料
- スリープなし
- https://railway.app/

### Fly.io（無料枠あり）
- 小規模アプリなら無料
- グローバルエッジ対応
- https://fly.io/

どちらもクレジットカード登録が必要ですが、無料枠内なら課金されません。
