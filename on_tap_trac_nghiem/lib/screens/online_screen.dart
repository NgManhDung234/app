import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const configuredApiUrl = String.fromEnvironment(
  'QUIZMASTER_API_URL',
  defaultValue: '',
);
String get apiUrl => configuredApiUrl.isNotEmpty ? configuredApiUrl : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8000' : 'http://127.0.0.1:8000');

class OnlineScreen extends StatefulWidget {
  final String practiceContext;
  const OnlineScreen({super.key, this.practiceContext = ''});
  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen> {
  final username = TextEditingController(), password = TextEditingController();
  String? token, role;
  bool busy = false;

  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool get = false,
  }) async {
    final uri = Uri.parse('$apiUrl$path');
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final response =
        await (get
                ? http.get(uri, headers: headers)
                : http.post(
                    uri,
                    headers: headers,
                    body: jsonEncode(body ?? {}),
                  ))
            .timeout(const Duration(seconds: 35));
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400)
      throw Exception(data['detail'] ?? 'Lỗi kết nối');
    return data;
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Học tập trực tuyến'),
      actions: [
        if (token != null)
          IconButton(
            onPressed: () => setState(() {
              token = null;
              role = null;
            }),
            icon: const Icon(Icons.logout),
          ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (token == null) ...[
          const Text('Đăng nhập để tham gia phòng thi hoặc hỏi trợ lý AI.'),
          TextField(
            controller: username,
            decoration: const InputDecoration(labelText: 'Tên đăng nhập'),
          ),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Mật khẩu'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    final d = await request(
                      '/login',
                      body: {
                        'username': username.text,
                        'password': password.text,
                      },
                    );
                    setState(() {
                      token = d['token'];
                      role = d['role'];
                      password.clear();
                    });
                  }),
            child: const Text('Đăng nhập'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    await request(
                      '/register',
                      body: {
                        'username': username.text,
                        'password': password.text,
                      },
                    );
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã đăng ký, hãy đăng nhập.'),
                        ),
                      );
                  }),
            child: const Text('Đăng ký học sinh'),
          ),
        ] else ...[
          Text(
            'Xin chào ${username.text} · ${role == 'teacher' ? 'Giảng viên' : 'Học sinh'}',
          ),
          const SizedBox(height: 16),
          if (role == 'teacher') ...[
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CreateRoom(request: request)),
              ),
              child: const Text('Tạo phòng thi'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => RoomList(request: request)),
              ),
              child: const Text('Phòng thi của tôi'),
            ),
          ] else
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => JoinRoom(request: request)),
              ),
              child: const Text('Tham gia phòng thi'),
            ),
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AiScreen(
                  request: request,
                  practiceContext: widget.practiceContext,
                ),
              ),
            ),
            child: const Text('Hỏi trợ lý AI'),
          ),
        ],
      ],
    ),
  );
}

typedef ApiRequest =
    Future<dynamic> Function(
      String path, {
      Map<String, dynamic>? body,
      bool get,
    });

class CreateRoom extends StatefulWidget {
  final ApiRequest request;
  const CreateRoom({super.key, required this.request});
  @override
  State<CreateRoom> createState() => _CreateRoomState();
}

