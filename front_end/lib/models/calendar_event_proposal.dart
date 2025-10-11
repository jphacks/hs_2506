/// カレンダーイベント提案のデータモデル
///
/// 音声認識で検出した日時情報をユーザーに確認してもらうための
/// データを保持します。
class CalendarEventProposal {
  /// 予定のタイトル（検出されたテキストスニペット）
  final String summary;

  /// 予定の開始日時
  final DateTime startTime;

  CalendarEventProposal({
    required this.summary,
    required this.startTime,
  });

  /// デバッグ用の文字列表現
  @override
  String toString() {
    return 'CalendarEventProposal(summary: $summary, startTime: $startTime)';
  }
}
