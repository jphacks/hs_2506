package models

// GoogleカレンダーAPIに必要な構造体
type CalendarEvent struct {
	Summary     string    `json:"summary"`
	Description string    `json:"description,omitempty"`
	Start       EventTime `json:"start"`
	End         EventTime `json:"end"`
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