import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/calendar_event_proposal.dart';

/// バックエンドからのレスポンスをテストするためのサービス
class BackendTestService {
  final String backendUrl;

  BackendTestService({this.backendUrl = 'http://localhost:8080'});

  /// バックエンドの /summarize エンドポイントをテストして、
  /// カレンダーイベントのリストを取得する
  Future<List<CalendarEventProposal>> testSummarizeEndpoint(
      String text, String keyword) async {
    try {
      final url = Uri.parse('$backendUrl/summarize');

      print('🔄 バックエンドにリクエスト送信中...');
      print('URL: $url');
      print('リクエストボディ: {"text": "$text", "keyword": "$keyword"}');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'text': text,
          'keyword': keyword,
        }),
      ).timeout(
        Duration(seconds: 30),
        onTimeout: () {
          throw Exception('バックエンドへのリクエストがタイムアウトしました（30秒）');
        },
      );

      print('📥 レスポンス受信: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('✅ レスポンスデータ: $responseData');

        // calendar_events フィールドからイベントリストを取得
        if (responseData['calendar_events'] != null) {
          final eventsJson = responseData['calendar_events'] as List;
          final events = eventsJson
              .map((eventJson) =>
                  CalendarEventProposal.fromJson(eventJson as Map<String, dynamic>))
              .toList();

          print('📅 ${events.length}個のカレンダーイベントを取得しました');
          for (var event in events) {
            print('  - ${event.summary}: ${event.start.dateTime}');
          }

          return events;
        } else {
          print('⚠️ calendar_events フィールドが見つかりません');
          return [];
        }
      } else {
        throw Exception(
            'バックエンドエラー: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('❌ エラーが発生しました: $e');
      rethrow;
    }
  }

  /// 事前に定義されたテストケースでバックエンドをテストする
  Future<List<CalendarEventProposal>> runTestCase() async {
    const testText = 'レポートの提出期限は来週の金曜日です。数学の宿題は明後日までに終わらせて、英語のスピーチ発表は来月の第2週に予定されています。';
    const testKeyword = '課題';

    print('🧪 テストケース実行中...');
    print('テキスト: $testText');
    print('キーワード: $testKeyword');

    return await testSummarizeEndpoint(testText, testKeyword);
  }
}
