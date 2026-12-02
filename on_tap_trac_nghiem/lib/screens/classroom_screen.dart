import 'dart:async';
import 'package:flutter/material.dart';

typedef ApiRequest =
    Future<dynamic> Function(
      String path, {
      Map<String, dynamic>? body,
      bool get,
    });

Widget _panel({required Widget child}) => Container(
  padding: const EdgeInsets.all(18),
  decoration: BoxDecoration(
    color: Colors.white,
    border: Border.all(color: const Color(0xFFE2E8F0)),
    borderRadius: BorderRadius.circular(18),
  ),
  child: child,
);

InputDecoration _input(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: const Color(0xFFF8F9FC),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
  ),
);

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
  bool busy = false;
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
        const Text(
          'Thiết lập phòng và đề thi',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Soạn câu hỏi, chọn đáp án và chia sẻ mã phòng cho học sinh.',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 20),
        _panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'THÔNG TIN PHÒNG',
                style: TextStyle(
                  color: Color(0xFF3F51B5),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              TextField(controller: title, decoration: _input('Tên phòng')),
              const SizedBox(height: 12),
              TextField(
                controller: duration,
                keyboardType: TextInputType.number,
                decoration: _input('Thời gian làm bài (phút)'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Phòng mở ngay trong 24 giờ.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'CÂU HỎI ${questions.length + 1}',
                style: const TextStyle(
                  color: Color(0xFF3F51B5),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: question,
                maxLines: 2,
                decoration: _input('Nội dung câu hỏi'),
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < 4; i++) ...[
                TextField(
                  controller: choices[i],
                  decoration: _input(
                    'Phương án ${String.fromCharCode(65 + i)}',
                  ),
                ),
                const SizedBox(height: 10),
              ],
              DropdownButtonFormField<int>(
                value: correct,
                decoration: _input('Đáp án đúng'),
                items: List.generate(
                  4,
                  (i) => DropdownMenuItem(
                    value: i,
                    child: Text('Phương án ${String.fromCharCode(65 + i)}'),
                  ),
                ),
                onChanged: (v) => setState(() => correct = v!),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  if (question.text.trim().isEmpty ||
                      choices.any((c) => c.text.trim().isEmpty)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Hãy nhập câu hỏi và đủ bốn phương án.'),
                      ),
                    );
                    return;
                  }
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
                icon: const Icon(Icons.add_rounded),
                label: const Text('Thêm câu vào đề'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (questions.isNotEmpty)
          _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'ĐỀ THI · ${questions.length} CÂU',
                  style: const TextStyle(
                    color: Color(0xFF3F51B5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (int i = 0; i < questions.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${i + 1}. ${questions[i]['text']}'),
                    trailing: IconButton(
                      tooltip: 'Xóa câu',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setState(() => questions.removeAt(i)),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy || code != null
              ? null
              : () async {
                  try {
                    if (title.text.trim().isEmpty ||
                        questions.isEmpty ||
                        (int.tryParse(duration.text) ?? 0) < 1 ||
                        (int.tryParse(duration.text) ?? 0) > 240) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Nhập tên phòng, ít nhất một câu và thời gian từ 1 đến 240 phút.',
                          ),
                        ),
                      );
                      return;
                    }
                    setState(() => busy = true);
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
                    if (mounted) setState(() => code = d['code']);
                  } catch (e) {
                    if (context.mounted)
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('$e')));
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: const Text('Tạo phòng'),
        ),
        if (code != null) ...[
          const SizedBox(height: 16),
          _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ĐÃ TẠO PHÒNG',
                  style: TextStyle(
                    color: Color(0xFF3F51B5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Gửi mã này cho học sinh:'),
                SelectableText(
                  code!,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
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
        if (rooms.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Chưa có phòng thi nào. Hãy tạo phòng đầu tiên.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final r in rooms)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _panel(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEEF2FF),
                      child: Icon(
                        Icons.meeting_room_outlined,
                        color: Color(0xFF3F51B5),
                      ),
                    ),
                    title: Text(r['title']),
                    subtitle: SelectableText(
                      'Mã: ${r['code']}\n${r['closed'] == 1 ? 'Đã đóng' : 'Đang mở'}',
                    ),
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
                                      child: const Text(
                                        'Đóng phòng & chốt bài',
                                      ),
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
          const Text(
            'Tham gia bài thi',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nhập mã phòng do giảng viên cung cấp để bắt đầu.',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(controller: code, decoration: _input('Mã phòng')),
                const SizedBox(height: 16),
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
                      clock = Timer.periodic(const Duration(seconds: 1), (
                        timer,
                      ) {
                        final seconds = expires
                            .difference(DateTime.now())
                            .inSeconds;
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
              ],
            ),
          ),
        ] else if (submitted)
          const Text('Bài thi đã kết thúc. Kết quả do giảng viên quản lý.')
        else ...[
          _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attempt!['title'],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Còn lại: ${remaining ~/ 60} phút ${(remaining % 60).toString().padLeft(2, '0')} giây',
                  style: const TextStyle(
                    color: Color(0xFF3F51B5),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Đáp án không được hiển thị trong thời gian thi.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          if (saveFailed)
            const Text(
              'Chưa lưu được lựa chọn. Kiểm tra kết nối và chọn lại đáp án.',
              style: TextStyle(color: Colors.red),
            ),
          for (int i = 0; i < (attempt!['questions'] as List).length; i++) ...[
            const SizedBox(height: 16),
            _panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Câu ${i + 1}',
                    style: const TextStyle(
                      color: Color(0xFF3F51B5),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    attempt!['questions'][i]['text'],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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
              ),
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