class _CreateRoomState extends State<CreateRoom> {
  final title = TextEditingController(), question = TextEditingController();
  final duration = TextEditingController(text: '30');
  final choices = List.generate(4, (_) => TextEditingController());
  final questions = <Map<String, dynamic>>[];
  int correct = 0;
  String? code;
  @override
  void dispose() {
    title.dispose();
    duration.dispose();
    question.dispose();
    for (final c in choices) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tạo phòng thi')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: title,
          decoration: const InputDecoration(labelText: 'Tên phòng'),
        ),
        TextField(
          controller: question,
          decoration: const InputDecoration(labelText: 'Nội dung câu hỏi'),
        ),
        for (int i = 0; i < 4; i++)
          TextField(
            controller: choices[i],
            decoration: InputDecoration(labelText: 'Phương án ${i + 1}'),
          ),
        DropdownButton<int>(
          value: correct,
          items: List.generate(
            4,
            (i) => DropdownMenuItem(
              value: i,
              child: Text('Đáp án đúng: ${i + 1}'),
            ),
          ),
          onChanged: (v) => setState(() => correct = v!),
        ),
        OutlinedButton(
          onPressed: () {
            if (question.text.trim().isEmpty ||
                choices.any((c) => c.text.trim().isEmpty))
              return;
            setState(() {
              questions.add({
                'text': question.text.trim(),
                'options': choices.map((c) => c.text.trim()).toList(),
                'correct_index': correct,
              });
              question.clear();
              for (final c in choices) {
                c.clear();
              }
            });
          },
          child: Text('Thêm câu hỏi (${questions.length})'),
        ),
        const Text('Phòng mở ngay trong 24 giờ.'),
        TextField(
          controller: duration,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Thời gian làm bài (phút)',
          ),
        ),
        FilledButton(
          onPressed: () async {
            try {
              final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
              final d = await widget.request(
                '/rooms',
                body: {
                  'title': title.text,
                  'questions': questions,
                  'opens': now - 5,
                  'closes': now + 86400,
                  'duration_minutes': int.tryParse(duration.text) ?? 0,
                },
              );
              setState(() => code = d['code']);
            } catch (e) {
              if (context.mounted)
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$e')));
            }
          },
          child: const Text('Tạo phòng'),
        ),
        if (code != null) SelectableText('Mã phòng: $code'),
      ],
    ),
  );
}

class RoomList extends StatelessWidget {
  final ApiRequest request;
  const RoomList({super.key, required this.request});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Phòng thi của tôi')),
    body: FutureBuilder(
      future: request('/rooms', get: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final rooms = snapshot.data as List;
        return ListView(
          children: [
            for (final r in rooms)
              ListTile(
                title: Text(r['title']),
                subtitle: SelectableText('Mã: ${r['code']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.bar_chart),
                  onPressed: () async {
                    try {
                      final results = await request(
                        '/rooms/${r['code']}/results',
                        get: true,
                      );
                      if (context.mounted)
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Kết quả'),
                            content: Text(
                              (results as List)
                                  .map(
                                    (x) =>
                                        '${x['username']}: ${x['score'] ?? 'Chưa nộp'}',
                                  )
                                  .join('\n'),
                            ),
                            actions: [
                              if (r['closed'] == 0)
                                TextButton(
                                  onPressed: () async {
                                    try {
                                      await request(
                                        '/rooms/${r['code']}/close',
                                      );
                                      if (context.mounted) {
                                        Navigator.pop(context);
                                        Navigator.pop(context);
                                      }
                                    } catch (e) {
                                      if (context.mounted)
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text('$e')),
                                        );
                                    }
                                  },
                                  child: const Text('Đóng phòng & chốt bài'),
                                ),
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Đóng'),
                              ),
                            ],
                          ),
                        );
                    } catch (e) {
                      if (context.mounted)
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('$e')));
                    }
                  },
                ),
              ),
          ],
        );
      },
    ),
  );
}

class JoinRoom extends StatefulWidget {
  final ApiRequest request;
  const JoinRoom({super.key, required this.request});
  @override
  State<JoinRoom> createState() => _JoinRoomState();
}

class _JoinRoomState extends State<JoinRoom> {
  final code = TextEditingController();
  Map<String, dynamic>? attempt;
  final answers = <String, int>{};
  bool submitted = false;
  bool saveFailed = false;
  int remaining = 0;
  Timer? clock;
  Future<void> pending = Future.value();

