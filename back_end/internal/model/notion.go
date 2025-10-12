package model

import "time"

// Notion API用のリクエスト構造体
type NotionCreatePageRequest struct {
	Parent     NotionParent          `json:"parent"`
	Properties map[string]interface{} `json:"properties"`
	Children   []NotionBlock         `json:"children,omitempty"`
}

type NotionParent struct {
	DatabaseID string `json:"database_id,omitempty"`
	PageID     string `json:"page_id,omitempty"`
	Type       string `json:"type"`
}

type NotionBlock struct {
	Object           string               `json:"object"`
	Type             string               `json:"type"`
	Paragraph        *NotionParagraphBlock `json:"paragraph,omitempty"`
	Heading1         *NotionHeadingBlock   `json:"heading_1,omitempty"`
	Heading2         *NotionHeadingBlock   `json:"heading_2,omitempty"`
	Heading3         *NotionHeadingBlock   `json:"heading_3,omitempty"`
	BulletedListItem *NotionListItemBlock  `json:"bulleted_list_item,omitempty"`
	NumberedListItem *NotionListItemBlock  `json:"numbered_list_item,omitempty"`
}

type NotionParagraphBlock struct {
	RichText []NotionRichText `json:"rich_text"`
}

type NotionHeadingBlock struct {
	RichText []NotionRichText `json:"rich_text"`
}

type NotionListItemBlock struct {
	RichText []NotionRichText `json:"rich_text"`
}

type NotionRichText struct {
	Type string           `json:"type"`
	Text *NotionTextContent `json:"text,omitempty"`
}

type NotionTextContent struct {
	Content string `json:"content"`
	Link    *NotionLink `json:"link,omitempty"`
}

type NotionLink struct {
	URL string `json:"url"`
}

// Notion API用のレスポンス構造体
type NotionCreatePageResponse struct {
	Object         string                 `json:"object"`
	ID             string                 `json:"id"`
	CreatedTime    time.Time              `json:"created_time"`
	LastEditedTime time.Time              `json:"last_edited_time"`
	CreatedBy      NotionUser             `json:"created_by"`
	LastEditedBy   NotionUser             `json:"last_edited_by"`
	Cover          interface{}            `json:"cover"`
	Icon           interface{}            `json:"icon"`
	Parent         NotionParent           `json:"parent"`
	Archived       bool                   `json:"archived"`
	Properties     map[string]interface{} `json:"properties"`
	URL            string                 `json:"url"`
}

type NotionUser struct {
	Object string `json:"object"`
	ID     string `json:"id"`
}

// エラーレスポンス用構造体
type NotionErrorResponse struct {
	Object  string `json:"object"`
	Status  int    `json:"status"`
	Code    string `json:"code"`
	Message string `json:"message"`
}

// 最新ページ取得用のクエリ構造体
type NotionQueryRequest struct {
	Sorts    []NotionSort `json:"sorts"`
	PageSize int          `json:"page_size"`
}

type NotionSort struct {
	Property  string `json:"property,omitempty"`
	Timestamp string `json:"timestamp,omitempty"`
	Direction string `json:"direction"`
}

// ページクエリのレスポンス構造体
type NotionQueryResponse struct {
	Object     string                     `json:"object"`
	Results    []NotionPage               `json:"results"`
	NextCursor string                     `json:"next_cursor"`
	HasMore    bool                       `json:"has_more"`
}

type NotionPage struct {
	Object         string                 `json:"object"`
	ID             string                 `json:"id"`
	CreatedTime    time.Time              `json:"created_time"`
	LastEditedTime time.Time              `json:"last_edited_time"`
	CreatedBy      NotionUser             `json:"created_by"`
	LastEditedBy   NotionUser             `json:"last_edited_by"`
	Cover          interface{}            `json:"cover"`
	Icon           interface{}            `json:"icon"`
	Parent         NotionParent           `json:"parent"`
	Archived       bool                   `json:"archived"`
	Properties     map[string]interface{} `json:"properties"`
	URL            string                 `json:"url"`
}

// ページコンテンツ取得用のレスポンス構造体
type NotionPageContentResponse struct {
	Object     string        `json:"object"`
	Results    []NotionBlock `json:"results"`
	NextCursor string        `json:"next_cursor"`
	HasMore    bool          `json:"has_more"`
}
