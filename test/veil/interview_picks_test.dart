import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/veil/interview_picks.dart';
import 'package:ghostkey/server/dto/bible.dart';

void main() {
  test('a question reads its quick picks, and none when absent or malformed', () {
    final withPicks = InterviewQuestion.fromJson({
      'question': 'What is the food like in Varrow?',
      'label': 'Food',
      'heading': 'Culture',
      'picks': ['Spicy', 'Hearty', 3, 'Citrusy'],
    });
    expect(withPicks.picks, ['Spicy', 'Hearty', 'Citrusy']);
    expect(InterviewQuestion.fromJson({'question': 'q', 'label': 'l', 'heading': 'h'}).picks, isEmpty);
    expect(InterviewQuestion.fromJson({'question': 'q', 'label': 'l', 'heading': 'h', 'picks': 'Spicy'}).picks, isEmpty);
  });

  testWidgets('a pick fills the answer box', (tester) async {
    final answer = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InterviewPicks(picks: const ['Spicy', 'Hearty'], answer: answer, enabled: true)),
      ),
    );
    await tester.tap(find.text('Hearty'));
    await tester.pump();
    expect(answer.text, 'Hearty');
  });
}
