import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

late SharedPreferences prefs;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  final courses =
      jsonDecode(await rootBundle.loadString('assets/courses.json')) as List;
  runApp(MaterialApp(
    title: 'Skills Academy',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
    home: HomePage(courses),
  ));
}

class HomePage extends StatelessWidget {
  const HomePage(this.courses, {super.key});
  final List courses;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Skills Academy')),
        body: ListView(children: [
          for (final c in courses)
            Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(c['title']),
                subtitle: Text('${(c['modules'] as List).length} module(s)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => CoursePage(c))),
              ),
            ),
        ]),
      );
}

class CoursePage extends StatefulWidget {
  const CoursePage(this.course, {super.key});
  final Map course;

  @override
  State<CoursePage> createState() => _CoursePageState();
}

class _CoursePageState extends State<CoursePage> {
  Future<void> open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.course['title'];
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(children: [
        for (final m in widget.course['modules'])
          ExpansionTile(
            initiallyExpanded: true,
            title: Text(m['title']),
            children: [
              for (final l in m['lessons'])
                ListTile(
                  leading: Icon(
                      prefs.getBool('$title/${m['title']}/${l['title']}') == true
                          ? Icons.check_circle
                          : Icons.play_circle_outline),
                  title: Text(l['title']),
                  onTap: () => open(LessonPage(
                      l, '$title/${m['title']}/${l['title']}')),
                ),
              if ((m['quiz'] as List?)?.isNotEmpty ?? false)
                ListTile(
                  leading: const Icon(Icons.quiz_outlined),
                  title: const Text('Module quiz'),
                  subtitle: Text(prefs.getString('$title/${m['title']}/quiz') ??
                      'Not taken yet'),
                  onTap: () => open(
                      QuizPage(m['quiz'], '$title/${m['title']}/quiz')),
                ),
            ],
          ),
      ]),
    );
  }
}

class LessonPage extends StatefulWidget {
  const LessonPage(this.lesson, this.saveKey, {super.key});
  final Map lesson;
  final String saveKey;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  YoutubePlayerController? controller;

  @override
  void initState() {
    super.initState();
    final id = YoutubePlayerController.convertUrlToId(widget.lesson['video']);
    if (id != null) {
      controller = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: false,
        params: const YoutubePlayerParams(showFullscreenButton: true),
      );
    }
  }

  @override
  void dispose() {
    controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.lesson['title'])),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          if (controller != null)
            YoutubePlayer(controller: controller!)
          else
            const Text('No valid video link added for this lesson yet.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await prefs.setBool(widget.saveKey, true);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Mark as completed'),
          ),
        ]),
      );
}

class QuizPage extends StatefulWidget {
  const QuizPage(this.questions, this.saveKey, {super.key});
  final List questions;
  final String saveKey;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final picked = List.generate(widget.questions.length, (_) => <int>{});
  bool done = false;
  int score = 0;

  bool correct(int i) {
    final answers = Set<int>.from(widget.questions[i]['answers']);
    return answers.length == picked[i].length &&
        answers.containsAll(picked[i]);
  }

  Future<void> submit() async {
    var s = 0;
    for (var i = 0; i < widget.questions.length; i++) {
      if (correct(i)) s++;
    }
    setState(() {
      score = s;
      done = true;
    });
    await prefs.setString(
        widget.saveKey, 'Last score: $s/${widget.questions.length}');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          for (var i = 0; i < widget.questions.length; i++) ...[
            Text('${i + 1}. ${widget.questions[i]['question']}',
                style: Theme.of(context).textTheme.titleMedium),
            for (var j = 0; j < widget.questions[i]['options'].length; j++)
              CheckboxListTile(
                title: Text(widget.questions[i]['options'][j]),
                value: picked[i].contains(j),
                onChanged: done
                    ? null
                    : (v) => setState(() =>
                        v == true ? picked[i].add(j) : picked[i].remove(j)),
              ),
            if (done)
              Text(correct(i)
                  ? 'Correct'
                  : 'Wrong. Answer: ${(widget.questions[i]['answers'] as List).map((a) => widget.questions[i]['options'][a]).join(', ')}'),
            const Divider(),
          ],
          if (done)
            Text('Score: $score/${widget.questions.length}',
                style: Theme.of(context).textTheme.headlineSmall)
          else
            FilledButton(onPressed: submit, child: const Text('Submit')),
        ]),
      );
}
