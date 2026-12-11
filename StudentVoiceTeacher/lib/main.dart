import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

void main() => runApp(const StudyApp());

class QA {
  final String question;
  final String answer;
  QA(this.question, this.answer);
}

class StudyApp extends StatelessWidget {
  const StudyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AI Study Teacher',
    theme: ThemeData(colorSchemeSeed: const Color(0xff4257d6), useMaterial3: true),
    home: const StudyHome(),
  );
}

class StudyHome extends StatefulWidget {
  const StudyHome({super.key});
  @override
  State<StudyHome> createState() => _StudyHomeState();
}

class _StudyHomeState extends State<StudyHome> {
  final tts = FlutterTts();
  final speech = stt.SpeechToText();
  final typed = TextEditingController();
  List<QA> items = [];
  int index = 0, correct = 0;
  String feedback = 'Upload a PDF containing questions and answers to begin.';
  String spoken = '';
  bool listening = false, busy = false;
  String language = 'English + Urdu';

  Future<void> uploadPdf() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true);
    if (result == null || result.files.single.bytes == null) return;
    setState(() { busy = true; feedback = 'Reading PDF…'; });
    try {
      final doc = PdfDocument(inputBytes: result.files.single.bytes!);
      final text = PdfTextExtractor(doc).extractText();
      doc.dispose();
      final parsed = parsePairs(text);
      setState(() {
        items = parsed; index = 0; correct = 0; spoken = ''; typed.clear();
        feedback = parsed.isEmpty
          ? 'No Q&A pairs detected. Format your PDF as Q: question and A: answer.'
          : '${parsed.length} question(s) loaded. Tap Ask Question.';
      });
    } catch (e) {
      setState(() => feedback = 'Could not read this PDF. Try a text-based PDF (not a scanned image).');
    } finally { setState(() => busy = false); }
  }

  List<QA> parsePairs(String raw) {
    final lines = raw.replaceAll('\r', '\n').split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final out = <QA>[];
    String? q; final a = <String>[];
    void save() {
      if (q != null && a.isNotEmpty) out.add(QA(q!.trim(), a.join(' ').trim()));
      q = null; a.clear();
    }
    for (final line in lines) {
      final qm = RegExp(r'^(?:Q(?:uestion)?\s*[\d.:-]*|سوال)\s*[:.)-]\s*(.+)$', caseSensitive:false).firstMatch(line);
      final am = RegExp(r'^(?:A(?:nswer)?\s*[\d.:-]*|جواب)\s*[:.)-]\s*(.*)$', caseSensitive:false).firstMatch(line);
      if (qm != null) { save(); q = qm.group(1); }
      else if (am != null && q != null) { if ((am.group(1) ?? '').isNotEmpty) a.add(am.group(1)!); }
      else if (q != null && a.isNotEmpty) { a.add(line); }
      else if (q != null) { q = '$q $line'; }
    }
    save();
    return out;
  }

  Future<void> ask() async {
    if (items.isEmpty || index >= items.length) return;
    final q = items[index].question;
    await tts.stop();
    await tts.setLanguage(language == 'Urdu' ? 'ur-PK' : 'en-US');
    await tts.speak(q);
    setState(() => feedback = 'Question ${index + 1} of ${items.length}. Speak or type your answer.');
  }

  Future<void> startListening() async {
    final granted = await Permission.microphone.request();
    if (!granted.isGranted) { setState(() => feedback = 'Microphone permission is required.'); return; }
    final available = await speech.initialize(onStatus: (s) { if (s == 'done') setState(() => listening = false); }, onError: (_) => setState(() => listening = false));
    if (!available) { setState(() => feedback = 'Speech recognition is not available on this device.'); return; }
    setState(() { listening = true; spoken = ''; });
    await speech.listen(localeId: language == 'Urdu' ? 'ur-PK' : 'en-US', onResult: (r) => setState(() => spoken = r.recognizedWords));
  }

  String normalize(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0600-\u06ff\s]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  void submit(String value) {
    if (items.isEmpty || index >= items.length) return;
    final expected = normalize(items[index].answer);
    final actual = normalize(value);
    final words = expected.split(' ').where((w) => w.length > 2).toSet();
    final matched = words.where((w) => actual.contains(w)).length;
    final ratio = words.isEmpty ? 0.0 : matched / words.length;
    final good = ratio >= 0.45 || (actual.isNotEmpty && expected.contains(actual) && actual.length > 8);
    setState(() {
      if (good) correct++;
      feedback = good
        ? 'Good answer! (${(ratio * 100).round()}% key-word match).'
        : 'Not quite. Review the answer below, then try the next question.';
      spoken = ''; typed.clear();
    });
    tts.stop();
    tts.setLanguage(language == 'Urdu' ? 'ur-PK' : 'en-US');
    tts.speak(good ? 'Correct. Well done.' : 'Please review the correct answer.');
  }

  void next() {
    if (index < items.length - 1) {
      setState(() { index++; feedback = 'Ready for the next question.'; spoken = ''; typed.clear(); });
      ask();
    } else {
      setState(() => feedback = 'Study session complete! Score: $correct / ${items.length}.');
      tts.speak('You have completed all questions. Your score is $correct out of ${items.length}.');
    }
  }

  @override
  void dispose() { tts.stop(); typed.dispose(); speech.stop(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final done = items.isNotEmpty && index == items.length - 1 && feedback.startsWith('Study session complete');
    return Scaffold(
      appBar: AppBar(title: const Text('AI Study Teacher'), centerTitle: true),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Learn from your own PDF', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Upload a Q&A PDF. Your teacher reads each question and checks your response.'),
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: busy ? null : uploadPdf, icon: const Icon(Icons.picture_as_pdf), label: Text(busy ? 'Reading…' : 'Upload questions PDF')),
        ]))),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: language, decoration: const InputDecoration(labelText: 'Teacher language', border: OutlineInputBorder()),
          items: const [DropdownMenuItem(value:'English + Urdu', child:Text('English + Urdu (English voice default)')), DropdownMenuItem(value:'English', child:Text('English')), DropdownMenuItem(value:'Urdu', child:Text('Urdu'))],
          onChanged: (v) => setState(() => language = v ?? 'English + Urdu'),
        ),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 18),
          LinearProgressIndicator(value: (index + (done ? 1 : 0)) / items.length),
          const SizedBox(height: 8),
          Text('Question ${index + 1} of ${items.length}  •  Correct: $correct', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('QUESTION', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo)),
            const SizedBox(height: 8),
            Text(items[index].question, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            FilledButton.icon(onPressed: ask, icon: const Icon(Icons.volume_up), label: const Text('Ask question aloud')),
          ]))),
          const SizedBox(height: 12),
          TextField(controller: typed, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Type your answer', hintText: 'Write your answer here…', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: listening ? () async { await speech.stop(); setState(() => listening = false); } : startListening, icon: Icon(listening ? Icons.stop : Icons.mic), label: Text(listening ? 'Stop recording' : 'Speak answer'))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton.icon(onPressed: () => submit(typed.text.trim().isNotEmpty ? typed.text : spoken), icon: const Icon(Icons.check), label: const Text('Submit'))),
          ]),
          if (spoken.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Voice detected: $spoken')),
          const SizedBox(height: 12),
          Card(color: Theme.of(context).colorScheme.surfaceContainerHighest, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TEACHER FEEDBACK', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6), Text(feedback),
            if (feedback.contains('Good answer') || feedback.contains('Not quite')) ...[
              const SizedBox(height: 10), const Text('PDF answer:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(items[index].answer),
            ],
          ]))),
          if (feedback.contains('Good answer') || feedback.contains('Not quite'))
            FilledButton.icon(onPressed: next, icon: const Icon(Icons.navigate_next), label: Text(index == items.length - 1 ? 'Finish session' : 'Next question')),
        ] else Padding(padding: const EdgeInsets.all(12), child: Text(feedback)),
        const SizedBox(height: 18),
        const Text('PDF format required', style: TextStyle(fontWeight: FontWeight.bold)),
        const SelectableText('Q: What is photosynthesis?\nA: Photosynthesis is the process by which green plants make food using sunlight.\n\nQ: What is the unit of force?\nA: The SI unit of force is the newton.'),
        const SizedBox(height: 8),
        const Text('MVP note: answer checking currently uses keyword matching, not an online generative AI model. Scanned/image-only PDFs are not supported yet.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ])),
    );
  }
}
