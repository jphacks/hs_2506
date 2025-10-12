# Google Cloud Run デプロイガイド

## 前提条件

1. Google Cloud アカウントを持っている
2. gcloud CLI がインストールされている
3. Docker がインストールされている

## セットアップ手順

### 1. gcloud CLI のインストール（未インストールの場合）

```bash
# macOSの場合
brew install --cask google-cloud-sdk
```

### 2. gcloud にログイン

```bash
gcloud auth login
gcloud auth configure-docker
```

### 3. GCPプロジェクトの作成または選択

```bash
# 新規プロジェクト作成
gcloud projects create your-project-id --name="TaskEcho"

# または既存プロジェクトを選択
gcloud config set project your-project-id
```

### 4. 必要なAPIを有効化

```bash
gcloud services enable run.googleapis.com
gcloud services enable containerregistry.googleapis.com
```

### 5. 環境変数を設定

```bash
export GEMINI_API_KEY="your-gemini-api-key"
export NOTION_API_KEY="your-notion-api-key"
export NOTION_DATABASE_ID="your-notion-database-id"
```

### 6. deploy.sh を編集

`deploy.sh` ファイルの `PROJECT_ID` をあなたのGCPプロジェクトIDに変更してください。

```bash
PROJECT_ID="your-gcp-project-id"  # ← これを編集
```

### 7. デプロイスクリプトに実行権限を付与

```bash
chmod +x deploy.sh
```

### 8. デプロイ実行

```bash
./deploy.sh
```

## ローカルでDockerコンテナをテスト

デプロイ前にローカルでテストすることをおすすめします:

```bash
# Dockerイメージをビルド
docker build -t taskecho-api .

# コンテナを実行
docker run -p 8080:8080 \
  -e GEMINI_API_KEY="your-key" \
  -e NOTION_API_KEY="your-key" \
  -e NOTION_DATABASE_ID="your-id" \
  taskecho-api

# 別のターミナルでテスト
curl http://localhost:8080/summarize \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"text":"テストテキスト","keyword":"test"}'
```

## Cloud Run のコンソールで環境変数を設定する方法

1. [Google Cloud Console](https://console.cloud.google.com/)にアクセス
2. Cloud Run > サービス > taskecho-api を選択
3. 「新しいリビジョンを編集してデプロイ」をクリック
4. 「変数とシークレット」タブで環境変数を追加:
   - `GEMINI_API_KEY`
   - `NOTION_API_KEY`
   - `NOTION_DATABASE_ID`
5. 「デプロイ」をクリック

## トラブルシューティング

### コンテナが起動しない場合

```bash
# ログを確認
gcloud run services logs read taskecho-api --region asia-northeast1
```

### ローカルでビルドエラーが出る場合

```bash
# キャッシュをクリアしてビルド
docker build --no-cache -t taskecho-api .
```

## コスト管理

Cloud Run は使用した分だけ課金されます:
- 無料枠: 月間2百万リクエスト
- メモリ: 512MiBで十分
- CPU: 1コアで十分

不要な場合はサービスを削除:

```bash
gcloud run services delete taskecho-api --region asia-northeast1
```
