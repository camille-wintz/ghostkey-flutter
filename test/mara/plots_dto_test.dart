import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/plan.dart';
import 'package:ghostkey/server/dto/plots.dart';

void main() {
  test('a found list reads off a candidates result and keeps each line whole', () {
    final list = PlotCandidate.listFrom({
      'candidates': [
        {
          'key': 'k1',
          'name': 'The war',
          'line': 'main',
          'about': 'It ends.',
          'chapters': [1, 2],
        },
      ],
      'outline_stamp': 's',
    })!;
    expect(list.single.key, 'k1');
    expect(list.single.raw['chapters'], [1, 2]);
    expect(PlotCandidate.listFrom({'plot_id': 'p'}), isNull);
  });

  test('a plot reads its mode and titles itself when unnamed', () {
    final plot = Plot.fromJson({'id': 'p', 'name': null, 'about': '', 'line': 'main', 'mode': 'chat', 'words': 0});
    expect(plot.mode, PlotMode.chat);
    expect(plot.title, 'Conversation');
  });

  test('a proposal from a named outline is that page’s, not the main outline’s', () {
    final ref = PlanRef.fromJson({'kind': 'outline', 'plot_id': 'p1'});
    expect(ref.isOutline('p1'), isTrue);
    expect(ref.isOutline(null), isFalse);
    expect(const PlanRef.prose().isOutline(null), isTrue);
    expect(PlanRef.fromJson({'kind': 'map', 'map_id': 'm'}).isOutline(null), isFalse);
  });
}
