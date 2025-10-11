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
  late DateTime _startDateTime;
  late DateTime? _endDateTime;

  bool _isAllDay = false; // 終日フラグ
  bool _enableReminder = false; // デフォルトはオフ
  int _reminderHours = 1; // デフォルトは1時間前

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

    // 終日フラグの初期化（dateプロパティが設定されていれば終日）
    _isAllDay = widget.proposal.start.date != null;

    // 日時の初期化
    _startDateTime = widget.proposal.start.toDateTime ?? DateTime.now();
    _endDateTime = widget.proposal.end?.toDateTime;

    // リマインダーの初期化
    _enableReminder = widget.proposal.reminders != null &&
        !widget.proposal.reminders!.useDefault &&
        widget.proposal.reminders!.overrides != null &&
        widget.proposal.reminders!.overrides!.isNotEmpty;

    // 既存のリマインダーから時間を取得（分→時間に変換）
    if (_enableReminder && widget.proposal.reminders!.overrides!.isNotEmpty) {
      _reminderHours =
          (widget.proposal.reminders!.overrides!.first.minutes / 60).round();
    } else {
      _reminderHours = 1; // デフォルトは1時間前
    }
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // 日付選択ダイアログを表示
  Future<void> _selectDate(bool isStart) async {
    final DateTime initialDate =
        isStart ? _startDateTime : (_endDateTime ?? _startDateTime);

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );

    if (pickedDate != null) {
      setState(() {
        if (isStart) {
          _startDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            _startDateTime.hour,
            _startDateTime.minute,
          );
          // 開始日が終了日より後になった場合、終了日を調整
          if (_endDateTime != null && _startDateTime.isAfter(_endDateTime!)) {
            _endDateTime = _startDateTime.add(Duration(hours: 1));
          }
        } else {
          _endDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            _endDateTime?.hour ?? _startDateTime.hour,
            _endDateTime?.minute ?? _startDateTime.minute,
          );
        }
      });
    }
  }

  // 時間選択ダイアログを表示
  Future<void> _selectTime(bool isStart) async {
    final DateTime initialDate =
        isStart ? _startDateTime : (_endDateTime ?? _startDateTime);

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );

    if (pickedTime != null) {
      setState(() {
        if (isStart) {
          _startDateTime = DateTime(
            _startDateTime.year,
            _startDateTime.month,
            _startDateTime.day,
            pickedTime.hour,
            pickedTime.minute,
          );
          // 開始時刻が終了時刻より後になった場合、終了時刻を調整
          if (_endDateTime != null && _startDateTime.isAfter(_endDateTime!)) {
            _endDateTime = _startDateTime.add(Duration(hours: 1));
          }
        } else {
          _endDateTime = DateTime(
            _endDateTime!.year,
            _endDateTime!.month,
            _endDateTime!.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        }
      });
    }
  }

  // 日付を読みやすい形式にフォーマット
  String _formatDate(DateTime dateTime) {
    return '${dateTime.year}/${dateTime.month}/${dateTime.day}';
  }

  // 時間を読みやすい形式にフォーマット
  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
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

            // 終日スイッチ
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('終日'),
              value: _isAllDay,
              onChanged: (value) {
                setState(() {
                  _isAllDay = value;
                  if (_isAllDay) {
                    // 終日ONの場合、時刻を00:00にリセット
                    _startDateTime = DateTime(
                      _startDateTime.year,
                      _startDateTime.month,
                      _startDateTime.day,
                    );
                    if (_endDateTime != null) {
                      _endDateTime = DateTime(
                        _endDateTime!.year,
                        _endDateTime!.month,
                        _endDateTime!.day,
                      );
                    }
                  }
                });
              },
            ),
            SizedBox(height: 8),

            // 開始日時（コンパクトなUI）
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '開始',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4),
                      InkWell(
                        onTap: () => _selectDate(true),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[400]!),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDate(_startDateTime),
                                style: TextStyle(
                                    fontSize: 15, color: Colors.black),
                              ),
                              Icon(Icons.calendar_today,
                                  size: 16, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_isAllDay) ...[
                  SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '時刻',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4),
                        InkWell(
                          onTap: () => _selectTime(true),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[400]!),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatTime(_startDateTime),
                                  style: TextStyle(
                                      fontSize: 15, color: Colors.black),
                                ),
                                Icon(Icons.access_time,
                                    size: 16, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: 12),

            // 終了日時（コンパクトなUI）
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '終了',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4),
                      InkWell(
                        onTap: () => _selectDate(false),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[400]!),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _endDateTime != null
                                    ? _formatDate(_endDateTime!)
                                    : _formatDate(_startDateTime),
                                style: TextStyle(
                                    fontSize: 15, color: Colors.black),
                              ),
                              Icon(Icons.calendar_today,
                                  size: 16, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_isAllDay) ...[
                  SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '時刻',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4),
                        InkWell(
                          onTap: () => _selectTime(false),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[400]!),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _endDateTime != null
                                      ? _formatTime(_endDateTime!)
                                      : _formatTime(_startDateTime),
                                  style: TextStyle(
                                      fontSize: 15, color: Colors.black),
                                ),
                                Icon(Icons.access_time,
                                    size: 16, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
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
              title: Text('リマインダーを設定する'),
              value: _enableReminder,
              onChanged: (value) {
                setState(() {
                  _enableReminder = value;
                });
              },
            ),
            if (_enableReminder) ...[
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller:
                          TextEditingController(text: _reminderHours.toString())
                            ..selection = TextSelection.fromPosition(
                              TextPosition(
                                  offset: _reminderHours.toString().length),
                            ),
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: Colors.black),
                      decoration: InputDecoration(
                        labelText: '何時間前に通知',
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        suffixText: '時間前',
                      ),
                      onChanged: (value) {
                        final hours = int.tryParse(value);
                        if (hours != null && hours >= 0) {
                          setState(() {
                            _reminderHours = hours;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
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

  // 確認処理
  void _handleConfirm() {
    // 予定名チェック
    if (_summaryController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('予定名を入力してね！')),
      );
      return;
    }

    // 更新されたproposalを作成
    final updatedProposal = CalendarEventProposal(
      summary: _summaryController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      start: _isAllDay
          ? EventTime(
              date: _formatDate(_startDateTime), // 終日の場合はdateプロパティを使用
              timeZone: widget.proposal.start.timeZone,
            )
          : EventTime(
              dateTime: _startDateTime.toIso8601String(), // 通常の場合はdateTimeプロパティ
              timeZone: widget.proposal.start.timeZone,
            ),
      end: _endDateTime != null
          ? (_isAllDay
              ? EventTime(
                  date: _formatDate(_endDateTime!), // 終日の場合はdateプロパティを使用
                  timeZone: widget.proposal.end?.timeZone,
                )
              : EventTime(
                  dateTime:
                      _endDateTime!.toIso8601String(), // 通常の場合はdateTimeプロパティ
                  timeZone: widget.proposal.end?.timeZone,
                ))
          : null,
      location: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      reminders: _enableReminder
          ? Reminders(
              useDefault: false,
              overrides: [
                ReminderMethod(
                  method: 'email',
                  minutes: _reminderHours * 60, // 時間を分に変換
                ),
              ],
            )
          : null,
    );

    Navigator.pop(context);
    widget.onConfirm(updatedProposal);
    widget.uiService.clearEventProposal();
  }
}
