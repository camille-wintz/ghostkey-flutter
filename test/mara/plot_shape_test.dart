import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/mara/plot_shape.dart';
import 'package:ghostkey/server/dto/plan.dart';
import 'package:ghostkey/server/dto/plots.dart';

// A board as Mara's list draws it: its beats on its structure's curve.

Map<String, dynamic> _beat(String key, double rise, {bool turn = false}) => {
  'key': key,
  'label': key,
  'hint': '',
  'rise': rise,
  if (turn) 'turn': true,
};

final _structure = StoryTemplate.fromJson({
  'id': 't',
  'name': 'Two Acts',
  'nodes': [
    {
      'key': 'one',
      'title': 'One',
      'beats': [_beat('a', 0.2), _beat('b', 0.6)],
    },
    {
      'key': 'two',
      'title': 'Two',
      'beats': [_beat('c', 1, turn: true), _beat('d', 0.4)],
    },
  ],
});

Map<String, dynamic> _card(String id, {String? key, String says = 'x'}) => {
  'id': id,
  'key': ?key,
  'title': id,
  'description': says,
};
Map<String, dynamic> _label(String id) => {'id': id, 'kind': 'label', 'title': id, 'description': ''};

StoryMap _board(List<Map<String, dynamic>> nodes, {String? on = 't'}) =>
    StoryMap.fromJson({'id': 'm', 'template_id': on, 'name': null, 'source': 'authored', 'nodes': nodes});

Plot _plot({String mode = 'cards', String source = 'author', int words = 0}) =>
    Plot.fromJson({'id': 'p', 'mode': mode, 'source': source, 'words': words, 'story_map_id': 'm'});

void main() {
  test('beats sit on the curve, a section apart, the moon behind the turn', () {
    final shape = plotShape(
      _board([
        _label('One'),
        _card('1', key: 'a'),
        _card('2', key: 'b'),
        _label('Two'),
        _card('3', key: 'c', says: ' '),
        _card('4', key: 'd'),
      ]),
      _structure,
    );
    expect([for (final b in shape.beats) b.rise], [0.2, 0.6, 1, 0.4]);
    expect([for (final b in shape.beats) b.at], [0.5, 1.5, 3.3, 4.3]);
    expect(shape.length, 4.8);
    expect(shape.turn, 2);
    expect(shape.open, 1);
  });

  test("a beat the author added stands between its neighbours, or level with the end's", () {
    final shape = plotShape(
      _board([_card('0'), _card('1', key: 'a'), _card('new'), _card('2', key: 'b'), _card('last')]),
      _structure,
    );
    expect([for (final b in shape.beats) b.rise], [0.2, 0.2, closeTo(0.4, 1e-9), 0.6, 0.6]);
  });

  test('with no structure the string is level and ends under the moon; labels alone are no beats', () {
    final shape = plotShape(_board([_card('1'), _card('2')], on: null), null);
    expect([for (final b in shape.beats) b.rise], [0.5, 0.5]);
    expect(shape.turn, 1);
    expect(plotShape(_board([_label('One'), _label('Two')]), _structure).beats, isEmpty);
  });

  test('a shape repeated a book turns on the last', () {
    final shape = plotShape(
      _board([_card('1', key: 'c'), _card('2', key: 'a'), _card('3', key: 'c'), _card('4', key: 'd')]),
      _structure,
    );
    expect(shape.turn, 2);
  });

  test('the line under a name says how it is worked', () {
    final board = _board([_card('1', key: 'a')]);
    final shape = plotShape(board, _structure);
    expect(plotFact(_plot(), board: board, structure: _structure, shape: shape), 'Two Acts, 1 beat');
    expect(
      plotFact(
        _plot(source: 'found'),
        board: board,
        structure: _structure,
        shape: shape,
      ),
      'Two Acts, read from your book',
    );
    final own = _board([_card('1'), _card('2')], on: null);
    expect(plotFact(_plot(), board: own, shape: plotShape(own, null)), 'Your own shape, 2 beats');
    // The catalog is still on its way.
    expect(plotFact(_plot(), board: board, shape: shape), 'Cards');
    expect(plotFact(_plot(mode: 'outline', words: 1240), shape: PlotShape.empty), 'Outline, 1 240 words');
    expect(plotFact(_plot(mode: 'chat'), shape: PlotShape.empty), 'Conversation');
  });
}
