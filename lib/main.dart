import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ArchPcccApp());
}

class ArchPcccApp extends StatelessWidget {
  const ArchPcccApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tra cứu PCCC & Kiến trúc',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6D00),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101318),
        cardTheme: CardThemeData(
          color: const Color(0xFF191E26),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
        ),
      ),
      home: const MainHomeScreen(),
    );
  }
}

class DocCategory {
  static const String all = 'Tất cả tài liệu';
  static const List<String> types = [
    'Quy chuẩn PCCC',
    'Tiêu chuẩn PCCC',
    'Tiêu chuẩn Kiến trúc',
    'Quy chuẩn Xây dựng',
    'Tài liệu khác',
  ];
}

class SourceDocument {
  final String id;
  final String title;
  final String category;
  final String content;
  final bool enabled;
  final DateTime createdAt;

  SourceDocument({
    required this.id,
    required this.title,
    required this.category,
    required this.content,
    this.enabled = true,
    required this.createdAt,
  });

  SourceDocument copyWith({
    String? title,
    String? category,
    String? content,
    bool? enabled,
  }) {
    return SourceDocument(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      content: content ?? this.content,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'content': content,
        'enabled': enabled,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SourceDocument.fromJson(Map<String, dynamic> json) => SourceDocument(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String,
        content: json['content'] as String,
        enabled: json['enabled'] as bool? ?? true,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class TextChunk {
  final String docId;
  final String docTitle;
  final String category;
  final int chunkIndex;
  final String text;

  TextChunk({
    required this.docId,
    required this.docTitle,
    required this.category,
    required this.chunkIndex,
    required this.text,
  });
}

class ScoredChunk {
  final TextChunk chunk;
  final double score;
  final List<String> matchedTerms;

  ScoredChunk({
    required this.chunk,
    required this.score,
    required this.matchedTerms,
  });
}

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  static const String _storageKey = 'arch_pccc_docs_v1';
  int _tabIndex = 0;
  List<SourceDocument> _documents = [];
  bool _loading = true;
  bool _importing = false;

  final TextEditingController _questionController = TextEditingController();
  String _selectedScope = DocCategory.all;
  String _lastQuestion = '';
  List<ScoredChunk> _results = [];
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _loadDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      _documents = _defaultSampleDocs();
      await _saveDocuments();
    } else {
      try {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        _documents = decoded
            .map((e) => SourceDocument.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _documents = _defaultSampleDocs();
      }
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_documents.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  List<SourceDocument> _defaultSampleDocs() {
    return [
      SourceDocument(
        id: 'sample_qcvn06',
        title: 'QCVN 06:2022/BXD (Trích đoạn mẫu)',
        category: 'Quy chuẩn PCCC',
        createdAt: DateTime.now(),
        content: '''
Điều 3.2.1. Lối ra thoát nạn được coi là hợp lệ nếu dẫn từ các gian phòng ở tầng 1 ra ngoài trực tiếp hoặc qua hành lang, tiền sảnh, buồng thang bộ. Từ các tầng trên tầng 1 dẫn vào buồng thang bộ hoặc trực tiếp ra ngoài qua hành lang thoát nạn.

Điều 3.2.5. Số lượng lối ra thoát nạn từ một tầng hoặc một gian phòng phải không ít hơn 2 đối với các gian phòng tập trung đông người (trên 50 người) hoặc tầng nhà có diện tích lớn hơn quy định theo nhóm nguy hiểm cháy theo công năng.

Điều 3.3.2. Chiều rộng thông thủy của bản thang bộ dùng để thoát nạn không được nhỏ hơn: 1,35 m đối với nhà nhóm F1.1; 1,2 m đối với nhà có số người trên một tầng bất kỳ lớn hơn 200 người; 0,9 m đối với tất cả các trường hợp còn lại (trừ lối đi dẫn đến chỗ làm việc đơn lẻ cho phép 0,7 m).

Điều 4.5. Khoảng cách phòng cháy chống cháy giữa các nhà ở, nhà công cộng và nhà sản xuất được xác định theo bậc chịu lửa và cấp nguy hiểm cháy kết cấu của công trình theo Bảng E.1.
''',
      ),
      SourceDocument(
        id: 'sample_tcvn3890',
        title: 'TCVN 3890:2023 (Trích đoạn mẫu)',
        category: 'Tiêu chuẩn PCCC',
        createdAt: DateTime.now(),
        content: '''
Điều 5.1. Trang bị bình chữa cháy xách tay: Tất cả các khu vực trong nhà và công trình có nguy hiểm cháy nổ đều phải trang bị bình chữa cháy xách tay, kể cả khi đã được trang bị hệ thống chữa cháy tự động. Khoảng cách di chuyển lớn nhất từ vị trí có thể xảy ra cháy đến bình chữa cháy không quá 20 m đối với hạng nguy hiểm cháy A.

Điều 6.2. Hệ thống báo cháy tự động phải được trang bị cho nhà hành chính, trụ sở làm việc cao từ 5 tầng trở lên hoặc có khối tích từ 5.000 m3 trở lên.

Điều 7.1. Hệ thống họng nước chữa cháy trong nhà được lắp đặt tại các hành lang, sảnh, buồng đệm thang máy ở vị trí dễ thấy, dễ sử dụng; tâm họng nước đặt ở độ cao 1,25 m ± 0,15 m so với mặt sàn hoàn thiện.
''',
      ),
    ];
  }

  String _normalizeText(String input) {
    var str = input.toLowerCase();
    const withDia =
        'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
    const withoutDia =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
    for (int i = 0; i < withDia.length; i++) {
      str = str.replaceAll(withDia[i], withoutDia[i]);
    }
    str = str.replaceAll(RegExp(r'[^a-z0-9\s\.\-\/]'), ' ');
    return str.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  List<TextChunk> _buildChunks(List<SourceDocument> docs) {
    final List<TextChunk> chunks = [];
    for (final doc in docs) {
      if (!doc.enabled) continue;
      if (_selectedScope != DocCategory.all && doc.category != _selectedScope) {
        continue;
      }

      final paragraphs = doc.content
          .split(RegExp(r'\n\s*\n|\r\n\s*\r\n'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      int idx = 1;
      for (final para in paragraphs) {
        if (para.length <= 650) {
          chunks.add(TextChunk(
            docId: doc.id,
            docTitle: doc.title,
            category: doc.category,
            chunkIndex: idx++,
            text: para,
          ));
        } else {
          final sentences = para.split(RegExp(r'(?<=[.;])\s+'));
          final buffer = StringBuffer();
          for (final s in sentences) {
            if (buffer.length + s.length > 550 && buffer.isNotEmpty) {
              chunks.add(TextChunk(
                docId: doc.id,
                docTitle: doc.title,
                category: doc.category,
                chunkIndex: idx++,
                text: buffer.toString().trim(),
              ));
              buffer.clear();
            }
            buffer.write('$s ');
          }
          if (buffer.isNotEmpty) {
            chunks.add(TextChunk(
              docId: doc.id,
              docTitle: doc.title,
              category: doc.category,
              chunkIndex: idx++,
              text: buffer.toString().trim(),
            ));
          }
        }
      }
    }
    return chunks;
  }

  void _runSearch() {
    final query = _questionController.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();

    final chunks = _buildChunks(_documents);
    final normQuery = _normalizeText(query);

    const stopWords = {
      'la', 'gi', 'nao', 'bao', 'nhieu', 'the', 'co', 'duoc', 'khong',
      'cac', 'cua', 'cho', 'voi', 'va', 'trong', 'khi', 'thi', 'de',
      've', 'nhu', 'quy', 'dinh', 'tieu', 'chuan', 'hoi', 'toi', 'muon', 'biet'
    };

    final queryTokens = normQuery
        .split(' ')
        .where((t) => t.length >= 2 && !stopWords.contains(t))
        .toSet()
        .toList();

    final rawWords = normQuery.split(' ').where((t) => t.isNotEmpty).toList();
    final List<String> bigrams = [];
    for (int i = 0; i < rawWords.length - 1; i++) {
      bigrams.add('${rawWords[i]} ${rawWords[i + 1]}');
    }

    final List<ScoredChunk> scored = [];

    for (final chunk in chunks) {
      final normChunk = _normalizeText(chunk.text);
      final normTitle = _normalizeText(chunk.docTitle);
      double score = 0;
      final List<String> matched = [];

      if (normQuery.length >= 6 && normChunk.contains(normQuery)) {
        score += 12.0;
      }

      for (final bg in bigrams) {
        if (normChunk.contains(bg)) {
          score += 3.5;
        }
      }

      for (final token in queryTokens) {
        if (normChunk.contains(token)) {
          score += 2.0;
          matched.add(token);
        } else if (normTitle.contains(token)) {
          score += 1.0;
        }
      }

      if (score > 0) {
        scored.add(ScoredChunk(
          chunk: chunk,
          score: score,
          matchedTerms: matched,
        ));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    setState(() {
      _lastQuestion = query;
      _results = scored.take(6).toList();
      _hasSearched = true;
    });
  }

  String _buildSynthesizedAnswer() {
    if (_results.isEmpty) {
      return 'Không tìm thấy đoạn nội dung phù hợp trong phạm vi "$_selectedScope". '
          'Hãy thử đổi phạm vi sang "Tất cả tài liệu", dùng từ khóa ngắn gọn hơn (ví dụ: lối thoát nạn, bậc chịu lửa, bình chữa cháy) hoặc nạp thêm tài liệu vào Kho.';
    }

    final buffer = StringBuffer();
    buffer.writeln(
        'Tìm thấy ${_results.length} đoạn quy định liên quan trong phạm vi "$_selectedScope":\n');

    final topCount = _results.length > 3 ? 3 : _results.length;
    for (int i = 0; i < topCount; i++) {
      final item = _results[i];
      final cleanSnippet = item.chunk.text.replaceAll('\n', ' ');
      final preview = cleanSnippet.length > 220
          ? '${cleanSnippet.substring(0, 220)}...'
          : cleanSnippet;
      buffer.writeln(
          '• Theo [${item.chunk.docTitle} - Đoạn #${item.chunk.chunkIndex}]: $preview');
    }
    buffer.write(
        '\nXem chi tiết nguyên văn từng đoạn nguồn ngay bên dưới để đối chiếu đầy đủ điều kiện và bảng tra.');
    return buffer.toString();
  }

  Future<void> _pickFileAndAdd() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt', 'md', 'json', 'csv'],
    );
    if (result == null || result.files.single.path == null) return;

    setState(() => _importing = true);
    final filePath = result.files.single.path!;
    final fileName = result.files.single.name;
    final ext = fileName.split('.').last.toLowerCase();
    String content = '';

    try {
      final file = File(filePath);
      if (ext == 'pdf') {
        final bytes = await file.readAsBytes();
        final PdfDocument document = PdfDocument(inputBytes: bytes);
        final PdfTextExtractor extractor = PdfTextExtractor(document);
        final StringBuffer sb = StringBuffer();
        for (int i = 0; i < document.pages.count; i++) {
          final pageText =
              extractor.extractText(startPageIndex: i, endPageIndex: i).trim();
          if (pageText.isNotEmpty) {
            sb.writeln('[Trang ${i + 1}]');
            sb.writeln(pageText);
            sb.writeln();
          }
        }
        document.dispose();
        content = sb.toString().trim();
        if (content.isEmpty) {
          throw Exception(
              'File PDF này là dạng ảnh scan chưa nhận diện chữ (OCR). Hãy dùng bản PDF có lớp chữ hoặc file .txt.');
        }
      } else {
        content = await file.readAsString();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _importing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi đọc file: $e')),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() => _importing = false);
    final defaultTitle = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    await _showAddDocDialog(initialTitle: defaultTitle, initialContent: content);
  }

  Future<void> _showAddDocDialog({
    String initialTitle = '',
    String initialContent = '',
  }) async {
    final titleCtrl = TextEditingController(text: initialTitle);
    final contentCtrl = TextEditingController(text: initialContent);
    String selectedCat = DocCategory.types.first;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF191E26),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Thêm tài liệu nguồn mới',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên tài liệu (VD: QCVN 06:2022/BXD)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCat,
                      decoration: const InputDecoration(
                        labelText: 'Loại tài liệu',
                        border: OutlineInputBorder(),
                      ),
                      items: DocCategory.types
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(t),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedCat = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contentCtrl,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: 'Nội dung văn bản quy chuẩn / tiêu chuẩn',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () async {
                        final title = titleCtrl.text.trim();
                        final text = contentCtrl.text.trim();
                        if (title.isEmpty || text.isEmpty) return;

                        final newDoc = SourceDocument(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          title: title,
                          category: selectedCat,
                          content: text,
                          createdAt: DateTime.now(),
                        );

                        setState(() {
                          _documents.insert(0, newDoc);
                        });
                        await _saveDocuments();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.save),
                      label: const Text('Lưu vào kho tài liệu'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tabIndex == 0
              ? 'Tra cứu PCCC & Kiến trúc'
              : 'Kho tài liệu (${_documents.length})',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF141820),
      ),
      body: _tabIndex == 0 ? _buildSearchTab() : _buildLibraryTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.question_answer_outlined),
            selectedIcon: Icon(Icons.question_answer),
            label: 'Hỏi & Dẫn nguồn',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_copy_outlined),
            selectedIcon: Icon(Icons.folder_copy),
            label: 'Kho tài liệu',
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTab() {
    final activeDocsCount = _documents.where((d) {
      if (!d.enabled) return false;
      if (_selectedScope == DocCategory.all) return true;
      return d.category == _selectedScope;
    }).length;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          color: const Color(0xFF141820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.filter_alt_outlined,
                      size: 18, color: Colors.orangeAccent),
                  const SizedBox(width: 8),
                  const Text('Phạm vi:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedScope,
                      isDense: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: DocCategory.all,
                          child: Text('Toàn bộ tài liệu đang bật'),
                        ),
                        ...DocCategory.types.map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: Text('Loại: $type'),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedScope = val);
                          if (_questionController.text.trim().isNotEmpty) {
                            _runSearch();
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Đang áp dụng trên $activeDocsCount tài liệu trong phạm vi chọn',
                style: TextStyle(fontSize: 12, color: Colors.grey[400]),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _runSearch(),
                      decoration: InputDecoration(
                        hintText:
                            'Đặt câu hỏi (VD: chiều rộng thang thoát nạn...)',
                        filled: true,
                        fillColor: const Color(0xFF1E242E),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: _questionController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _questionController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _runSearch,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Icon(Icons.search),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: !_hasSearched
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department_outlined,
                            size: 56,
                            color: Colors.orangeAccent.withValues(alpha: 0.8)),
                        const SizedBox(height: 12),
                        const Text(
                          'Nhập câu hỏi để tra cứu quy chuẩn, tiêu chuẩn',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Bạn có thể lọc riêng 1 loại tài liệu hoặc quét toàn bộ kho dữ liệu và nhận đoạn trích dẫn gốc.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 13, color: Colors.grey[400]),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.auto_awesome,
                                    size: 18, color: Colors.orangeAccent),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Trả lời cho: "$_lastQuestion"',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 18),
                            Text(
                              _buildSynthesizedAnswer(),
                              style: const TextStyle(height: 1.45, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_results.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          'ĐOẠN NGUỒN TRÍCH DẪN (${_results.length})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                            color: Colors.orangeAccent.shade100,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._results.map((item) => _buildCitationCard(item)),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildCitationCard(ScoredChunk item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.chunk.category,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.orangeAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${item.chunk.docTitle} • Đoạn #${item.chunk.chunkIndex}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Sao chép trích dẫn',
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () {
                    final cite =
                        '[${item.chunk.docTitle} - ${item.chunk.category} - Đoạn #${item.chunk.chunkIndex}]\n${item.chunk.text}';
                    Clipboard.setData(ClipboardData(text: cite));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã sao chép đoạn trích dẫn'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  left: BorderSide(
                    color: Colors.orangeAccent.withValues(alpha: 0.8),
                    width: 3,
                  ),
                ),
              ),
              child: Text(
                item.chunk.text,
                style: const TextStyle(fontSize: 13.5, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLibraryTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _importing ? null : _pickFileAndAdd,
                  icon: _importing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file),
                  label: Text(_importing
                      ? 'Đang trích xuất...'
                      : 'Nạp PDF / TXT / MD'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddDocDialog(),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Dán văn bản'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _documents.isEmpty
              ? const Center(child: Text('Chưa có tài liệu nào trong kho.'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _documents.length,
                  itemBuilder: (ctx, index) {
                    final doc = _documents[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        title: Text(
                          doc.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${doc.category} • ${doc.content.length} ký tự',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[400]),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: doc.enabled,
                              onChanged: (val) async {
                                setState(() {
                                  _documents[index] =
                                      doc.copyWith(enabled: val);
                                });
                                await _saveDocuments();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent),
                              onPressed: () async {
                                setState(() {
                                  _documents.removeAt(index);
                                });
                                await _saveDocuments();
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
