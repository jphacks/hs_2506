package service

import (
	"bytes"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"strings"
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

// GetLatestPage は最新のページを取得する
func (ns *NotionService) GetLatestPage() (*model.NotionPage, error) {
	log.Printf("データベースID: %s", ns.DatabaseID)

	// 最新のページを取得するクエリを作成
	queryRequest := model.NotionQueryRequest{
		Sorts: []model.NotionSort{
			{
				Timestamp: "last_edited_time",
				Direction: "descending",
			},
		},
		PageSize: 5, // デバッグのため複数取得
	}

	// JSONエンコード
	jsonData, err := json.Marshal(queryRequest)
	if err != nil {
		return nil, fmt.Errorf("failed to marshal query request: %w", err)
	}

	log.Printf("Notion Query API リクエスト: %s", string(jsonData))

	// HTTPリクエストを作成
	url := fmt.Sprintf("https://api.notion.com/v1/databases/%s/query", ns.DatabaseID)
	req, err := http.NewRequest("POST", url, bytes.NewBuffer(jsonData))
	if err != nil {
		return nil, fmt.Errorf("failed to create query request: %w", err)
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
		return nil, fmt.Errorf("failed to send query request: %w", err)
	}
	defer resp.Body.Close()

	// レスポンスをデコード
	if resp.StatusCode >= 400 {
		var errorResp model.NotionErrorResponse
		if err := json.NewDecoder(resp.Body).Decode(&errorResp); err != nil {
			return nil, fmt.Errorf("notion query API error (status %d): failed to decode error response", resp.StatusCode)
		}
		return nil, fmt.Errorf("notion query API error: %s (code: %s)", errorResp.Message, errorResp.Code)
	}

	var queryResp model.NotionQueryResponse
	if err := json.NewDecoder(resp.Body).Decode(&queryResp); err != nil {
		return nil, fmt.Errorf("failed to decode query response: %w", err)
	}

	if len(queryResp.Results) == 0 {
		return nil, fmt.Errorf("no pages found in database")
	}

	log.Printf("データベース内のページ数: %d", len(queryResp.Results))

	// 全ページの情報を表示（デバッグ用）
	for i, page := range queryResp.Results {
		pageTitle := "（タイトルなし）"
		for _, propValue := range page.Properties {
			if propMap, ok := propValue.(map[string]interface{}); ok {
				if propType, ok := propMap["type"].(string); ok && propType == "title" {
					if titleArray, ok := propMap["title"].([]interface{}); ok && len(titleArray) > 0 {
						if firstTitle, ok := titleArray[0].(map[string]interface{}); ok {
							if textObj, ok := firstTitle["text"].(map[string]interface{}); ok {
								if content, ok := textObj["content"].(string); ok {
									pageTitle = content
									break
								}
							}
						}
					}
				}
			}
		}
		log.Printf("  [%d] ID=%s, タイトル=%s, 最終更新=%s",
			i, page.ID, pageTitle, page.LastEditedTime.Format("2006-01-02 15:04:05"))
	}

	latestPage := &queryResp.Results[0]

	// デバッグ用：プロパティの構造を確認
	log.Printf("ページのプロパティ一覧:")
	for propName, propValue := range latestPage.Properties {
		propJSON, _ := json.Marshal(propValue)
		log.Printf("  - %s: %s", propName, string(propJSON))
	}

	// ページのタイトルを取得してログ出力
	pageTitle := "（タイトルなし）"

	// 全てのプロパティを探索してtitleタイプのものを見つける
	for propName, propValue := range latestPage.Properties {
		if propMap, ok := propValue.(map[string]interface{}); ok {
			if propType, ok := propMap["type"].(string); ok && propType == "title" {
				if titleArray, ok := propMap["title"].([]interface{}); ok && len(titleArray) > 0 {
					if firstTitle, ok := titleArray[0].(map[string]interface{}); ok {
						if textObj, ok := firstTitle["text"].(map[string]interface{}); ok {
							if content, ok := textObj["content"].(string); ok {
								pageTitle = content
								log.Printf("タイトルプロパティ名: %s", propName)
								break
							}
						}
					}
				}
			}
		}
	}

	// 旧コード（互換性のため残す）
	if pageTitle == "（タイトルなし）" {
		if titleProp, ok := latestPage.Properties["title"].(map[string]interface{}); ok {
			if titleArray, ok := titleProp["title"].([]interface{}); ok && len(titleArray) > 0 {
				if firstTitle, ok := titleArray[0].(map[string]interface{}); ok {
					if textObj, ok := firstTitle["text"].(map[string]interface{}); ok {
						if content, ok := textObj["content"].(string); ok {
							pageTitle = content
						}
					}
				}
			}
		}
	}

	log.Printf("最新ページ取得成功: ID=%s, タイトル=%s, 最終更新=%s",
		latestPage.ID, pageTitle, latestPage.LastEditedTime.Format("2006-01-02 15:04:05"))

	return latestPage, nil
}

// GetPageContent はページのコンテンツを取得する
func (ns *NotionService) GetPageContent(pageID string) (string, error) {
	// HTTPリクエストを作成
	url := fmt.Sprintf("https://api.notion.com/v1/blocks/%s/children", pageID)
	req, err := http.NewRequest("GET", url, nil)
	if err != nil {
		return "", fmt.Errorf("failed to create content request: %w", err)
	}

	// ヘッダーを設定
	req.Header.Set("Authorization", "Bearer "+ns.APIKey)
	req.Header.Set("Notion-Version", "2022-06-28")

	// HTTPクライアントでリクエストを送信
	client := &http.Client{
		Timeout: 30 * time.Second,
	}

	resp, err := client.Do(req)
	if err != nil {
		return "", fmt.Errorf("failed to send content request: %w", err)
	}
	defer resp.Body.Close()

	// レスポンスをデコード
	if resp.StatusCode >= 400 {
		var errorResp model.NotionErrorResponse
		if err := json.NewDecoder(resp.Body).Decode(&errorResp); err != nil {
			return "", fmt.Errorf("notion content API error (status %d): failed to decode error response", resp.StatusCode)
		}
		return "", fmt.Errorf("notion content API error: %s (code: %s)", errorResp.Message, errorResp.Code)
	}

	var contentResp model.NotionPageContentResponse
	if err := json.NewDecoder(resp.Body).Decode(&contentResp); err != nil {
		return "", fmt.Errorf("failed to decode content response: %w", err)
	}

	log.Printf("ページコンテンツ取得: ブロック数=%d", len(contentResp.Results))

	// デバッグ用：各ブロックのタイプと内容をログ出力
	blockTypes := make(map[string]int)
	for i, block := range contentResp.Results {
		blockTypes[block.Type]++

		// 最初の3ブロックの詳細を出力
		if i < 3 {
			blockJSON, _ := json.Marshal(block)
			log.Printf("ブロック[%d] タイプ=%s: %s", i, block.Type, string(blockJSON))
		}
	}
	log.Printf("ブロックタイプの内訳: %v", blockTypes)

	// コンテンツを結合して返す
	var texts []string
	for _, block := range contentResp.Results {
		switch block.Type {
		case "paragraph":
			if block.Paragraph != nil {
				for _, richText := range block.Paragraph.RichText {
					if richText.Text != nil {
						texts = append(texts, richText.Text.Content)
					}
				}
			}
		case "heading_1":
			if block.Heading1 != nil {
				for _, richText := range block.Heading1.RichText {
					if richText.Text != nil {
						texts = append(texts, "\n## "+richText.Text.Content+"\n")
					}
				}
			}
		case "heading_2":
			if block.Heading2 != nil {
				for _, richText := range block.Heading2.RichText {
					if richText.Text != nil {
						texts = append(texts, "\n### "+richText.Text.Content+"\n")
					}
				}
			}
		case "heading_3":
			if block.Heading3 != nil {
				for _, richText := range block.Heading3.RichText {
					if richText.Text != nil {
						texts = append(texts, "\n#### "+richText.Text.Content+"\n")
					}
				}
			}
		case "bulleted_list_item":
			if block.BulletedListItem != nil {
				for _, richText := range block.BulletedListItem.RichText {
					if richText.Text != nil {
						texts = append(texts, "• "+richText.Text.Content)
					}
				}
			}
		case "numbered_list_item":
			if block.NumberedListItem != nil {
				for _, richText := range block.NumberedListItem.RichText {
					if richText.Text != nil {
						texts = append(texts, richText.Text.Content)
					}
				}
			}
		}
	}

	content := strings.Join(texts, "\n")
	log.Printf("ページコンテンツ取得完了: ブロック数=%d, テキスト長=%d", len(contentResp.Results), len(content))

	// デバッグ用：取得したテキストの最初の200文字を表示
	if len(content) > 0 {
		preview := content
		if len(preview) > 200 {
			preview = preview[:200] + "..."
		}
		log.Printf("取得内容のプレビュー: %s", preview)
	} else {
		log.Printf("警告: ページからテキストが取得できませんでした")
	}

	return content, nil
}

// AppendSummaryToPage は既存のページに要約結果を追記する
func (ns *NotionService) AppendSummaryToPage(pageID string, keyword, summary string) error {
	// 追記するブロックを作成
	blocks := []model.NotionBlock{
		{
			Object: "block",
			Type:   "heading_2",
			Heading2: &model.NotionHeadingBlock{
				RichText: []model.NotionRichText{
					{
						Type: "text",
						Text: &model.NotionTextContent{
							Content: fmt.Sprintf("要約 - %s", time.Now().Format("2006-01-02 15:04")),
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

	// キーワードがある場合は追加
	if keyword != "" {
		keywordBlocks := []model.NotionBlock{
			{
				Object: "block",
				Type:   "heading_3",
				Heading3: &model.NotionHeadingBlock{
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
		blocks = append(blocks, keywordBlocks...)
	}

	// リクエストボディを作成
	requestBody := map[string]interface{}{
		"children": blocks,
	}

	// JSONエンコード
	jsonData, err := json.Marshal(requestBody)
	if err != nil {
		return fmt.Errorf("failed to marshal request: %w", err)
	}

	log.Printf("Notion ブロック追記 API リクエスト: %s", string(jsonData))

	// HTTPリクエストを作成
	url := fmt.Sprintf("https://api.notion.com/v1/blocks/%s/children", pageID)
	req, err := http.NewRequest("PATCH", url, bytes.NewBuffer(jsonData))
	if err != nil {
		return fmt.Errorf("failed to create request: %w", err)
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
		return fmt.Errorf("failed to send request: %w", err)
	}
	defer resp.Body.Close()

	// レスポンスをデコード
	if resp.StatusCode >= 400 {
		var errorResp model.NotionErrorResponse
		if err := json.NewDecoder(resp.Body).Decode(&errorResp); err != nil {
			return fmt.Errorf("notion API error (status %d): failed to decode error response", resp.StatusCode)
		}
		return fmt.Errorf("notion API error: %s (code: %s)", errorResp.Message, errorResp.Code)
	}

	log.Printf("Notion ページへの追記成功: PageID=%s", pageID)

	return nil
}
