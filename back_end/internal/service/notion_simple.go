// より簡単なNotionページ作成の代替案（プロパティなし）
func (ns *NotionService) CreateSimplePage(text, keyword, summary string) (*model.NotionCreatePageResponse, error) {
	// プロパティを使わず、コンテンツのみでページを作成
	children := []model.NotionBlock{
		{
			Object: "block",
			Type:   "heading_1",
			Heading1: &model.NotionHeadingBlock{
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

	// プロパティなしでリクエストを作成
	pageRequest := model.NotionCreatePageRequest{
		Parent: model.NotionParent{
			DatabaseID: ns.DatabaseID,
			Type:       "database_id",
		},
		Properties: map[string]interface{}{}, // 空のプロパティ
		Children:   children,
	}

	return ns.createPage(pageRequest)
}
