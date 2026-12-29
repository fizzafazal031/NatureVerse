import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../services/quiz_service.dart';

/// ViewModel managing interactive quiz state, scoring, and user quiz history.
class QuizViewModel extends ChangeNotifier {
  final QuizService _quizService;

  QuizViewModel({QuizService? quizService})
      : _quizService = quizService ?? QuizService.instance;

  String? _selectedCategory;
  List<QuizQuestion> _questions = [];
  int _currentQuestion = 0;
  int _score = 0;
  int? _selectedAnswer;
  bool _answerSubmitted = false;
  bool _resultSaved = false;
  bool _showingHistory = false;

  String? get selectedCategory => _selectedCategory;
  List<QuizQuestion> get questions => _questions;
  int get currentQuestion => _currentQuestion;
  int get score => _score;
  int? get selectedAnswer => _selectedAnswer;
  bool get answerSubmitted => _answerSubmitted;
  bool get resultSaved => _resultSaved;
  bool get showingHistory => _showingHistory;

  bool get hasSignedInUser =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  Stream<QuerySnapshot<Map<String, dynamic>>>? get quizResultsStream =>
      _quizService.quizResultsStream();

  void startQuiz(String categoryId) {
    _selectedCategory = categoryId;
    _questions = _quizService.getQuestionsForCategory(categoryId, count: 10);
    _currentQuestion = 0;
    _score = 0;
    _selectedAnswer = null;
    _answerSubmitted = false;
    _resultSaved = false;
    _showingHistory = false;
    notifyListeners();
  }

  void selectAnswer(int index) {
    if (_answerSubmitted || _currentQuestion >= _questions.length) return;
    _selectedAnswer = index;
    _answerSubmitted = true;
    if (index == _questions[_currentQuestion].answer) {
      _score++;
    }
    notifyListeners();
  }

  Future<void> nextQuestion() async {
    if (_currentQuestion < _questions.length - 1) {
      _currentQuestion++;
      _selectedAnswer = null;
      _answerSubmitted = false;
      notifyListeners();
    } else {
      _currentQuestion = _questions.length;
      notifyListeners();

      final saved = await _quizService.saveQuizResult(
        category: _selectedCategory ?? 'All Nature',
        score: _score,
        totalQuestions: _questions.length,
      );
      _resultSaved = saved;
      notifyListeners();
    }
  }

  void restartQuiz() {
    if (_selectedCategory != null) {
      startQuiz(_selectedCategory!);
    }
  }

  void backToCategories() {
    _selectedCategory = null;
    _questions = [];
    _currentQuestion = 0;
    _score = 0;
    _selectedAnswer = null;
    _answerSubmitted = false;
    _resultSaved = false;
    _showingHistory = false;
    notifyListeners();
  }

  void openHistory() {
    _showingHistory = true;
    notifyListeners();
  }

  void closeHistory() {
    _showingHistory = false;
    notifyListeners();
  }

  Future<void> deleteQuizResult(String docId) {
    return _quizService.deleteQuizResult(docId);
  }
}
