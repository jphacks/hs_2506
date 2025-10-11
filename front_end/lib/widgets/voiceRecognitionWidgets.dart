import 'package:flutter/material.dart';
import '../providers/classProvider.dart';
import '../providers/keywordProvider.dart';
import '../models/calendar_event_proposal.dart';
import '../models/event_time.dart';
import '../services/voiceRecognitionUIService.dart';
import 'editable_calendar_event_sheet.dart';

class VoiceRecognitionWidgets {
  // 認識結果を表示するカード
  static Widget buildRecognitionCard({
    required BuildContext context,
    required List<String> recognizedTexts,
    required List<String> summarizedTexts,
    required double cardHeight,
  }) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(
                      recognizedTexts[0],
                      style: TextStyle(fontSize: 20, color: Colors.yellow),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 20),
                    Text(
                      recognizedTexts[0],
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text('閉じる'),
                ),
              ],
            );
          },
        );
      },
      child: Container(
        width: double.infinity,
        height: cardHeight,
        padding: EdgeInsets.all(20.0),
        margin: EdgeInsets.symmetric(vertical: 20.0),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(
                recognizedTexts[0],
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24, // フォントサイズを大きく
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 録音開始/停止ボタン
  static Widget buildRecordingButton({
    required BuildContext context,
    required bool isRecognizing,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      icon: Icon(
        isRecognizing ? Icons.stop : Icons.mic,
        color: Colors.black,
      ),
      label: Text(
        isRecognizing ? '停止' : '開始',
        style: TextStyle(color: Colors.black),
      ),
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: isRecognizing ? Colors.redAccent : Colors.tealAccent,
        padding: EdgeInsets.symmetric(horizontal: 45, vertical: 21),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        elevation: 10,
      ),
    );
  }

  // キーワード表示コンテナ
  static Widget buildKeywordContainer({
    required BuildContext context,
    required String keyword,
    required KeywordProvider keywordProvider,
    bool existKeyword = false, // キーワード存在フラグを追加
    required VoidCallback onKeywordSettingsPressed, // コールバック関数を追加
  }) {
    return Container(
      padding: EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            keyword,
            style: TextStyle(
              color: existKeyword ? Colors.redAccent : Colors.greenAccent,
              fontSize: 24,
              // fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 10),
          // 登録済みキーワード一覧
          if (keywordProvider.keywords.isNotEmpty)
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "登録キーワード:",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: keywordProvider.keywords
                        .map((k) => Chip(
                              label: Text(k),
                              backgroundColor: Colors.blueGrey,
                              labelStyle: TextStyle(color: Colors.white),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          SizedBox(height: 12),
          // キーワード設定ボタンを復活！
          Center(
            child: ElevatedButton.icon(
              onPressed: onKeywordSettingsPressed,
              icon: Icon(Icons.edit, color: Colors.black),
              label: Text(
                "キーワード設定",
                style: TextStyle(color: Colors.black),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // クラス選択ドロップダウン
  static Widget buildClassDropdown({
    required BuildContext context,
    required ClassProvider classProvider,
  }) {
    return DropdownButton<String>(
      hint: Text("授業を選択"),
      value: classProvider.selectedClass,
      onChanged: (String? newValue) {
        if (newValue != null) {
          classProvider.setSelectedClass(newValue);
        }
      },
      items:
          classProvider.classes.map<DropdownMenuItem<String>>((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value),
        );
      }).toList(),
    );
  }

  // 設定ボタン
  static Widget buildSettingsButton({
    required BuildContext context,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.cyanAccent,
        padding: EdgeInsets.all(16),
        shape: CircleBorder(),
        elevation: 0,
      ),
      child: Icon(
        Icons.settings,
        color: Colors.black,
      ),
    );
  }

  // 背景コンテナ（グラデーションまたは点滅）
  static Widget buildBackground({
    required bool showGradient,
    required Color backgroundColor,
    required Widget child,
  }) {
    return Stack(
      children: [
        showGradient
            ? AnimatedContainer(
                duration: Duration(milliseconds: 500),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.indigoAccent, Colors.deepPurpleAccent],
                  ),
                ),
              )
            : AnimatedContainer(
                duration: Duration(milliseconds: 500),
                color: backgroundColor,
              ),
        child,
      ],
    );
  }

  // カレンダーイベント確認用のボトムシート（編集可能）
  static void showCalendarEventBottomSheet({
    required BuildContext context,
    required CalendarEventProposal proposal,
    required VoiceRecognitionUIService uiService,
    required ValueChanged<CalendarEventProposal> onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      isDismissible: false, // 外側タップでは閉じない
      enableDrag: true, // ドラッグで閉じることは可能
      isScrollControlled: true, // 高さを自由に設定可能に
      backgroundColor: Colors.transparent, // 背景を透明にして角丸を表示
      builder: (BuildContext bottomSheetContext) {
        return EditableCalendarEventSheet(
          proposal: proposal,
          uiService: uiService,
          onConfirm: onConfirm,
        );
      },
    );
  }

  // 旧バージョン：読み取り専用のボトムシート（参考用に残す）
  static void _showReadOnlyCalendarEventBottomSheet({
    required BuildContext context,
    required CalendarEventProposal proposal,
    required VoiceRecognitionUIService uiService,
    required VoidCallback onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext bottomSheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // タイトル
                Row(
                  children: [
                    Icon(Icons.calendar_today, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'カレンダーに予定を追加しますか？',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(height: 24, thickness: 1),

                // 予定のタイトル
                _buildFieldLabel('予定名'),
                _buildFieldValue(proposal.summary),
                SizedBox(height: 16),

                // 開始日時
                _buildFieldLabel('開始日時'),
                _buildFieldValue(_formatEventTime(proposal.start)),
                SizedBox(height: 16),

                // 終了日時（存在する場合のみ表示）
                if (proposal.end != null) ...[
                  _buildFieldLabel('終了日時'),
                  _buildFieldValue(_formatEventTime(proposal.end!)),
                  SizedBox(height: 16),
                ],

                // 説明（存在する場合のみ表示）
                if (proposal.description != null) ...[
                  _buildFieldLabel('説明'),
                  _buildFieldValue(proposal.description!),
                  SizedBox(height: 16),
                ],

                // 場所（存在する場合のみ表示）
                if (proposal.location != null) ...[
                  _buildFieldLabel('場所'),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Colors.red),
                      SizedBox(width: 4),
                      Expanded(child: _buildFieldValue(proposal.location!)),
                    ],
                  ),
                  SizedBox(height: 16),
                ],

                // 参加者（存在する場合のみ表示）
                if (proposal.attendees != null &&
                    proposal.attendees!.isNotEmpty) ...[
                  _buildFieldLabel('参加者 (${proposal.attendees!.length}名)'),
                  SizedBox(height: 4),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: proposal.attendees!.map((email) {
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Icon(Icons.person, size: 16, color: Colors.blue),
                              SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  email,
                                  style: TextStyle(
                                      fontSize: 14, color: Colors.black),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  SizedBox(height: 16),
                ],

                // リマインダー（存在する場合のみ表示）
                if (proposal.reminders != null) ...[
                  _buildFieldLabel('リマインダー'),
                  SizedBox(height: 4),
                  if (proposal.reminders!.useDefault)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.notifications,
                              size: 16, color: Colors.orange),
                          SizedBox(width: 8),
                          Text(
                            'デフォルト設定を使用',
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  else if (proposal.reminders!.overrides != null &&
                      proposal.reminders!.overrides!.isNotEmpty)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children:
                            proposal.reminders!.overrides!.map((reminder) {
                          return Padding(
                            padding: EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Icon(
                                  reminder.method == 'email'
                                      ? Icons.email
                                      : Icons.notifications_active,
                                  size: 16,
                                  color: Colors.orange,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _formatReminderTime(reminder.minutes),
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.black),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  SizedBox(height: 16),
                ],

                SizedBox(height: 8),
                // ボタン
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // キャンセルボタン
                    TextButton(
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        uiService.clearEventProposal();
                      },
                      child: Text(
                        'キャンセル',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    SizedBox(width: 12),
                    // 追加ボタン
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        uiService.clearEventProposal();
                        onConfirm();
                      },
                      icon: Icon(Icons.add),
                      label: Text('追加する'),
                      style: ElevatedButton.styleFrom(
                        padding:
                            EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // EventTimeを読みやすい形式にフォーマットする関数
  static String _formatEventTime(EventTime eventTime) {
    final dateTime = eventTime.toDateTime;
    if (dateTime == null) {
      return '日時未設定';
    }

    // dateのみの場合（終日イベント）
    if (eventTime.date != null && eventTime.dateTime == null) {
      return '${dateTime.year}年${dateTime.month}月${dateTime.day}日（終日）';
    }

    // dateTimeの場合（時刻付き）
    return '${dateTime.year}年${dateTime.month}月${dateTime.day}日 ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  // フィールドラベルを構築するヘルパーメソッド
  static Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 14,
        color: Colors.grey[600],
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // フィールド値を構築するヘルパーメソッド
  static Widget _buildFieldValue(String value) {
    return Text(
      value,
      style: TextStyle(
        fontSize: 16,
        color: Colors.black87,
      ),
    );
  }

  // リマインダーの時間を読みやすい形式にフォーマットする関数
  static String _formatReminderTime(int minutes) {
    if (minutes == 0) {
      return 'イベント開始時';
    } else if (minutes < 60) {
      return '$minutes分前';
    } else if (minutes < 1440) {
      final hours = minutes ~/ 60;
      return '$hours時間前';
    } else {
      final days = minutes ~/ 1440;
      return '$days日前';
    }
  }
}
