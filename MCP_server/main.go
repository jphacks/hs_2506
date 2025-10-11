package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"strings"
	"time"

	"MCP_server/models"
	"github.com/joho/godotenv"
	"github.com/mark3labs/mcp-go/mcp"
	"github.com/mark3labs/mcp-go/server"
)

// HTTPリクエスト用の構造体
type AssignmentRequest struct {
	Content string `json:"content"`
	Source  string `json:"source,omitempty"` // 授業名や科目名
}

type AssignmentResponse struct {
	Success bool                    `json:"success"`
	Event   *models.CalendarEvent   `json:"event,omitempty"`
	Error   string                  `json:"error,omitempty"`
}

func main() {
	// 環境変数を読み込み
	if err := godotenv.Load(); err != nil {
		log.Printf("Error loading .env file: %v", err)
	}

	// MCPサーバーをバックグラウンドで起動
	go startMCPServer()

	// HTTPサーバーを起動
	startHTTPServer()
}

func startMCPServer() {
	s := server.NewMCPServer(
		"TaskEcho Calendar MCP Server",
		"1.0.0",
	)

	// Tool: カレンダーイベント作成
	createEventTool := mcp.NewTool(
		"create_calendar_event",
		mcp.WithDescription("Create a calendar event from natural language input"),
		mcp.WithString("input", mcp.Required()),
		mcp.WithString("timezone"),
	)
	s.AddTool(createEventTool, createEventHandler)

	// Start server with stdio
	if err := server.ServeStdio(s); err != nil {
		log.Printf("MCP Server error: %v\n", err)
	}
}

func startHTTPServer() {
	http.HandleFunc("/health", healthHandler)
	http.HandleFunc("/parse-assignment", parseAssignmentHandler)
	http.HandleFunc("/create-calendar-event", createCalendarEventHandler)

	log.Println("HTTP Server starting on :8080")
	if err := http.ListenAndServe(":8080", nil); err != nil {
		log.Fatalf("HTTP Server error: %v", err)
	}
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
}

func parseAssignmentHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}

	var req AssignmentRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid JSON", http.StatusBadRequest)
		return
	}

	// 課題情報を解析
	event := parseAssignment(req.Content, req.Source)

	response := AssignmentResponse{
		Success: true,
		Event:   event,
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

func createCalendarEventHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}

	var req struct {
		Input    string `json:"input"`
		Timezone string `json:"timezone,omitempty"`
	}

	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid JSON", http.StatusBadRequest)
		return
	}

	if req.Timezone == "" {
		req.Timezone = "Asia/Tokyo"
	}

	event := parseSimpleEvent(req.Input, req.Timezone)

	response := AssignmentResponse{
		Success: true,
		Event:   event,
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

func createEventHandler(ctx context.Context, request mcp.CallToolRequest) (*mcp.CallToolResult, error) {
	// リクエストからパラメータを取得
	args, ok := request.Params.Arguments.(map[string]interface{})
	if !ok {
		return mcp.NewToolResultError("Invalid arguments format"), nil
	}

	input, ok := args["input"].(string)
	if !ok {
		return mcp.NewToolResultError("Input parameter is required"), nil
	}

	timezone, ok := args["timezone"].(string)
	if !ok || timezone == "" {
		timezone = "Asia/Tokyo"
	}

	// 簡単なパース
	event := parseSimpleEvent(input, timezone)

	// JSONとして返す
	eventJSON, err := json.MarshalIndent(event, "", "  ")
	if err != nil {
		return mcp.NewToolResultError(fmt.Sprintf("Failed to marshal event: %v", err)), nil
	}

	return mcp.NewToolResultText(string(eventJSON)), nil
}

func parseSimpleEvent(input, timezone string) *models.CalendarEvent {
	event := &models.CalendarEvent{
		Summary: extractSummary(input),
		Start: models.EventTime{
			DateTime: "2024-10-12T10:00:00+09:00",
			TimeZone: timezone,
		},
		End: models.EventTime{
			DateTime: "2024-10-12T11:00:00+09:00",
			TimeZone: timezone,
		},
		Reminders: models.Reminders{
			UseDefault: false,
			Overrides: []models.ReminderMethod{
				{Method: "popup", Minutes: 10},
			},
		},
	}

	if location := extractLocation(input); location != "" {
		event.Location = location
	}

	event.Description = fmt.Sprintf("元の入力: %s", input)
	return event
}

func extractSummary(input string) string {
	if strings.Contains(strings.ToLower(input), "会議") {
		return "会議"
	}
	if strings.Contains(strings.ToLower(input), "打ち合わせ") {
		return "打ち合わせ"
	}
	if strings.Contains(strings.ToLower(input), "ミーティング") {
		return "ミーティング"
	}
	
	if len(input) > 10 {
		return input[:10] + "..."
	}
	return input
}

func extractLocation(input string) string {
	if strings.Contains(strings.ToLower(input), "オフィス") {
		return "オフィス"
	}
	if strings.Contains(strings.ToLower(input), "会議室") {
		return "会議室"
	}
	if strings.Contains(strings.ToLower(input), "リモート") || strings.Contains(strings.ToLower(input), "オンライン") {
		return "オンライン"
	}
	return ""
}

// 課題情報を解析してカレンダーイベントを作成
func parseAssignment(content, source string) *models.CalendarEvent {
	// 締切日時を抽出
	deadline := extractDeadline(content)
	
	// 課題のタイトルを抽出
	title := extractAssignmentTitle(content, source)
	
	// 課題の詳細を抽出
	description := extractAssignmentDescription(content)
	
	// リマインダーの設定（課題なので複数設定）
	reminders := models.Reminders{
		UseDefault: false,
		Overrides: []models.ReminderMethod{
			{Method: "popup", Minutes: 60 * 24},     // 1日前
			{Method: "popup", Minutes: 60 * 24 * 3}, // 3日前
			{Method: "email", Minutes: 60 * 24 * 7}, // 1週間前
		},
	}

	event := &models.CalendarEvent{
		Summary:     title,
		Description: description,
		Start:       deadline,
		End:         deadline, // 課題は締切時刻のみ
		Reminders:   reminders,
	}

	return event
}

func extractDeadline(content string) models.EventTime {
	content = strings.ToLower(content)
	now := time.Now()
	
	// 日付パターンを検索
	if strings.Contains(content, "明日") {
		date := now.AddDate(0, 0, 1)
		return models.EventTime{
			DateTime: date.Format("2006-01-02T23:59:00+09:00"),
			TimeZone: "Asia/Tokyo",
		}
	}
	
	if strings.Contains(content, "来週") {
		date := now.AddDate(0, 0, 7)
		return models.EventTime{
			DateTime: date.Format("2006-01-02T23:59:00+09:00"),
			TimeZone: "Asia/Tokyo",
		}
	}
	
	// 曜日パターン
	weekdays := map[string]int{
		"月曜": 1, "月曜日": 1,
		"火曜": 2, "火曜日": 2,
		"水曜": 3, "水曜日": 3,
		"木曜": 4, "木曜日": 4,
		"金曜": 5, "金曜日": 5,
		"土曜": 6, "土曜日": 6,
		"日曜": 0, "日曜日": 0,
	}
	
	for day, target := range weekdays {
		if strings.Contains(content, day) {
			// 次の該当曜日を計算
			current := int(now.Weekday())
			daysUntil := (target - current + 7) % 7
			if daysUntil == 0 {
				daysUntil = 7 // 来週の同じ曜日
			}
			date := now.AddDate(0, 0, daysUntil)
			return models.EventTime{
				DateTime: date.Format("2006-01-02T23:59:00+09:00"),
				TimeZone: "Asia/Tokyo",
			}
		}
	}
	
	// 具体的な日付パターン（MM/DD, M月D日など）
	// 簡単な実装として1週間後をデフォルト
	defaultDate := now.AddDate(0, 0, 7)
	return models.EventTime{
		DateTime: defaultDate.Format("2006-01-02T23:59:00+09:00"),
		TimeZone: "Asia/Tokyo",
	}
}

func extractAssignmentTitle(content, source string) string {
	content = strings.TrimSpace(content)
	
	// ソース（授業名）がある場合
	if source != "" {
		if strings.Contains(strings.ToLower(content), "課題") {
			return fmt.Sprintf("%s - 課題", source)
		}
		if strings.Contains(strings.ToLower(content), "レポート") {
			return fmt.Sprintf("%s - レポート", source)
		}
		if strings.Contains(strings.ToLower(content), "宿題") {
			return fmt.Sprintf("%s - 宿題", source)
		}
		return fmt.Sprintf("%s - 課題", source)
	}
	
	// キーワードベースの抽出
	if strings.Contains(strings.ToLower(content), "レポート") {
		return "レポート課題"
	}
	if strings.Contains(strings.ToLower(content), "プレゼン") {
		return "プレゼンテーション"
	}
	if strings.Contains(strings.ToLower(content), "発表") {
		return "発表課題"
	}
	if strings.Contains(strings.ToLower(content), "試験") {
		return "試験"
	}
	
	// 最初の一文をタイトルとして使用
	lines := strings.Split(content, "\n")
	if len(lines) > 0 && len(lines[0]) > 0 {
		title := lines[0]
		if len(title) > 30 {
			title = title[:30] + "..."
		}
		return title
	}
	
	return "課題"
}

func extractAssignmentDescription(content string) string {
	// 内容をそのまま説明として使用し、メタ情報を追加
	description := fmt.Sprintf("課題内容:\n%s\n\n", content)
	description += "重要事項:\n"
	description += "- 締切に注意してください\n"
	description += "- 提出方法を確認してください\n"
	description += "- 不明点は早めに質問してください\n"
	
	return description
}
