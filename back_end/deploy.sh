#!/bin/bash

# Google Cloud Run デプロイスクリプト
# 
# 使用方法:
#   ./deploy.sh

set -e

# 設定
PROJECT_ID="taskecho-457014"  # ← GCPプロジェクトIDに置き換えてください
SERVICE_NAME="taskecho-api"
REGION="asia-northeast1"  # 東京リージョン
IMAGE_NAME="gcr.io/${PROJECT_ID}/${SERVICE_NAME}"

echo "🚀 Google Cloud Runへのデプロイを開始します..."

# 1. GCPプロジェクトを設定
echo "📋 GCPプロジェクト設定: ${PROJECT_ID}"
gcloud config set project ${PROJECT_ID}

# 2. Dockerイメージをビルド
echo "🔨 Dockerイメージをビルド中..."
docker build -t ${IMAGE_NAME} .

# 3. Container Registryにプッシュ
echo "📤 Container Registryにプッシュ中..."
docker push ${IMAGE_NAME}

# 4. Cloud Runにデプロイ
echo "🌐 Cloud Runにデプロイ中..."
gcloud run deploy ${SERVICE_NAME} \
  --image ${IMAGE_NAME} \
  --platform managed \
  --region ${REGION} \
  --allow-unauthenticated \
  --set-env-vars "GEMINI_API_KEY=${GEMINI_API_KEY},NOTION_API_KEY=${NOTION_API_KEY},NOTION_DATABASE_ID=${NOTION_DATABASE_ID}" \
  --memory 512Mi \
  --cpu 1 \
  --max-instances 10

echo "✅ デプロイが完了しました！"
echo "🔗 サービスURL:"
gcloud run services describe ${SERVICE_NAME} --region ${REGION} --format 'value(status.url)'
