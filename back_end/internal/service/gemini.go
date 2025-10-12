package service

import (
	"context"
	"encoding/json"
	"fmt"
	"regexp"
	"time"

	"google.golang.org/genai"
)

// 2段階処理の結果を格納する構造体
type TwoStageResult struct {
	SummaryText    string          `json:"summary_text"`
	CalendarEvents []CalendarEvent `json:"calendar_events"`
}

type CalendarEvent struct {
	Summary     string    `json:"summary,omitempty"`
	Description string    `json:"description,omitempty"`
	Start       EventTime `json:"start,omitempty"`
	End         EventTime `json:"end,omitempty"`
	Location    string    `json:"location,omitempty"`
	Attendees   []string  `json:"attendees,omitempty"`
	Reminders   Reminders `json:"reminders,omitempty"`
}

type EventTime struct {
	DateTime string `json:"dateTime,omitempty"`
	Date     string `json:"date,omitempty"`
	TimeZone string `json:"timeZone,omitempty"`
}

type Reminders struct {
	UseDefault bool             `json:"useDefault"`
	Overrides  []ReminderMethod `json:"overrides,omitempty"`
}

type ReminderMethod struct {
	Method  string `json:"method"`
	Minutes int    `json:"minutes"`
}

// Gemini APIで要約を取得する（公式SDKドキュメント準拠）
func GetSummaryFromGeminiWithKey(text, keyword, apiKey string) (string, error) {
	if apiKey == "" {
		return "", fmt.Errorf("GEMINI_API_KEY is not set")
	}

	ctx := context.Background()
	client, err := genai.NewClient(ctx, &genai.ClientConfig{
		APIKey:  apiKey,
		Backend: genai.BackendGeminiAPI,
	})
	if err != nil {
		return "", fmt.Errorf("failed to create Gemini client: %v", err)
	}

	prompt := fmt.Sprintf(`以下の文を%sについて要約してください: %s 

また、タスクや予定を抽出できる場合、以下のJSON形式のCalendarEvent構造体に合わせて返してください:

{
  "summary": "イベントのタイトル",
  "description": "イベントの詳細説明",
  "start": {
    "dateTime": "2025-10-11T09:00:00+09:00",
    "timeZone": "Asia/Tokyo"
  },
  "end": {
    "dateTime": "2025-10-11T10:00:00+09:00", 
    "timeZone": "Asia/Tokyo"
  },
  "location": "場所（あれば）",
  "attendees": ["参加者のメールアドレス"],
  "reminders": {
    "useDefault": false,
    "overrides": [
      {
        "method": "email",
        "minutes": 15
      }
    ]
  }
}

複数のイベントがある場合は配列で返してください。`, keyword, text)
	result, err := client.Models.GenerateContent(
		ctx,
		"gemini-2.5-flash",
		genai.Text(prompt),
		nil,
	)
	if err != nil {
		return "", fmt.Errorf("failed to generate content: %v", err)
	}

	return result.Text(), nil
}

// 第2段階：要約からカレンダーイベント抽出
func extractCalendarEvents(ctx context.Context, client *genai.Client, summaryText, originalText, keyword string) ([]CalendarEvent, error) {
	now := time.Now().In(time.FixedZone("JST", 9*60*60))
	prompt := fmt.Sprintf(`以下の要約文から、スケジュールやタスクを抽出してCalendarEventのJSON配列形式で返してください。

要約: %s
元のテキスト: %s
キーワード: %s

出力形式: JSON配列のみ（他のテキストは不要）

[
  {
    "summary": "イベントのタイトル",
    "description": "イベントの詳細説明",
    "start": {
      "dateTime": "2025-10-12T14:00:00+09:00",
      "timeZone": "Asia/Tokyo"
    },
    "end": {
      "dateTime": "2025-10-12T15:00:00+09:00", 
      "timeZone": "Asia/Tokyo"
    },
    "location": "場所（あれば）",
    "attendees": ["参加者"],
    "reminders": {
      "useDefault": false,
      "overrides": [{"method": "email", "minutes": 15}]
    }
  }
]

注意: 現在の時刻は%sです。`, summaryText, originalText, keyword, now.Format("2006-01-02 15:04:05"))

	result, err := client.Models.GenerateContent(
		ctx,
		"gemini-2.5-flash",
		genai.Text(prompt),
		nil,
	)
	if err != nil {
		return nil, err
	}

	// JSON配列を直接抽出してパース
	responseText := result.Text()
	jsonRegex := regexp.MustCompile(`\[[\s\S]*\]`)
	jsonMatch := jsonRegex.FindString(responseText)

	if jsonMatch == "" {
		return []CalendarEvent{}, nil
	}

	var calendarEvents []CalendarEvent
	if err := json.Unmarshal([]byte(jsonMatch), &calendarEvents); err != nil {
		return []CalendarEvent{}, fmt.Errorf("failed to parse JSON response: %v", err)
	}

	return calendarEvents, nil
}

