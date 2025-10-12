package handler

import (
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"taskEcho/back_end/internal/config"
	"taskEcho/back_end/internal/model"
	"taskEcho/back_end/internal/service"
)

// SummarizeHandler は要約リクエストを処理するハンドラー（2段階処理版）
// PUT /summarize
func SummarizeHandler(w http.ResponseWriter, r *http.Request) {
	log.Printf("受信したリクエスト: %s %s", r.Method, r.URL.Path)

	var req model.SummarizeRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		log.Printf("JSON解析エラー: %v", err)
		http.Error(w, "Invalid request", http.StatusBadRequest)
		return
	}

	log.Printf("2段階要約リクエスト - テキスト長: %d, キーワード: %s", len(req.Text), req.Keyword)

	cfg := config.New()

	// Notionから最新ページのコンテンツを取得（設定がある場合）
	var notionContent string
	var latestPageID string
	if cfg.APIKey.Notion != "" && cfg.Notion.DatabaseID != "" {
		notionService := service.NewNotionService(cfg.APIKey.Notion, cfg.Notion.DatabaseID)

		// 最新ページを取得
		latestPage, err := notionService.GetLatestPage()
		if err != nil {
			log.Printf("Notion 最新ページ取得エラー: %v", err)
			// エラーが発生しても処理は継続
		} else {
			latestPageID = latestPage.ID
			// ページのコンテンツを取得
			content, err := notionService.GetPageContent(latestPage.ID)
			if err != nil {
				log.Printf("Notion ページコンテンツ取得エラー: %v", err)
			} else {
				notionContent = content
				log.Printf("Notion 最新ページコンテンツ取得成功: PageID=%s, 長さ=%d文字", latestPageID, len(notionContent))
			}
		}
	}

	// 文字起こしデータとNotionコンテンツを統合
	combinedText := req.Text
	if notionContent != "" {
		combinedText = fmt.Sprintf("【Notionメモ】\n%s\n\n【文字起こし】\n%s", notionContent, req.Text)
		log.Printf("テキスト統合完了: 総文字数=%d", len(combinedText))
	}

	// 2段階処理で要約とカレンダーイベント抽出（統合されたテキストを使用）
	result, err := service.GetTwoStageSummaryWithEvents(combinedText, req.Keyword, cfg.APIKey.Gemini)
	if err != nil {
		log.Printf("2段階要約エラー: %v", err)
		http.Error(w, "Failed to process: "+err.Error(), http.StatusInternalServerError)
		return
	}

	log.Printf("2段階要約完了 - 要約の長さ: %d, イベント数: %d, カレンダー情報: %s",
		len(result.SummaryText), len(result.CalendarEvents),
		func() string {
			if len(result.CalendarEvents) > 0 {
				return "あり"
			}
			return "なし"
		}())

	// Notionの同じページに要約結果を追記
	if cfg.APIKey.Notion != "" && cfg.Notion.DatabaseID != "" && latestPageID != "" {
		notionService := service.NewNotionService(cfg.APIKey.Notion, cfg.Notion.DatabaseID)
		err := notionService.AppendSummaryToPage(latestPageID, req.Keyword, result.SummaryText)
		if err != nil {
			log.Printf("Notion ページへの追記エラー: %v", err)
			// Notionの失敗は要約処理全体を止めない
		} else {
			log.Printf("Notion ページへの追記成功: PageID=%s", latestPageID)
		}
	} else {
		log.Println("Notion設定が不完全、またはページIDが取得できなかったため、追記をスキップ")
	}

	// フロントエンドが期待する形式で結合したレスポンスを作成
	response := createCombinedResponse(result)

	w.Header().Set("Content-Type", "application/json")
	if err := json.NewEncoder(w).Encode(response); err != nil {
		log.Printf("レスポンス作成エラー: %v", err)
		http.Error(w, "Failed to create response", http.StatusInternalServerError)
		return
	}
}

// 2段階処理の結果を組み合わせてフロントエンド用のレスポンスを作成
func createCombinedResponse(result *service.TwoStageResult) map[string]interface{} {
	return map[string]interface{}{
		"summarized_text": result.SummaryText,
		"calendar_events": result.CalendarEvents,
	}
}
