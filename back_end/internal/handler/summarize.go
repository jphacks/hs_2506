package handler

import (
	"encoding/json"
	"log"
	"net/http"
	"taskEcho/back_end/internal/config"
	"taskEcho/back_end/internal/service"
	"taskEcho/back_end/internal/model"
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
	
	// 2段階処理で要約とカレンダーイベント抽出
	result, err := service.GetTwoStageSummaryWithEvents(req.Text, req.Keyword, cfg.APIKey.Gemini)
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

	// Notionにページを作成
	if cfg.APIKey.Notion != "" && cfg.Notion.DatabaseID != "" {
		notionService := service.NewNotionService(cfg.APIKey.Notion, cfg.Notion.DatabaseID)
		notionPage, err := notionService.CreateSummaryPage(req.Text, req.Keyword, result.SummaryText)
		if err != nil {
			log.Printf("Notion ページ作成エラー: %v", err)
			// Notionの失敗は要約処理全体を止めない
		} else {
			log.Printf("Notion ページ作成成功: %s", notionPage.URL)
		}
	} else {
		log.Println("Notion設定が不完全のため、ページ作成をスキップ")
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
