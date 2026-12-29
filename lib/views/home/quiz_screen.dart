import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/services/quiz_service.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/viewmodels/quiz_viewmodel.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final QuizViewModel _viewModel = QuizViewModel();

  String? get selectedCategory => _viewModel.selectedCategory;
  List<QuizQuestion> get questions => _viewModel.questions;
  int get currentQuestion => _viewModel.currentQuestion;
  int get score => _viewModel.score;
  int? get selectedAnswer => _viewModel.selectedAnswer;
  bool get answerSubmitted => _viewModel.answerSubmitted;
  bool get resultSaved => _viewModel.resultSaved;
  bool get showingHistory => _viewModel.showingHistory;

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void startQuiz(String categoryId) => _viewModel.startQuiz(categoryId);

  void selectAnswer(int index) => _viewModel.selectAnswer(index);

  Future<void> nextQuestion() => _viewModel.nextQuestion();

  void restartQuiz() => _viewModel.restartQuiz();

  void backToCategories() => _viewModel.backToCategories();

  String _formatDate(Map<String, dynamic> data) {
    final ts = data['createdAt'];
    DateTime? dt;
    if (ts is Timestamp) {
      dt = ts.toDate().toLocal();
    } else if (data['completedAtIso'] != null) {
      dt = DateTime.tryParse(data['completedAtIso'].toString())?.toLocal();
    }
    if (dt == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  IconData _categoryIcon(String categoryId) {
    switch (categoryId) {
      case 'Plants':
        return Icons.local_florist;
      case 'Animals':
        return Icons.pets;
      case 'Plant Diseases':
        return Icons.health_and_safety;
      case 'Birds & Insects':
        return Icons.flutter_dash;
      case 'Aquatic & Reptiles':
        return Icons.water;
      default:
        return Icons.quiz;
    }
  }

  Color _categoryColor(String categoryId) {
    switch (categoryId) {
      case 'Plants':
        return Colors.green;
      case 'Animals':
        return Colors.orange;
      case 'Plant Diseases':
        return Colors.red;
      case 'Birds & Insects':
        return Colors.teal;
      case 'Aquatic & Reptiles':
        return Colors.blue;
      default:
        return Colors.purple;
    }
  }

  Widget _buildHistoryView() {
    final stream = _viewModel.quizResultsStream;

    if (!_viewModel.hasSignedInUser || stream == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Please login to view your quiz history.'),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load quiz history. Please try again.'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF347A45)),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events_outlined, size: 75, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text(
                    'No Quiz Results Yet',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Complete any quiz category to track your scores here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _viewModel.closeHistory,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF347A45),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Play a Quiz'),
                  ),
                ],
              ),
            ),
          );
        }

        int bestScore = 0;
        double sumPct = 0;
        for (final doc in docs) {
          final data = doc.data();
          final sc = (data['score'] as num?)?.toInt() ?? 0;
          final pct = (data['percentage'] as num?)?.toDouble() ?? 0.0;
          if (sc > bestScore) bestScore = sc;
          sumPct += pct;
        }
        final avgPct = sumPct / docs.length;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: const Color(0xFF347A45),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statColumn('Quizzes', '${docs.length}'),
                      _statColumn('Best Score', '$bestScore / 10'),
                      _statColumn('Avg Score', '${avgPct.toStringAsFixed(0)}%'),
                    ],
                  ),
                ),
              );
            }

            final doc = docs[index - 1];
            final data = doc.data();
            final category = (data['category'] ?? 'All Nature').toString();
            final sc = (data['score'] as num?)?.toInt() ?? 0;
            final total = (data['totalQuestions'] as num?)?.toInt() ?? 10;
            final pct = (data['percentage'] as num?)?.toDouble() ?? 0.0;
            final dateStr = _formatDate(data);

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: _categoryColor(category).withValues(alpha: 0.14),
                  child: Icon(_categoryIcon(category), color: _categoryColor(category)),
                ),
                title: Text(
                  category,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Score: $sc / $total (${pct.toStringAsFixed(0)}%)${dateStr.isNotEmpty ? " • $dateStr" : ""}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    _viewModel.deleteQuizResult(doc.id);
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _statColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildCategoryLobby() {
    final stream = _viewModel.quizResultsStream;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Choose Quiz Category',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Test your knowledge with 10-question rounds and track your personal quiz history.',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 16),

        if (stream != null)
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              final count = snapshot.data?.docs.length ?? 0;
              final latest = count > 0 ? snapshot.data!.docs.first.data() : null;
              return Card(
                margin: const EdgeInsets.only(bottom: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE2F2E3),
                    child: Icon(Icons.emoji_events, color: Color(0xFF347A45)),
                  ),
                  title: Text(
                    AppStrings.tr('quiz_history'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    latest == null
                        ? 'No quizzes played yet — pick a category below!'
                        : 'Last: ${latest['category']} (${latest['score']}/${latest['totalQuestions']})',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _viewModel.openHistory,
                ),
              );
            },
          ),

        ...QuizService.categories.map((cat) {
          final color = _categoryColor(cat.id);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(_categoryIcon(cat.id), color: color, size: 28),
              ),
              title: Text(
                cat.title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(cat.subtitle),
              ),
              trailing: const Icon(Icons.play_arrow_rounded, color: Color(0xFF347A45), size: 30),
              onTap: () => startQuiz(cat.id),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCompletionView() {
    final pct = questions.isNotEmpty ? (score / questions.length) * 100.0 : 0.0;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emoji_events,
              size: 100,
              color: Colors.orange,
            ),
            const SizedBox(height: 20),
            const Text(
              'Quiz Completed!',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              selectedCategory ?? 'All Nature',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 15),
            Text(
              'Your Score: $score / ${questions.length} (${pct.toStringAsFixed(0)}%)',
              style: const TextStyle(
                fontSize: 22,
                color: Color(0xFF347A45),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              score >= 8
                  ? 'Excellent! Great Job!'
                  : score >= 5
                      ? 'Good Try! Keep Learning!'
                      : 'Keep Practicing!',
              style: const TextStyle(fontSize: 18),
            ),
            if (resultSaved) ...[
              const SizedBox(height: 10),
              const Text(
                'Result saved to your quiz history.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: restartQuiz,
                icon: const Icon(Icons.refresh),
                label: const Text('Play Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF347A45),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _viewModel.openHistory,
                icon: const Icon(Icons.history),
                label: Text(AppStrings.tr('quiz_history')),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: backToCategories,
              child: const Text('Choose Another Category'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveQuizView() {
    final q = questions[currentQuestion];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Question ${currentQuestion + 1} of ${questions.length}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF347A45),
                ),
              ),
              const Spacer(),
              Chip(
                label: Text('Score: $score'),
                backgroundColor: Colors.green.shade100,
                labelStyle: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
              ),
            ],
          ),

          const SizedBox(height: 10),

          LinearProgressIndicator(
            value: (currentQuestion + 1) / questions.length,
            backgroundColor: Colors.grey.shade300,
            color: const Color(0xFF347A45),
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),

          const SizedBox(height: 22),

          Text(
            q.question,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 18),

          Expanded(
            child: ListView.builder(
              itemCount: q.options.length,
              itemBuilder: (context, index) {
                final options = q.options;
                final correctAnswer = q.answer;
                Color optionColor = Theme.of(context).cardColor;

                if (answerSubmitted) {
                  if (index == correctAnswer) {
                    optionColor = Colors.green.withValues(alpha: 0.2);
                  } else if (index == selectedAnswer) {
                    optionColor = Colors.red.withValues(alpha: 0.2);
                  }
                }

                return Card(
                  color: optionColor,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: answerSubmitted &&
                              (index == correctAnswer || index == selectedAnswer)
                          ? index == correctAnswer
                              ? Colors.green
                              : Colors.red
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: ListTile(
                    title: Text(
                      options[index],
                      style: const TextStyle(fontSize: 16),
                    ),
                    trailing: answerSubmitted && index == correctAnswer
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : answerSubmitted && index == selectedAnswer
                            ? const Icon(Icons.cancel, color: Colors.red)
                            : null,
                    onTap: () => selectAnswer(index),
                  ),
                );
              },
            ),
          ),

          if (answerSubmitted)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedAnswer == q.answer
                        ? 'Correct Answer! Well Done!'
                        : 'Wrong Answer! Correct: ${q.options[q.answer]}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: selectedAnswer == q.answer ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    q.explanation,
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
            ),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: answerSubmitted ? nextQuestion : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF347A45),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(15),
              ),
              child: Text(
                currentQuestion == questions.length - 1 ? 'Finish Quiz' : 'Next Question',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final bool quizCompleted =
            selectedCategory != null && currentQuestion >= questions.length;

        return ValueListenableBuilder<String>(
          valueListenable: AppSettings.language,
          builder: (context, _, _) {
            return Scaffold(
              appBar: AppBar(
                title: Text(
                  showingHistory
                      ? AppStrings.tr('quiz_history')
                      : selectedCategory ?? AppStrings.tr('interactive_quizzes'),
                ),
                backgroundColor: const Color(0xFF347A45),
                foregroundColor: Colors.white,
                leading: showingHistory
                    ? IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _viewModel.closeHistory,
                      )
                    : selectedCategory != null
                        ? IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: backToCategories,
                          )
                        : null,
                actions: [
                  if (!showingHistory)
                    IconButton(
                      tooltip: AppStrings.tr('quiz_history'),
                      icon: const Icon(Icons.history),
                      onPressed: _viewModel.openHistory,
                    ),
                ],
              ),
              body: showingHistory
                  ? _buildHistoryView()
                  : selectedCategory == null
                      ? _buildCategoryLobby()
                      : quizCompleted
                          ? _buildCompletionView()
                          : _buildActiveQuizView(),
            );
          },
        );
      },
    );
  }
}
