import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'basePage.dart';
import '../providers/classProvider.dart';
import '../providers/recognitionProvider.dart';
import '../providers/keywordProvider.dart';
import '../dialogs/settingDialog.dart';
import '../dialogs/keywordSettingDialog.dart';
import '../services/voiceRecognitionUIService.dart';
import '../services/backend_test_service.dart';
import '../widgets/voiceRecognitionWidgets.dart';
import '../models/calendar_event_proposal.dart';
import '../models/event_time.dart';
import '../models/reminder.dart';
import '/auth/googleSignIn.dart';
import 'signIn.dart';

class VoiceRecognitionPage extends StatefulWidget {
  @override
  _VoiceRecognitionPageState createState() => _VoiceRecognitionPageState();
}

class _VoiceRecognitionPageState extends State<VoiceRecognitionPage> {
  // 前回のpendingEventProposalを追跡（重複表示を防ぐため）
  CalendarEventProposal? _lastProposal;

  // キーワード設定ダイアログを表示する関数
  void _showKeywordDialog(
      BuildContext context, KeywordProvider keywordProvider) {
    showKeywordSettingDialog(context);
  }

  // 【テスト用】詳細なモックデータでボトムシートを表示する関数
  void _showTestBottomSheet(VoiceRecognitionUIService uiService) {
    // 開始・終了日時の計算
    final startDateTime = DateTime.now().add(Duration(days: 1, hours: 10));
    final endDateTime =
        DateTime.now().add(Duration(days: 1, hours: 11, minutes: 30));

    // 充実したモックデータを作成（新しい構造に対応）
    final testProposal = CalendarEventProposal(
      summary: 'プロジェクトキックオフミーティング',
      description: 'Q1の新プロジェクトについての初回ミーティングです。\n全メンバー参加必須。',
      start: EventTime(
        dateTime: startDateTime.toIso8601String(),
        timeZone: 'Asia/Tokyo',
      ),
      end: EventTime(
        dateTime: endDateTime.toIso8601String(),
        timeZone: 'Asia/Tokyo',
      ),
      location: '本社3F 会議室A',
      attendees: [
        'tanaka@example.com',
        'suzuki@example.com',
        'sato@example.com',
      ],
      reminders: Reminders(
        useDefault: false,
        overrides: [
          ReminderMethod(method: 'email', minutes: 1440), // 1日前にメール
          ReminderMethod(method: 'popup', minutes: 30), // 30分前にポップアップ
        ],
      ),
    );

    // UIサービス経由でイベント提案を設定
    uiService.proposeCalendarEvent(testProposal);
  }

