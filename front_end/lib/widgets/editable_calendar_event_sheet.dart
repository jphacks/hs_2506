import 'package:flutter/material.dart';
import '../models/calendar_event_proposal.dart';
// imports removed: event_time and reminder were unused
import '../services/voiceRecognitionUIService.dart';

/// 編集可能なカレンダーイベント確認用ボトムシート
class EditableCalendarEventSheet extends StatefulWidget {
  final CalendarEventProposal proposal;
  final VoiceRecognitionUIService uiService;
  final VoidCallback onConfirm;

  const EditableCalendarEventSheet({
    Key? key,
    required this.proposal,
    required this.uiService,
    required this.onConfirm,
  }) : super(key: key);

  @override
  _EditableCalendarEventSheetState createState() =>
      _EditableCalendarEventSheetState();
}

class _EditableCalendarEventSheetState
    extends State<EditableCalendarEventSheet> {
  late TextEditingController _summaryController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;
  late DateTime _startDateTime;
  late DateTime? _endDateTime;

  @override
  void initState() {
    super.initState();

    // コントローラーの初期化
    _summaryController = TextEditingController(text: widget.proposal.summary);
    _descriptionController = TextEditingController(
      text: widget.proposal.description ?? '',
    );
    _locationController = TextEditingController(
      text: widget.proposal.location ?? '',
    );

    // 日時の初期化
    _startDateTime = widget.proposal.start.toDateTime ?? DateTime.now();
    _endDateTime = widget.proposal.end?.toDateTime;
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // 日時選択ダイアログを表示
  Future<void> _selectDateTime(bool isStart) async {
    final DateTime initialDate =
        isStart ? _startDateTime : (_endDateTime ?? _startDateTime);

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDate),
      );

      if (pickedTime != null) {
        final newDateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );

        setState(() {
          if (isStart) {
            _startDateTime = newDateTime;
            // 開始時刻が終了時刻より後になった場合、終了時刻を調整
            if (_endDateTime != null && newDateTime.isAfter(_endDateTime!)) {
              _endDateTime = newDateTime.add(Duration(hours: 1));
            }
          } else {
            _endDateTime = newDateTime;
          }
        });
      }
    }
  }

  // 日時を読みやすい形式にフォーマット
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.year}年${dateTime.month}月${dateTime.day}日 ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  // リマインダーの時間を読みやすい形式にフォーマット
  String _formatReminderTime(int minutes) {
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

  @override
  Widget build(BuildContext context) {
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
            // ヘッダー
            Row(
              children: [
                Icon(Icons.edit_calendar, color: Colors.blue),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'カレンダー予定の編集',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 24, thickness: 1),

            // 予定名（編集可能）
            Text(
              '予定名',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _summaryController,
              style: TextStyle(
                color: Colors.black, // 入力する文字の色を黒に設定
                fontSize: 16,
              ),
              decoration: InputDecoration(
                hintText: '予定のタイトルを入力',
                hintStyle: TextStyle(color: Colors.grey),
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            SizedBox(height: 16),

            // 開始日時
            Text(
              '開始日時',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            InkWell(
              onTap: () => _selectDateTime(true),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[400]!),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, size: 20, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _formatDateTime(_startDateTime),
                        style: TextStyle(fontSize: 16, color: Colors.black),
                      ),
                    ),
                    Icon(Icons.arrow_drop_down, color: Colors.grey),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),

            // 終了日時
            Text(
              '終了日時',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            InkWell(
              onTap: () => _selectDateTime(false),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[400]!),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, size: 20, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _endDateTime != null
                            ? _formatDateTime(_endDateTime!)
                            : '終了時刻を設定',
                        style: TextStyle(
                          fontSize: 16,
                          color: _endDateTime != null
                              ? Colors.black
                              : Colors.black54,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_drop_down, color: Colors.grey),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),

            // 説明（編集可能）
            Text(
              '説明',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              style: TextStyle(
                color: Colors.black, // 入力する文字の色を黒に設定
                fontSize: 16,
              ),
              decoration: InputDecoration(
                hintText: '予定の説明を入力（任意）',
                hintStyle: TextStyle(color: Colors.black54),
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            SizedBox(height: 16),

            // 場所（編集可能）
            Text(
              '場所',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _locationController,
              style: TextStyle(
                color: Colors.black, // 入力する文字の色を黒に設定
                fontSize: 16,
              ),
              decoration: InputDecoration(
                hintText: '場所を入力（任意）',
                hintStyle: TextStyle(color: Colors.black54),
                prefixIcon: Icon(Icons.location_on, color: Colors.red),
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            SizedBox(height: 16),

            // 参加者（存在する場合のみ表示）
            if (widget.proposal.attendees != null &&
                widget.proposal.attendees!.isNotEmpty) ...[
              Text(
                '参加者 (${widget.proposal.attendees!.length}名)',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.proposal.attendees!.map((email) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(Icons.person, size: 16, color: Colors.blue),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              email,
                              style: TextStyle(fontSize: 14, color: Colors.black),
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
            if (widget.proposal.reminders != null) ...[
              Text(
                'リマインダー',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8),
              if (widget.proposal.reminders!.useDefault)
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notifications, size: 16, color: Colors.orange),
                      SizedBox(width: 8),
                      Text(
                        'デフォルト設定を使用',
                        style: TextStyle(fontSize: 14, color: Colors.black),
                      ),
                    ],
                  ),
                )
              else if (widget.proposal.reminders!.overrides != null &&
                  widget.proposal.reminders!.overrides!.isNotEmpty)
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children:
                        widget.proposal.reminders!.overrides!.map((reminder) {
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
                                style: TextStyle(fontSize: 14, color: Colors.black),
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
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.uiService.clearEventProposal();
                  },
                  child: Text(
                    'キャンセル',
                    style: TextStyle(fontSize: 16, color: Colors.black),
                  ),
                ),
                SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    // 編集された内容で保存
                    Navigator.pop(context);
                    widget.uiService.clearEventProposal();
                    widget.onConfirm();
                  },
                  icon: Icon(Icons.add),
                  label: Text('追加する', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
