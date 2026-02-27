import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartNoteApp());
}

class Note {
  final int id;
  final String title;
  final String content;
  final DateTime updatedAt;

  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as int,
      title: json['title'] as String,
      content: json['content'] as String,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Note copyWith({
    int? id,
    String? title,
    String? content,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SmartNoteApp extends StatelessWidget {
  const SmartNoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Note',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _storageKey = 'smart_notes';

  final List<Note> _notes = [];
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  SharedPreferences? _prefs;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
    _loadNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    _prefs = await SharedPreferences.getInstance();
    final String? raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _notes
        ..clear()
        ..addAll(
          decoded.map((item) => Note.fromJson(item as Map<String, dynamic>)),
        );
      _sortNotes();
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveNotes() async {
    final String encoded = jsonEncode(
      _notes.map((note) => note.toJson()).toList(),
    );
    await _prefs?.setString(_storageKey, encoded);
  }

  void _sortNotes() {
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> _openEditor({Note? note}) async {
    final Note? result = await Navigator.of(context).push<Note>(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(initialNote: note),
      ),
    );
    if (!mounted || result == null) return;

    final int existingIndex = _notes.indexWhere((n) => n.id == result.id);
    setState(() {
      if (existingIndex >= 0) {
        _notes[existingIndex] = result;
      } else {
        _notes.add(result);
      }
      _sortNotes();
    });
    await _saveNotes();
  }

  Future<bool?> _confirmDelete() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa ghi chú này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<bool> _handleDeleteConfirm(Note note) async {
    final bool shouldDelete = await _confirmDelete() ?? false;
    if (!shouldDelete) return false;

    setState(() {
      _notes.removeWhere((n) => n.id == note.id);
    });
    await _saveNotes();
    return true;
  }

  String _formatDate(DateTime dateTime) {
    final DateTime local = dateTime.toLocal();
    final String day = local.day.toString().padLeft(2, '0');
    final String month = local.month.toString().padLeft(2, '0');
    final String year = local.year.toString();
    final String hour = local.hour.toString().padLeft(2, '0');
    final String minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  List<Note> get _filteredNotes {
    if (_query.isEmpty) return _notes;
    return _notes
        .where((note) => note.title.toLowerCase().contains(_query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final List<Note> visibleNotes = _filteredNotes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Note - Thân Việt Thành-2351160552'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Tìm theo tiêu đề...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: visibleNotes.isEmpty
                      ? _buildEmptyState()
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          child: MasonryGridView.count(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            itemCount: visibleNotes.length,
                            itemBuilder: (context, index) {
                              final Note note = visibleNotes[index];
                              final String displayTitle = note.title.trim().isEmpty
                                  ? '(Không tiêu đề)'
                                  : note.title;
                              return Dismissible(
                                key: ValueKey(note.id),
                                direction: DismissDirection.horizontal,
                                confirmDismiss: (_) => _handleDeleteConfirm(note),
                                background: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.only(left: 16),
                                  child: const Icon(Icons.delete, color: Colors.white),
                                ),
                                secondaryBackground: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 16),
                                  child: const Icon(Icons.delete, color: Colors.white),
                                ),
                                child: InkWell(
                                  onTap: () => _openEditor(note: note),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Card(
                                    elevation: 3,
                                    shadowColor: Colors.black26,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            note.content.trim().isEmpty
                                                ? '(Không có nội dung)'
                                                : note.content.trim(),
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            softWrap: true,
                                            style: TextStyle(
                                              color: Colors.grey.shade700,
                                              height: 1.35,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Align(
                                            alignment: Alignment.bottomRight,
                                            child: Text(
                                              _formatDate(note.updatedAt),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: 0.22,
              child: Icon(
                Icons.sticky_note_2_outlined,
                size: 130,
                color: Colors.blueGrey.shade400,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Bạn chưa có ghi chú nào, hãy tạo mới nhé!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NoteEditorScreen extends StatefulWidget {
  final Note? initialNote;

  const NoteEditorScreen({super.key, this.initialNote});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialNote?.title ?? '');
    _contentController = TextEditingController(text: widget.initialNote?.content ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveAndExit() async {
    final String title = _titleController.text.trim();
    final String content = _contentController.text.trimRight();
    final bool isNew = widget.initialNote == null;

    if (title.isEmpty && content.isEmpty && isNew) {
      Navigator.of(context).pop();
      return;
    }

    final Note result = (widget.initialNote ?? _createEmptyNote()).copyWith(
      title: title,
      content: content,
      updatedAt: DateTime.now(),
    );

    Navigator.of(context).pop(result);
  }

  Note _createEmptyNote() {
    return Note(
      id: DateTime.now().microsecondsSinceEpoch,
      title: '',
      content: '',
      updatedAt: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _saveAndExit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.initialNote == null ? 'Tạo ghi chú' : 'Chỉnh sửa ghi chú'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _saveAndExit,
          ),
        ),
        body: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
          child: Column(
            children: [
              TextField(
                controller: _titleController,
                maxLines: 1,
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  hintText: 'Tiêu đề',
                  border: InputBorder.none,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TextField(
                  controller: _contentController,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLines: null,
                  expands: true,
                  decoration: const InputDecoration(
                    hintText: 'Bắt đầu nhập nội dung...',
                    border: InputBorder.none,
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
