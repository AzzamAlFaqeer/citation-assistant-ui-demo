import 'models.dart';
import 'api_client.dart';

/// In-process sample-data backend for the public UI demo.
///
/// No server, no OCR, no ML models and no network. All text below is short
/// synthetic filler written for this demo. It is not taken from any book.
class DemoApi implements Api {
  DemoApi() {
    _docs = [
      DocumentInfo(file: 'sample-sleep.pdf', pages: 4, chunks: 8, ocrPages: 0),
      DocumentInfo(file: 'sample-arabic.pdf', pages: 1, chunks: 2, ocrPages: 1),
    ];
  }

  late List<DocumentInfo> _docs;
  int _polls = 0;

  static const _en = <(int, String, String)>[
    (
      1,
      '1',
      'Sleep plays a central role in memory consolidation. During slow-wave '
          'sleep, the hippocampus replays newly encoded experiences, and these '
          'reactivations drive the gradual transfer of memories to neocortical '
          'networks where they become stable long-term representations.',
    ),
    (
      1,
      '2',
      'Experiments show that a night of sleep after learning improves recall '
          'more than an equal period of wakefulness, and that depriving '
          'participants of sleep selectively impairs the consolidation of '
          'declarative memories such as word lists and facts.',
    ),
    (
      2,
      '1',
      'Taking notes by hand appears to support learning differently from '
          'typing. Because handwriting is slower, students tend to summarize '
          'and reframe ideas, which encourages deeper processing.',
    ),
  ];

  static const _ar = <(int, String, String)>[
    (
      1,
      '1',
      'تؤدي الترجمة دوراً محورياً في نقل المعرفة بين الحضارات، فقد نقلت حركة '
          'الترجمة أعمال الفلسفة والطب والفلك إلى العربية، وأضاف إليها العلماء '
          'شروحاً وتعليقات أصبحت مراجع أساسية.',
    ),
    (
      1,
      '2',
      'يرى الباحثون أن جودة الترجمة لا تقاس بالحرفية، بل بقدرتها على نقل '
          'المعنى والسياق الثقافي.',
    ),
  ];

  @override
  Future<String> health() async => 'demo-sample-data';

  @override
  Future<List<DocumentInfo>> listDocuments() async => List.of(_docs);

  @override
  Future<String> startUpload(String filename, List<int> bytes) async {
    _polls = 0;
    return 'demo-job';
  }

  @override
  Future<UploadJob> uploadStatus(String jobId) async {
    _polls++;
    if (_polls < 4) {
      return UploadJob(status: 'running', page: _polls, total: 4);
    }
    final info = DocumentInfo(
      file: 'uploaded-demo.pdf',
      pages: 4,
      chunks: 6,
      ocrPages: 0,
    );
    _docs = [..._docs.where((d) => d.file != info.file), info];
    return UploadJob(status: 'done', page: 4, total: 4, report: info);
  }

