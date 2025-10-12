import 'package:flutter/material.dart';
import '../providers/classProvider.dart';
import '../providers/keywordProvider.dart';
import '../models/calendar_event_proposal.dart';
import '../services/voiceRecognitionUIService.dart';
import 'editable_calendar_event_sheet.dart';

class VoiceRecognitionWidgets {
  // 認識結果を表示するシンプルなカード
  static Widget buildRecognitionCard({
    required BuildContext context,
    required List<String> recognizedTexts,
    required List<String> summarizedTexts,
    required double cardHeight,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: Text(
        recognizedTexts[0].isEmpty ? '音声認識結果がここに表示されます' : recognizedTexts[0],
        style: TextStyle(
          color: Colors.black87,
          fontSize: 16,
          height: 1.5,
        ),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  // シンプルな録音ボタン（大きめ、中央配置向け）
  static Widget buildRecordingButton({
    required BuildContext context,
    required bool isRecognizing,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isRecognizing ? Colors.red[400] : Colors.blue[500],
        ),
        child: Icon(
          isRecognizing ? Icons.stop_rounded : Icons.mic_rounded,
          size: 56,
          color: Colors.white,
        ),
      ),
    );
  }

  // キーワード表示（シンプルなチップス表示）
  static Widget buildKeywordContainer({
    required BuildContext context,
    required String keyword,
    required KeywordProvider keywordProvider,
    bool existKeyword = false,
    required VoidCallback onKeywordSettingsPressed,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: existKeyword ? Colors.orange[300]! : Colors.grey[300]!,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'キーワード',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              TextButton.icon(
                onPressed: onKeywordSettingsPressed,
                icon: Icon(Icons.edit_outlined, size: 16),
                label: Text('編集'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blue[600],
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (keywordProvider.keywords.isEmpty)
            Text(
              'キーワードを設定してください',
              style: TextStyle(color: Colors.grey[400]),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: keywordProvider.keywords
                  .map((k) => Chip(
                        label: Text(k),
                        backgroundColor: Colors.blue[50],
                        labelStyle: TextStyle(color: Colors.blue[700]),
                        side: BorderSide.none,
                      ))
                  .toList(),
            ),
          if (existKeyword) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.notifications_active,
                    color: Colors.orange, size: 16),
                const SizedBox(width: 4),
                Text(
                  '検出: $keyword',
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // クラス選択ドロップダウン（シンプル）
  static Widget buildClassDropdown({
    required BuildContext context,
    required ClassProvider classProvider,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.school_outlined, color: Colors.grey[600], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                hint: Text("授業を選択", style: TextStyle(color: Colors.grey[600])),
                // 選択中のテキストのスタイル（ここで色を変更）
                style: TextStyle(color: Colors.blue[700], fontSize: 16),
                // ドロップダウンのポップアップ背景色を黒にする（ポップ時は背景黒、テキストは白に）
                dropdownColor: Colors.black,
                // 選択時に表示されるウィジェットをカスタムして、非ポップ状態では黒いテキストにする
                selectedItemBuilder: (BuildContext context) {
                  return classProvider.classes.map<Widget>((String value) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(value,
                          style: TextStyle(color: Colors.black, fontSize: 16)),
                    );
                  }).toList();
                },
                value: classProvider.selectedClass,
                isExpanded: true,
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    classProvider.setSelectedClass(newValue);
                  }
                },
                items: classProvider.classes
                    .map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    // ドロップダウン内の各アイテムのテキスト色を白に変更
                    child: Text(value, style: TextStyle(color: Colors.white)),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 設定ボタン（シンプル）
  static Widget buildSettingsButton({
    required BuildContext context,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(Icons.settings_outlined),
      iconSize: 28,
      color: Colors.grey[700],
    );
  }

  // カレンダーイベント確認用のボトムシート
  static void showCalendarEventBottomSheet({
    required BuildContext context,
    required CalendarEventProposal proposal,
    required VoiceRecognitionUIService uiService,
    required ValueChanged<CalendarEventProposal> onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext bottomSheetContext) {
        return EditableCalendarEventSheet(
          proposal: proposal,
          uiService: uiService,
          onConfirm: onConfirm,
        );
      },
    );
  }
}