// 2段階処理でテキストを要約し、カレンダーイベントを抽出
func GetTwoStageSummaryWithEvents(text, keyword, apiKey string) (*TwoStageResult, error) {
	if apiKey == "" {
		return nil, fmt.Errorf("GEMINI_API_KEY is not set")
	}

	ctx := context.Background()
	client, err := genai.NewClient(ctx, &genai.ClientConfig{
		APIKey:  apiKey,
		Backend: genai.BackendGeminiAPI,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to create Gemini client: %v", err)
	}

	// 第1段階：要約生成とカレンダー情報有無の判定
	firstResult, err := generateSummaryWithCalendarCheck(ctx, client, text, keyword)
	if err != nil {
		return nil, fmt.Errorf("failed to generate summary: %v", err)
	}

	// カレンダー情報がない場合は要約のみで完了
	if !firstResult.HasCalendarEvents {
		return &TwoStageResult{
			SummaryText:    firstResult.SummaryText,
			CalendarEvents: []CalendarEvent{}, // 空の配列
		}, nil
	}

	// 第2段階：カレンダーイベント抽出（カレンダー情報がある場合のみ）
	calendarEvents, err := extractCalendarEvents(ctx, client, firstResult.SummaryText, text, keyword)
	if err != nil {
		// カレンダー抽出に失敗した場合でも要約は返す
		return &TwoStageResult{
			SummaryText:    firstResult.SummaryText,
			CalendarEvents: []CalendarEvent{},
		}, nil
	}

	return &TwoStageResult{
		SummaryText:    firstResult.SummaryText,
		CalendarEvents: calendarEvents,
	}, nil
}

// 第1段階の結果構造体
type FirstStageResult struct {
	SummaryText       string `json:"summary_text"`
	HasCalendarEvents bool   `json:"has_calendar_events"`
	Reason            string `json:"reason,omitempty"`
}

// 第1段階：要約生成とカレンダー情報有無の判定
func generateSummaryWithCalendarCheck(ctx context.Context, client *genai.Client, text, keyword string) (*FirstStageResult, error) {
	prompt := fmt.Sprintf(`以下のテキストを%sに関して簡潔に要約してください（200文字以内）。【Notionメモ】を少し優先してください。
また、このテキストにカレンダーに追加すべきスケジュールやイベント情報が含まれているかを判定してください。

テキスト: %s

要約のポイント：
- 主要な内容と目的
- 重要な日時と場所（もしあれば）
- 参加者（もしあれば）
- 必要に応じてアクションアイテム

カレンダー情報の判定基準：
- 具体的な日時が含まれている
- 会議、打ち合わせ、イベントなどの予定がある
- スケジュールや期限が明記されている

レスポンス形式（JSON）:
{
  "summary_text": "要約内容（200文字以内）",
  "has_calendar_events": true/false,
  "reason": "判定理由"
}`, keyword, text)

	result, err := client.Models.GenerateContent(
		ctx,
		"gemini-2.5-flash",
		genai.Text(prompt),
		nil,
	)
	if err != nil {
		return nil, err
	}

	// JSONを抽出してパース
	responseText := result.Text()
	jsonRegex := regexp.MustCompile(`\{[\s\S]*?\}`)
	jsonMatch := jsonRegex.FindString(responseText)

	if jsonMatch == "" {
		// JSONが見つからない場合はテキストのみの要約として扱う
		return &FirstStageResult{
			SummaryText:       responseText,
			HasCalendarEvents: false,
			Reason:            "JSON形式での応答なし",
		}, nil
	}

	var firstStageResult FirstStageResult
	if err := json.Unmarshal([]byte(jsonMatch), &firstStageResult); err != nil {
		// JSONパースに失敗した場合もテキストのみとして扱う
		return &FirstStageResult{
			SummaryText:       responseText,
			HasCalendarEvents: false,
			Reason:            "JSON解析失敗",
		}, nil
	}

	return &firstStageResult, nil
}

// 第1段階：要約生成
func generateSummary(ctx context.Context, client *genai.Client, text, keyword string) (string, error) {
	prompt := fmt.Sprintf(`以下のテキストを%sに関して簡潔に要約してください（200文字以内）。

テキスト: %s

要約のポイント：
- 主要な内容と目的
- 重要な日時と場所
- 参加者
- 必要に応じてアクションアイテム

簡潔で読みやすい要約を生成してください。`, keyword, text)

	result, err := client.Models.GenerateContent(
		ctx,
		"gemini-2.5-flash",
		genai.Text(prompt),
		nil,
	)
	if err != nil {
		return "", err
	}

	return result.Text(), nil
}
