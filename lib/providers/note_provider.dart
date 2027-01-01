import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/note_model.dart';
import '../repositories/category_repository.dart';
import '../repositories/note_repository.dart';

enum NoteSortOption {
  updatedDesc,
  createdDesc,
  titleAsc,
}

class NoteProvider extends ChangeNotifier {
  final NoteRepository _noteRepository = NoteRepository();
  final CategoryRepository _categoryRepository = CategoryRepository();

  int? _currentUserId;
  List<NoteModel> _notes = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  bool _isGridView = true;
  String _searchQuery = '';
  int? _selectedCategoryId;
  NoteSortOption _sortOption = NoteSortOption.updatedDesc;

  int? get currentUserId => _currentUserId;
  List<NoteModel> get allNotes => _notes;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get isGridView => _isGridView;
  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;
  NoteSortOption get sortOption => _sortOption;

  List<NoteModel> get filteredNotes {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = _notes.where((note) {
      if (query.isNotEmpty) {
        final matchTitle = note.title.toLowerCase().contains(query);
        final matchContent = note.content.toLowerCase().contains(query);
        if (!matchTitle && !matchContent) return false;
      }
      if (_selectedCategoryId != null &&
          note.categoryId != _selectedCategoryId) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      switch (_sortOption) {
        case NoteSortOption.updatedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
        case NoteSortOption.createdDesc:
          return b.createdAt.compareTo(a.createdAt);
        case NoteSortOption.titleAsc:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });

    return filtered;
  }

  CategoryModel? getCategoryById(int? id) {
    if (id == null) return null;
    for (final cat in _categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  Future<void> loadForUser(int userId) async {
    _currentUserId = userId;
    _searchQuery = '';
    _selectedCategoryId = null;
    _sortOption = NoteSortOption.updatedDesc;
    _isLoading = true;
    notifyListeners();

    final loadedNotes = await _noteRepository.getAllNotes(userId);
    final loadedCategories = await _categoryRepository.getNoteCategories(userId);

    if (_currentUserId != userId) return;

    _notes = loadedNotes;
    _categories = loadedCategories;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadAll() async {
    final userId = _currentUserId;
    if (userId == null) return;

    _isLoading = true;
    notifyListeners();

    final loadedNotes = await _noteRepository.getAllNotes(userId);
    final loadedCategories = await _categoryRepository.getNoteCategories(userId);

    if (_currentUserId != userId) return;

    _notes = loadedNotes;
    _categories = loadedCategories;
    _isLoading = false;
    notifyListeners();
  }

  void clearState() {
    _currentUserId = null;
    _notes = [];
    _categories = [];
    _searchQuery = '';
    _selectedCategoryId = null;
    _sortOption = NoteSortOption.updatedDesc;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addNote(NoteModel note) async {
    final userId = _currentUserId;
    if (userId == null) return;

    await _noteRepository.insertNote(userId, note.copyWith(userId: userId));
    await loadAll();
  }

  Future<void> updateNote(NoteModel note) async {
    final userId = _currentUserId;
    if (userId == null) return;

    await _noteRepository.updateNote(userId, note.copyWith(userId: userId));
    await loadAll();
  }

  Future<void> deleteNote(int id) async {
    final userId = _currentUserId;
    if (userId == null) return;

    await _noteRepository.deleteNote(userId, id);
    await loadAll();
  }

  Future<void> togglePin(NoteModel note) async {
    final userId = _currentUserId;
    if (userId == null || note.id == null) return;

    await _noteRepository.updatePinStatus(userId, note.id!, !note.isPinned);
    await loadAll();
  }

  void toggleViewMode() {
    _isGridView = !_isGridView;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setSortOption(NoteSortOption option) {
    _sortOption = option;
    notifyListeners();
  }
}