  void saveSelection() {
    final snapshot = Map<String, int>.from(answers);
    pending = pending.then((_) async {
      try {
        await widget.request(
          '/attempts/${attempt!['attempt_id']}/save',
          body: {'answers': snapshot},
        );
        if (mounted) setState(() => saveFailed = false);
      } catch (_) {
        if (mounted) setState(() => saveFailed = true);
      }
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Phòng thi')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (attempt == null) ...[
          TextField(
            controller: code,
            decoration: const InputDecoration(labelText: 'Mã phòng'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final d = await widget.request(
                  '/rooms/${Uri.encodeComponent(code.text.trim())}/join',
                );
                if (!mounted) return;
                setState(() {
                  attempt = Map<String, dynamic>.from(d);
                  answers.clear();
                  answers.addAll(Map<String, int>.from(d['answers']));
                  remaining = d['deadline'] - d['server_time'];
                });
                final expires = DateTime.now().add(
                  Duration(seconds: remaining),
                );
                clock?.cancel();
                clock = Timer.periodic(const Duration(seconds: 1), (timer) {
                  final seconds = expires.difference(DateTime.now()).inSeconds;
                  if (!mounted) {
                    timer.cancel();
                    return;
                  }
                  setState(() => remaining = seconds > 0 ? seconds : 0);
                  if (seconds <= 0) {
                    timer.cancel();
                    setState(() => submitted = true);
                  }
                });
              } catch (e) {
                if (context.mounted)
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('Tham gia'),
          ),
        ] else if (submitted)
          const Text('Bài thi đã kết thúc. Kết quả do giảng viên quản lý.')
        else ...[
          Text(
            attempt!['title'],
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            'Hạn nộp: ${DateTime.fromMillisecondsSinceEpoch(attempt!['deadline'] * 1000).toLocal()}',
          ),
          Text(
            'Còn lại: ${remaining ~/ 60} phút ${(remaining % 60).toString().padLeft(2, '0')} giây',
          ),
          if (saveFailed)
            const Text(
              'Chưa lưu được lựa chọn. Kiểm tra kết nối và chọn lại đáp án.',
              style: TextStyle(color: Colors.red),
            ),
          for (int i = 0; i < (attempt!['questions'] as List).length; i++) ...[
            const SizedBox(height: 16),
            Text('${i + 1}. ${attempt!['questions'][i]['text']}'),
            for (
              int j = 0;
              j < (attempt!['questions'][i]['options'] as List).length;
              j++
            )
              RadioListTile<int>(
                value: j,
                groupValue: answers['$i'],
                title: Text(attempt!['questions'][i]['options'][j]),
                onChanged: (v) {
                  setState(() => answers['$i'] = v!);
                  saveSelection();
                },
              ),
          ],
          FilledButton(
            onPressed: () async {
              try {
                await pending;
                await widget.request(
                  '/attempts/${attempt!['attempt_id']}/submit',
                  body: {'answers': answers},
                );
                clock?.cancel();
                if (mounted) setState(() => submitted = true);
              } catch (e) {
                if (context.mounted)
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('Nộp bài'),
          ),
        ],
      ],
    ),
  );
}

class AiScreen extends StatefulWidget {
  final ApiRequest request;
  final String practiceContext;
  const AiScreen({super.key, required this.request, this.practiceContext = ''});
  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final question = TextEditingController();
  String answer = '';
  bool busy = false;
  @override
  void dispose() {
    question.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trợ lý học tập')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Câu trả lời của AI mang tính tham khảo; hãy đối chiếu tài liệu chính thức.',
        ),
        if (widget.practiceContext.isNotEmpty)
          const Text(
            'Nội dung câu luyện tập hiện tại sẽ được gửi làm ngữ cảnh.',
          ),
        TextField(
          controller: question,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Câu hỏi về Flutter / Dart',
          ),
        ),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  try {
                    final d = await widget.request(
                      '/ai',
                      body: {
                        'question': question.text,
                        'context': widget.practiceContext,
                      },
                    );
                    setState(() => answer = d['answer']);
                  } catch (e) {
                    if (context.mounted)
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('$e')));
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: const Text('Gửi câu hỏi'),
        ),
        SelectableText(answer),
      ],
    ),
  );
}
