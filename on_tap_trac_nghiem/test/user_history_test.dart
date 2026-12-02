import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:on_tap_trac_nghiem/models/exam_result.dart';
import 'package:on_tap_trac_nghiem/services/result_service.dart';

void main() {
  test('Lịch sử thi và câu sai tách theo tài khoản', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final one = ResultService(userId: 'student1');
    final two = ResultService(userId: 'student2');
    await one.saveResult(
      ExamResult(
        id: '1',
        completedAt: DateTime(2026),
        topicIds: ['K01'],
        totalQuestions: 1,
        correctAnswers: 0,
        selectedAnswers: {},
        correctQuestionIds: [],
        questionTopicIds: {'Q1': 'K01'},
      ),
    );
    expect((await one.getAllResults()).length, 1);
    expect(await one.getWrongQuestionIds(), ['Q1']);
    expect(await two.getAllResults(), isEmpty);
    expect(await two.getWrongQuestionIds(), isEmpty);
    await two.clearHistory();
    expect((await one.getAllResults()).length, 1);
  });
}
