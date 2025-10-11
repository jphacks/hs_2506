package model

// API リクエスト用構造体
type SummarizeRequest struct {
	Text    string `json:"text"`
	Keyword string `json:"keyword"`
}

// Gemini APIリクエスト用構造体
type GeminiRequest struct {
	Contents []Contents `json:"contents"`
}

type Contents struct {
	Parts []Parts `json:"parts"`
}

type Parts struct {
	Text string `json:"text"`
}

// Gemini APIレスポンス用構造体
type GeminiResponse struct {
	Candidates []Candidate `json:"candidates"`
}

type Candidate struct {
	Content Content `json:"content"`
}

type Content struct {
	Parts []ResponsePart `json:"parts"`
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

type ResponsePart struct {
	SummarizedText    string `json:"summarized_text"`
	Keyword string `json:"keyword"`
	Summary     string    `json:"summary"`
	Description string    `json:"description"`
	Start       EventTime `json:"start"`
	End         EventTime `json:"end"`
	Location    string    `json:"location"`
	Attendees   []string  `json:"attendees"`
	Reminders   Reminders `json:"reminders"`
}
