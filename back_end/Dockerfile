# ビルドステージ
FROM golang:1.24-alpine AS builder

# 必要なパッケージをインストール
RUN apk add --no-cache git

# ワーキングディレクトリを設定
WORKDIR /app

# 依存関係ファイルをコピー
COPY go.mod go.sum ./

# 依存関係をダウンロード
RUN go mod download

# ソースコードをコピー
COPY . .

# バイナリをビルド
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main ./cmd/api

# 実行ステージ
FROM alpine:latest

# セキュリティとタイムゾーン設定
RUN apk --no-cache add ca-certificates tzdata

WORKDIR /root/

# ビルドステージからバイナリをコピー
COPY --from=builder /app/main .

# assetsディレクトリがある場合はコピー（.envは環境変数で設定するため除外）
# COPY --from=builder /app/assets ./assets

# ポートを公開（Cloud Runは環境変数PORTを使用）
EXPOSE 8080

# 環境変数のデフォルト値を設定
ENV PORT=8080

# アプリケーションを実行
CMD ["./main"]
