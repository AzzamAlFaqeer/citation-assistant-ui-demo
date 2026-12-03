import 'package:citation_assistant/demo_api.dart';
import 'package:citation_assistant/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('demo backend answers a matching question with quotes', () async {
    final r = await DemoApi().ask('How does sleep affect memory consolidation?');
    expect(r.quotes, isNotEmpty);
    expect(r.quotes.first.file, 'sample-sleep.pdf');
    expect(r.references, isNotEmpty);
  });

  test('demo backend refuses politely when nothing matches', () async {
    expect(
      DemoApi().ask('zzzzqqqq xxxxyyyy'),
      throwsA(isA<ApiError>()),
    );
  });

  test('demo summarize returns sections with verbatim passages', () async {
    final r = await DemoApi().summarize(file: 'sample-sleep.pdf');
    expect(r.sections.length, 2);
    expect(r.sections.first.title, 'Sleep and memory');
    expect(r.sections.first.passages, isNotEmpty);
    expect(r.sections.first.passages.first.page, 1);
    expect(r.reference, isNotEmpty);
    expect(r.notices, isNotEmpty);
  });

  test('demo summarize defaults to the first document', () async {
    final r = await DemoApi().summarize();
    expect(r.file, 'sample-sleep.pdf');
  });

  test('demo upload reports progress then a finished document', () async {
    final api = DemoApi();
    final id = await api.startUpload('x.pdf', const [1, 2, 3]);
    UploadJob job;
    var polls = 0;
    do {
      job = await api.uploadStatus(id);
      polls++;
    } while (job.status != 'done' && polls < 10);
    expect(job.report?.file, 'uploaded-demo.pdf');
    expect((await api.listDocuments()).map((d) => d.file),
        contains('uploaded-demo.pdf'));
  });
}
