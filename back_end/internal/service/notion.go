package service

import (
	"bytes"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"taskEcho/back_end/internal/model"
	"time"
)

type NotionService struct {
	APIKey     string
	DatabaseID string
}

func NewNotionService(apiKey, databaseID string) *NotionService {
	return &NotionService{
		APIKey:     apiKey,
		DatabaseID: databaseID,
	}
}

// CreateSummaryPage は要約をNotionページとして作成する
func (ns *NotionService) CreateSummaryPage(text, keyword, summary string) (*model.NotionCreatePageResponse, error) {
	// ページのプロパティを作成（タイトルのみ使用）
	properties := map[string]interface{}{
		"title": map[string]interface{}{
			"title": []map[string]interface{}{
				{
					"text": map[string]interface{}{
						"content": fmt.Sprintf("要約 - %s", time.Now().Format("2006-01-02 15:04")),
					},
				},
			},
		},
	}

	// ページのコンテンツ（ブロック）を作成
	children := []model.NotionBlock{
		{
			Object: "block",
			Type:   "heading_2",
			Heading2: &model.NotionHeadingBlock{
				RichText: []model.NotionRichText{
					{
						Type: "text",
						Text: &model.NotionTextContent{
							Content: "要約",
						},
					},
				},
			},
		},
		{
			Object: "block",
			Type:   "paragraph",
			Paragraph: &model.NotionParagraphBlock{
				RichText: []model.NotionRichText{
					{
						Type: "text",
						Text: &model.NotionTextContent{
							Content: summary,
						},
					},
				},
			},
		},
	}

	// キーワードがある場合は追加のセクションとして含める
	if keyword != "" {
		keywordBlocks := []model.NotionBlock{
			{
				Object: "block",
				Type:   "heading_2",
				Heading2: &model.NotionHeadingBlock{
					RichText: []model.NotionRichText{
						{
							Type: "text",
							Text: &model.NotionTextContent{
								Content: "キーワード",
							},
						},
					},
				},
			},
			{
				Object: "block",
				Type:   "paragraph",
				Paragraph: &model.NotionParagraphBlock{
					RichText: []model.NotionRichText{
						{
							Type: "text",
							Text: &model.NotionTextContent{
								Content: keyword,
							},
						},
					},
				},
			},
		}
		children = append(children, keywordBlocks...)
	}

	// 元のテキストセクションを追加
	originalTextBlocks := []model.NotionBlock{
		{
			Object: "block",
			Type:   "heading_2",
			Heading2: &model.NotionHeadingBlock{
				RichText: []model.NotionRichText{
					{
						Type: "text",
						Text: &model.NotionTextContent{
							Content: "元のテキスト",
						},
					},
				},
			},
		},
		{
			Object: "block",
			Type:   "paragraph",
			Paragraph: &model.NotionParagraphBlock{
				RichText: []model.NotionRichText{
					{
						Type: "text",
						Text: &model.NotionTextContent{
							Content: text,
						},
					},
				},
			},
		},
	}
	children = append(children, originalTextBlocks...)

	// リクエストボディを作成
	pageRequest := model.NotionCreatePageRequest{
		Parent: model.NotionParent{
			DatabaseID: ns.DatabaseID,
			Type:       "database_id",
		},
		Properties: properties,
		Children:   children,
	}

	return ns.createPage(pageRequest)
}

// createPage はNotionにページを作成する内部メソッド
func (ns *NotionService) createPage(pageRequest model.NotionCreatePageRequest) (*model.NotionCreatePageResponse, error) {
	// JSONエンコード
	jsonData, err := json.Marshal(pageRequest)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal request: %w", err)
	}

	log.Printf("Notion API リクエスト: %s", string(jsonData))

	// HTTPリクエストを作成
	req, err := http.NewRequest("POST", "https://api.notion.com/v1/pages", bytes.NewBuffer(jsonData))
	if err != nil {
		return nil, fmt.Errorf("failed to create request: %w", err)
	}

	// ヘッダーを設定
	req.Header.Set("Authorization", "Bearer "+ns.APIKey)
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Notion-Version", "2022-06-28")

	// HTTPクライアントでリクエストを送信
	client := &http.Client{
		Timeout: 30 * time.Second,
	}

	resp, err := client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("failed to send request: %w", err)
	}
	defer resp.Body.Close()

	// レスポンスをデコード
	if resp.StatusCode >= 400 {
		var errorResp model.NotionErrorResponse
		if err := json.NewDecoder(resp.Body).Decode(&errorResp); err != nil {
			return nil, fmt.Errorf("notion API error (status %d): failed to decode error response", resp.StatusCode)
		}
		return nil, fmt.Errorf("notion API error: %s (code: %s)", errorResp.Message, errorResp.Code)
	}

	var pageResp model.NotionCreatePageResponse
	if err := json.NewDecoder(resp.Body).Decode(&pageResp); err != nil {
		return nil, fmt.Errorf("failed to decode response: %w", err)
	}

	log.Printf("Notion ページ作成成功: ID=%s, URL=%s", pageResp.ID, pageResp.URL)

	return &pageResp, nil
}