  static final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);
  static const _stop = {
    'the', 'a', 'of', 'and', 'to', 'in', 'does', 'how', 'what', 'is', 'on',
    'affect', 'affects', 'about', 'for',
  };

  Set<String> _tokens(String s) => _word
      .allMatches(s.toLowerCase())
      .map((m) => m.group(0)!)
      .where((w) => w.length > 2 && !_stop.contains(w))
      .toSet();

  static final _arabic = RegExp(r'[\u0600-\u06FF]');

  static const _titles = {
    'sample-sleep.pdf': 'Sample Research Collection',
    'sample-arabic.pdf': 'مجموعة أبحاث تجريبية',
  };

  @override
  @override
  Future<AskResult> ask(String question, {bool wholeBook = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final q = _tokens(question);
    final scored = <(double, String, int, String, String)>[];
    for (final e in _en) {
      final hit = q.intersection(_tokens(e.$3)).length;
      if (hit > 0) scored.add((hit / q.length, 'sample-sleep.pdf', e.$1, e.$2, e.$3));
    }
    for (final e in _ar) {
      final hit = q.intersection(_tokens(e.$3)).length;
      if (hit > 0) scored.add((hit / q.length, 'sample-arabic.pdf', e.$1, e.$2, e.$3));
    }
    if (scored.isEmpty) {
      throw ApiError(
        ar: 'نعتذر منك. لم نعثر على مقاطع متعلقة بسؤالك في المستندات التجريبية.',
        en: 'We are sorry. No passages in the demo documents match your question.',
        suggestionsAr: const [
          'جرّب كلمات من النص مثل: sleep memory أو الترجمة.',
          'هذه نسخة عرض بمستندات تجريبية فقط.',
        ],
        suggestionsEn: const [
          'Try words from the text, such as: sleep memory.',
          'This is a demo build with sample documents only.',
        ],
      );
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    // One language per answer, like the real backend: the top passage's
    // script wins and other scripts are dropped (never mixed).
    final topIsArabic = _arabic.hasMatch(scored.first.$5);
    final sameLang =
        scored.where((t) => _arabic.hasMatch(t.$5) == topIsArabic);
    final top = sameLang.take(wholeBook ? 10 : 3).toList();
    return AskResult(
      quotes: [
        for (final t in top)
          QuoteModel(
            text: t.$5,
            file: t.$2,
            page: t.$3,
            paragraph: t.$4,
            score: t.$1,
            method: t.$2.contains('arabic') ? 'ocr' : 'text',
            title: _titles[t.$2],
          ),
      ],
      explanation: topIsArabic
          ? 'شرح تجريبي: المقاطع أعلاه تتعلق بالموضوع الذي سألت عنه. '
              'هذه الجملة مولدة من العرض وليست نصاً من أي مصدر.'
          : 'Demo explanation: the passages above mention the topic you asked '
              'about. This sentence is generated by the demo and is not text '
              'from any source.',
      explanationLabelAr: 'شرح آلي مستخرج من المقاطع أعلاه، وليس نصاً من المرجع.',
      references: const [
        'Demo Author (2024). Synthetic sample document: sleep and memory. Demo Press.',
      ],
      notices: top.any((t) => t.$2.contains('arabic'))
          ? [
              Notice(
                ar: 'تنبيه: نص مأخوذ بالتعرف الضوئي وقد يحتوي على أخطاء.',
                en: 'Notice: OCR text may contain errors.',
              ),
            ]
          : const [],
    );
  }

  @override
  Future<SummaryResult> summarize({String? file}) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final target = file ?? _docs.first.file;
    if (_docs.every((d) => d.file != target)) {
      throw ApiError(
        ar: 'نعتذر منك. الملف غير موجود.',
        en: 'We are sorry. File not found.',
        suggestionsAr: const ['اختر مستنداً من المكتبة.'],
        suggestionsEn: const ['Pick a document from the library.'],
      );
    }
    final arabic = target.contains('arabic');
    final source = arabic ? _ar : _en;
    // Synthetic demo sections, in the book's own order, with verbatim
    // passages from the sample data above (not from any real book).
    return SummaryResult(
      file: target,
      title: _titles[target],
      pages: arabic ? 1 : 4,
      structure: 'headings',
      sections: [
        SummarySection(
          index: 1,
          title: arabic ? 'حركة الترجمة وأثرها' : 'Sleep and memory',
          pageStart: 1,
          pageEnd: 2,
          passages: [
            for (final e in source.take(2))
              SummaryPassage(
                text: e.$3,
                page: e.$1,
                paragraph: e.$2,
                method: arabic ? 'ocr' : 'text',
              ),
          ],
        ),
        if (!arabic)
          SummarySection(
            index: 2,
            title: 'Note-taking and learning',
            pageStart: 3,
            pageEnd: 4,
            passages: [
              SummaryPassage(
                text: source.last.$3,
                page: source.last.$1,
                paragraph: source.last.$2,
                method: 'text',
              ),
            ],
          ),
      ],
      reference: arabic
          ? 'م. مترجم (2023). مجموعة أبحاث تجريبية. دار العرض.'
          : 'Demo Author (2024). Synthetic sample document: sleep and memory. Demo Press.',
      notices: [
        Notice(
          ar: 'طريقة البنية: عناوين مكتشفة آلياً. راجع المستند الأصلي للتأكد من حدود الموضوعات.',
          en: 'Structure: detected headings. Check the original document for exact topic bounds.',
        ),
        Notice(
          ar: 'التلخيص انتقاء آلي لمقاطع من النص الأصلي حرفياً، وليس إعادة صياغة شاملة للمستند.',
          en: 'The summary is a machine selection of verbatim passages, not a rewritten digest of the whole document.',
        ),
      ],
    );
  }

  @override
  Future<void> deleteDocument(String file) async {
    _docs = _docs.where((d) => d.file != file).toList();
  }
}
