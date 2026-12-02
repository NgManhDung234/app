import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:on_tap_trac_nghiem/main.dart';
import 'package:on_tap_trac_nghiem/services/auth_service.dart';
import 'package:on_tap_trac_nghiem/services/quiz_repository.dart';

void main() {
  for (final role in ['teacher', 'student']) {
    testWidgets('Đăng nhập $role và hiển thị chức năng đúng vai trò', (
      tester,
    ) async {
      final client = MockClient((request) async {
        expect(request.url.path, '/login');
        final body = jsonDecode(request.body) as Map;
        expect(body['username'], 'account');
        return http.Response(
          jsonEncode({
            'username': 'account',
            'role': role,
            'token': 'test-token',
          }),
          200,
        );
      });
      final repo = QuizRepository(customLoader: () async => []);
      await tester.pumpWidget(
        QuizMasterApp(
          quizRepository: repo,
          authService: AuthService(client: client),
        ),
      );
      expect(find.text('Đăng nhập'), findsWidgets);
      expect(find.text('Tạo phòng & đề thi'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, 'Tên đăng nhập'),
        'account',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Mật khẩu'),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          role == 'teacher' ? 'Tạo phòng & đề thi' : 'Tham gia phòng thi',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          role == 'teacher' ? 'Tham gia phòng thi' : 'Tạo phòng & đề thi',
        ),
        findsNothing,
      );
      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Đăng nhập'), findsOneWidget);
    });
  }

  testWidgets('Đăng nhập sai không vào được trang chủ', (tester) async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'detail': 'Sai tên đăng nhập hoặc mật khẩu'}),
        401,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    await tester.pumpWidget(
      QuizMasterApp(
        quizRepository: QuizRepository(customLoader: () async => []),
        authService: AuthService(client: client),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Tên đăng nhập'),
      'account',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Mật khẩu'),
      'wrongpass',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Sai tên đăng nhập hoặc mật khẩu'), findsOneWidget);
    expect(find.text('Tham gia phòng thi'), findsNothing);
  });
}
