/// カレンダーイベント提案のデータモデル
///
/// 音声認識で検出した日時情報をユーザーに確認してもらうための
/// データを保持します。
class CalendarEventProposal {
  /// 予定のタイトル（検出されたテキストスニペット）
  final String summary;

  /// 予定の開始日時
  final DateTime start;

  /// 予定の説明（オプション）
  final String? description;

  /// 予定の終了日時（オプション）
  final DateTime? end;

  /// 予定の場所（オプション）
  final String? location;

  /// 参加者のリスト（オプション）
  final List<String>? attendees;

  CalendarEventProposal({
    required this.summary,
    required this.start,
    this.description,
    this.end,
    this.location,
    this.attendees,
  });

  /// デバッグ用の文字列表現
  @override
  String toString() {
    return 'CalendarEventProposal('
        'summary: $summary, '
        'start: $start, '
        'description: $description, '
        'end: $end, '
        'location: $location, '
        'attendees: $attendees'
        ')';
  }
}
