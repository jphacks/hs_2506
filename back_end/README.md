## API

### POST /summarize
- 概要: テキストを要約します
- リクエストボディ:
  ```json
  {
    "text": "要約したい文章",
    "keyword": "キーワード（任意）"
  }
  ```
- レスポンス:
  ```json
  {
    "summarized_text": "要約結果"
  }
  ```

### 環境変数
- `assets/.env` に以下の環境変数を設定
  - `GEMINI_API_KEY`: Gemini APIキー（必須）
  - `NOTION_API_KEY`: Notionインテグレーションのトークン（オプション）
  - `NOTION_DATABASE_ID`: Notionデータベース ID（オプション）

### Notion連携について
POST /summarize のリクエスト時に、自動的にNotionデータベースにページが作成されます。
- 要約結果と元のテキストがNotionページとして保存される
- キーワードがある場合はタグとして設定される
- Notion設定が不完全な場合は要約処理のみ実行される

### サーバー起動方法
```sh
cd back_end/cmd/api
go run main.go
```

---

今後追加予定のAPI:
- GET  /health           : ヘルスチェック