  // 【本番用】音声認識テキストをバックエンドで処理する関数
  Future<void> _processVoiceTextProduction(
      BuildContext context, VoiceRecognitionUIService uiService) async {
    final recognitionProvider =
        Provider.of<RecognitionProvider>(context, listen: false);
    final keywordProvider =
        Provider.of<KeywordProvider>(context, listen: false);

    // 音声認識テキストを取得
    final voiceText = recognitionProvider.lastWords;

    if (voiceText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('音声認識テキストがありません'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // キーワードを取得（オプション）
    String? keyword;
    if (uiService.detectedKeywords.isNotEmpty) {
      keyword = uiService.detectedKeywords.first;
    }

    // ローディング表示
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('バックエンドで処理中...', style: TextStyle(color: Colors.black)),
            ],
          ),
        ),
      ),
    );

    try {
      // バックエンドで音声テキストを処理
      final success = await uiService.processVoiceTextWithBackend(
        context,
        text: voiceText,
        keyword: keyword,
      );

      // ローディング閉じる
      Navigator.pop(context);

      if (success) {
        // 成功メッセージ
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ バックエンド処理が完了しました！'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        // エラーメッセージ
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ バックエンドからの応答がありませんでした'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      // ローディング閉じる
      Navigator.pop(context);

      // エラー表示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ エラー: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  // 【テスト用】バックエンドからデータを取得してボトムシートを表示する関数
  Future<void> _testBackendData(
      BuildContext context, VoiceRecognitionUIService uiService) async {
    final backendService = BackendTestService();

    // ローディング表示
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('バックエンドからデータ取得中...', style: TextStyle(color: Colors.black)),
            ],
          ),
        ),
      ),
    );

    try {
      // バックエンドからカレンダーイベントを取得
      final events = await backendService.runTestCase();

      // ローディング閉じる
      Navigator.pop(context);

      if (events.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('カレンダーイベントが取得できませんでした'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // 成功メッセージ
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${events.length}個のイベントを取得しました！'),
          backgroundColor: Colors.green,
        ),
      );

      // 全イベントをキューに追加（順番に表示される）
      uiService.proposeMultipleEvents(events);
    } catch (e) {
      // ローディング閉じる
      Navigator.pop(context);

      // エラー表示
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ エラー: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => VoiceRecognitionUIService(),
      child: Consumer<VoiceRecognitionUIService>(
        builder: (context, uiService, child) {
          final double cardHeight = MediaQuery.of(context).size.height / 6;
          final recognitionProvider = Provider.of<RecognitionProvider>(context);
          final keywordProvider = Provider.of<KeywordProvider>(context);
          final classProvider = Provider.of<ClassProvider>(context);

          // カレンダーイベント提案が新しく来たらボトムシートを表示
          final currentProposal = uiService.pendingEventProposal;
          if (currentProposal != null && currentProposal != _lastProposal) {
            _lastProposal = currentProposal;
            // ビルド完了後にボトムシートを表示
            WidgetsBinding.instance.addPostFrameCallback((_) {
              VoiceRecognitionWidgets.showCalendarEventBottomSheet(
                context: context,
                proposal: currentProposal,
                uiService: uiService,
                onConfirm: (CalendarEventProposal updatedProposal) {
                  // TODO: 実際にカレンダーに登録する処理（あとで実装）
                  print('カレンダーに登録: ${updatedProposal.summary}');
                  // ここで updatedProposal をバックエンドやカレンダーAPIに渡す
                },
              );
            });
          } else if (currentProposal == null) {
            // 提案がクリアされたら追跡もリセット
            _lastProposal = null;
          }

          return Scaffold(
            appBar: AppBar(
              title: Text('TaskEcho'),
              actions: [
                IconButton(
                  icon: Icon(Icons.logout),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    await GoogleAuth.signOut();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => SignInPage()),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
            body: BasePage(
              body: Stack(
                children: [
                  VoiceRecognitionWidgets.buildBackground(
                    showGradient: uiService.showGradient,
                    backgroundColor: uiService.backgroundColor,
                    child: SingleChildScrollView(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(height: 40),
                              // 認識結果を表示するカード
                              VoiceRecognitionWidgets.buildRecognitionCard(
                                context: context,
                                recognizedTexts: uiService.recognizedTexts,
                                summarizedTexts: uiService.summarizedTexts,
                                cardHeight: cardHeight,
                              ),
                              SizedBox(height: 20),
                              // 録音開始/停止ボタン
                              VoiceRecognitionWidgets.buildRecordingButton(
                                context: context,
                                isRecognizing:
                                    recognitionProvider.isRecognizing,
                                onPressed: () {
                                  if (recognitionProvider.isRecognizing) {
                                    uiService.stopRecording(context);
                                  } else {
                                    uiService.startRecording(context);
                                  }
                                },
                              ),
                              SizedBox(height: 20),
                              // キーワード表示
                              VoiceRecognitionWidgets.buildKeywordContainer(
                                context: context,
                                keyword: uiService.keyword,
                                keywordProvider: keywordProvider,
                                existKeyword:
                                    uiService.existKeyword, // キーワード存在フラグを追加
                                onKeywordSettingsPressed: () {
                                  _showKeywordDialog(context, keywordProvider);
                                },
                              ),
                              SizedBox(height: 20),
                              // クラス選択ドロップダウン
                              VoiceRecognitionWidgets.buildClassDropdown(
                                context: context,
                                classProvider: classProvider,
                              ),
                              SizedBox(height: 30),
                              // 【テスト用】ボトムシート表示ボタン
                              ElevatedButton.icon(
                                onPressed: () {
                                  _showTestBottomSheet(uiService);
                                },
                                icon: Icon(Icons.calendar_today,
                                    color: Colors.white),
                                label: Text(
                                  '【テスト】モックデータでボトムシート表示',
                                  style: TextStyle(color: Colors.white),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepOrange,
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              SizedBox(height: 12),
                              // 【テスト用】バックエンドからデータ取得ボタン
                              ElevatedButton.icon(
                                onPressed: () {
                                  _testBackendData(context, uiService);
                                },
                                icon: Icon(Icons.cloud_download,
                                    color: Colors.white),
                                label: Text(
                                  '【テスト】バックエンドから取得',
                                  style: TextStyle(color: Colors.white),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              SizedBox(height: 12),
                              // 【本番用】音声テキストをバックエンドで処理
                              ElevatedButton.icon(
                                onPressed: () {
                                  _processVoiceTextProduction(context, uiService);
                                },
                                icon: Icon(Icons.auto_awesome,
                                    color: Colors.white),
                                label: Text(
                                  '【本番】音声テキストを処理',
                                  style: TextStyle(color: Colors.white),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 設定ボタンをStackの中に配置
                  Positioned(
                    bottom: 20,
                    left: 20,
                    child: VoiceRecognitionWidgets.buildSettingsButton(
                      context: context,
                      onPressed: () {
                        showSettingsDialog(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
