import 'package:flutter/material.dart';
import '../models/calendar_event_proposal.dart';
import '../models/event_time.dart';
import '../models/reminder.dart';
import '../services/voiceRecognitionUIService.dart';

/// 編集可能なカレンダーイベント確認用ボトムシート
class EditableCalendarEventSheet extends StatefulWidget {
  final CalendarEventProposal proposal;
  final VoiceRecognitionUIService uiService;
  final ValueChanged<CalendarEventProposal> onConfirm;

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
  late TextEditingController _newAttendeeController;
  late DateTime _startDateTime;
  late DateTime? _endDateTime;

  // 参加者とリマインダーをローカルで管理
  final List<String> _attendees = [];
  late bool _useDefaultReminders;
  final List<_ReminderEntry> _customReminders = [];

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
    _newAttendeeController = TextEditingController();

    // 参加者をコピー
    if (widget.proposal.attendees != null) {
      _attendees.addAll(widget.proposal.attendees!);
    }

    // 日時の初期化
    _startDateTime = widget.proposal.start.toDateTime ?? DateTime.now();
    _endDateTime = widget.proposal.end?.toDateTime;

    // リマインダーの初期化
    _useDefaultReminders = widget.proposal.reminders?.useDefault ?? true;
    if (widget.proposal.reminders?.overrides != null) {
      for (final reminder in widget.proposal.reminders!.overrides!) {
        _customReminders.add(
          _ReminderEntry(
            method: reminder.method,
            minutes: reminder.minutes,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _newAttendeeController.dispose();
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

            // 参加者編集セクション
            Text(
              '参加者 (${_attendees.length}名)',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            // 参加者リスト
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _attendees.asMap().entries.map((entry) {
                final index = entry.key;
                final email = entry.value;
                return Chip(
                  label: Text(
                    email,
                    style: TextStyle(fontSize: 12),
                  ),
                  deleteIcon: Icon(Icons.close, size: 16),
                  onDeleted: () {
                    setState(() {
                      _attendees.removeAt(index);
                    });
                  },
                  backgroundColor: Colors.blue[50],
                );
              }).toList(),
            ),
            SizedBox(height: 8),
            // 参加者追加フォーム
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newAttendeeController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(color: Colors.black, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: '参加者のメールアドレス',
                      hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      prefixIcon: Icon(Icons.person_add, size: 20),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addAttendee,
                  child: Text('追加'),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),

            SizedBox(height: 16),

            // リマインダー編集セクション
            Text(
              'リマインダー',
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('デフォルト設定を使用'),
              value: _useDefaultReminders,
              onChanged: (value) {
                setState(() {
                  _useDefaultReminders = value;
                });
              },
            ),
            if (!_useDefaultReminders) ...[
              // カスタムリマインダーリスト
              Column(
                children: _customReminders.asMap().entries.map((entry) {
                  final index = entry.key;
                  final reminder = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            value: reminder.method,
                            decoration: InputDecoration(
                              labelText: '方法',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 8),
                              isDense: true,
                            ),
                            items: [
                              DropdownMenuItem(
                                  value: 'popup', child: Text('ポップアップ')),
                              DropdownMenuItem(
                                  value: 'email', child: Text('メール')),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _customReminders[index] = _ReminderEntry(
                                    method: value,
                                    minutes: reminder.minutes,
                                  );
                                });
                              }
                            },
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: TextEditingController(
                                text: reminder.minutes.toString())
                              ..selection = TextSelection.fromPosition(
                                TextPosition(
                                    offset: reminder.minutes.toString().length),
                              ),
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: Colors.black),
                            decoration: InputDecoration(
                              labelText: '分前',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 8),
                              isDense: true,
                            ),
                            onChanged: (value) {
                              final minutes = int.tryParse(value);
                              if (minutes != null && minutes >= 0) {
                                _customReminders[index] = _ReminderEntry(
                                  method: reminder.method,
                                  minutes: minutes,
                                );
                              }
                            },
                          ),
                        ),
                        SizedBox(width: 4),
                        IconButton(
                          icon: Icon(Icons.delete,
                              color: Colors.redAccent, size: 20),
                          padding: EdgeInsets.all(4),
                          constraints: BoxConstraints(),
                          onPressed: () {
                            setState(() {
                              _customReminders.removeAt(index);
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              /* SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addReminder,
                  icon: Icon(Icons.add_alert),
                  label: Text('リマインダーを追加'),
                ),
              ), */
            ],
            SizedBox(height: 16),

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
                    _handleConfirm();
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

  // 参加者を追加
  void _addAttendee() {
    final email = _newAttendeeController.text.trim();
    if (email.isEmpty) {
      return;
    }
    // 簡易メールバリデーション
    if (!_isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('正しいメールアドレスを入力してね！')),
      );
      return;
    }
    setState(() {
      _attendees.add(email);
      _newAttendeeController.clear();
    });
  }

  // リマインダーを追加
  /* void _addReminder() {
    setState(() {
      _customReminders.add(_ReminderEntry(method: 'popup', minutes: 30));
    });
  } */

  // 確認処理
  void _handleConfirm() {
    // 予定名チェック
    if (_summaryController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('予定名を入力してね！')),
      );
      return;
    }

    // リマインダーチェック（デフォルト使用しない場合）
    if (!_useDefaultReminders && _customReminders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('リマインダーを少なくとも1つ追加してね！')),
      );
      return;
    }

    // 更新されたproposalを作成
    final updatedProposal = CalendarEventProposal(
      summary: _summaryController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      start: EventTime(
        dateTime: _startDateTime.toIso8601String(),
        timeZone: widget.proposal.start.timeZone,
      ),
      end: _endDateTime != null
          ? EventTime(
              dateTime: _endDateTime!.toIso8601String(),
              timeZone: widget.proposal.end?.timeZone,
            )
          : null,
      location: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      attendees: _attendees.isEmpty ? null : _attendees,
      reminders: _useDefaultReminders
          ? Reminders(useDefault: true)
          : Reminders(
              useDefault: false,
              overrides: _customReminders
                  .map((e) =>
                      ReminderMethod(method: e.method, minutes: e.minutes))
                  .toList(),
            ),
    );

    Navigator.pop(context);
    widget.onConfirm(updatedProposal);
    widget.uiService.clearEventProposal();
  }

  // メールアドレス検証
  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }
}

// リマインダーエントリー用のヘルパークラス
class _ReminderEntry {
  final String method;
  final int minutes;

  _ReminderEntry({
    required this.method,
    required this.minutes,
  });
}
