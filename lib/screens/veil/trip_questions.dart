import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/jobs.dart';
import '../wisp/job_question_card.dart';

typedef TripAnswer = ({String questionId, String optionId, String? text});

/// What the planner asks before a trip can be planned, one question at a
/// time; the last answer sends them all and the trip is planned again.
class TripQuestions extends StatefulWidget {
  const TripQuestions({
    super.key,
    required this.mode,
    required this.questions,
    required this.step,
    required this.onAnswer,
  });
  final String mode;
  final List<JobQuestion> questions;

  /// What the planner is doing with these answers; null when it isn't.
  final String? step;
  final Future<void> Function(List<TripAnswer> answers) onAnswer;

  @override
  State<TripQuestions> createState() => _TripQuestionsState();
}

class _TripQuestionsState extends State<TripQuestions> {
  final List<TripAnswer> _answers = [];

  Future<void> _answer(JobQuestionOption option, String? text) async {
    final question = widget.questions[_answers.length];
    final answer = (questionId: question.id, optionId: option.id, text: text);
    if (_answers.length + 1 < widget.questions.length) {
      setState(() => _answers.add(answer));
      return;
    }
    await widget.onAnswer([..._answers, answer]);
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final next = _answers.length < widget.questions.length ? widget.questions[_answers.length] : null;
    final italic = DsStyle.prose(const DsStep(16, 22), color: Ds.mid).copyWith(fontStyle: FontStyle.italic);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.mode.isEmpty
              ? 'A question or two before this trip can be planned.'
              : '“${widget.mode}” — a question or two before this trip can be planned.',
          style: italic,
        ),
        const SizedBox(height: 10),
        if (step != null)
          Text(step, style: italic.copyWith(color: Ds.accent300))
        else if (next != null)
          JobQuestionCard(key: ValueKey(next.id), question: next, onAnswer: _answer),
      ],
    );
  }
}
