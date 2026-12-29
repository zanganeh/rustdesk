import 'package:flutter_hbb/utils/display_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final laptop = screenKey(0, 0, 1440, 900);
  final external = screenKey(1440, 0, 4000, 1440);
  final office = screenKey(-1920, 0, 0, 1080);
  final away = [laptop, external];

  test('without a saved layout, display i goes to screen i', () {
    expect(loadDisplayLayout('', away, 3), [0, 1]);
    expect(
        loadDisplayLayout('', [...away, office], 2), [0, 1, kNoRemoteDisplay]);
  });

  test('three remote displays on two screens: any two can be chosen', () {
    for (var a = 0; a < 3; a++) {
      for (var b = 0; b < 3; b++) {
        if (a == b) continue;
        final raw = saveDisplayLayout('', away, [a, b]);
        expect(loadDisplayLayout(raw, away, 3), [a, b]);
      }
    }
  });

  test('the layout follows the screen, not the order screens are listed', () {
    final raw = saveDisplayLayout('', away, [2, 0]);
    expect(loadDisplayLayout(raw, [external, laptop], 3), [0, 2]);
  });

  test('each local screen setup keeps its own layout', () {
    var raw = saveDisplayLayout('', away, [2, 0]);
    raw = saveDisplayLayout(raw, [laptop, office], [1, 2]);
    expect(loadDisplayLayout(raw, away, 3), [2, 0]);
    expect(loadDisplayLayout(raw, [laptop, office], 3), [1, 2]);
    expect(loadDisplayLayout(raw, [external, office], 3), [0, 1]);
  });

  test('a remote display that is gone leaves its screen free', () {
    final raw = saveDisplayLayout('', away, [2, 0]);
    expect(loadDisplayLayout(raw, away, 2), [kNoRemoteDisplay, 0]);
    final onlyThird = saveDisplayLayout('', away, [2, kNoRemoteDisplay]);
    expect(loadDisplayLayout(onlyThird, away, 2), [0, 1]);
  });

  test('damaged settings fall back to the default', () {
    final setup = screenSetupKey(away);
    for (final raw in [
      'x',
      '[]',
      '{"$setup":3}',
      '{"$setup":{"$laptop":"1"}}',
      '{"$setup":{"$laptop":-5,"$external":99}}'
    ]) {
      expect(loadDisplayLayout(raw, away, 3), [0, 1], reason: raw);
    }
    final duplicate = '{"$setup":{"$laptop":1,"$external":1}}';
    expect(loadDisplayLayout(duplicate, away, 3), [1, kNoRemoteDisplay]);
  });

  test('choosing a display that is already shown swaps the screens', () {
    expect(assignDisplay([0, 1], 0, 1), [1, 0]);
    expect(assignDisplay([0, 1], 1, 2), [0, 2]);
    expect(assignDisplay([0, 1], 0, kNoRemoteDisplay), [kNoRemoteDisplay, 1]);
    expect(assignDisplay([kNoRemoteDisplay, 1], 0, 1), [1, kNoRemoteDisplay]);
    expect(assignDisplay([0, 1], 0, 0), [0, 1]);
  });

  test('free screens get no window', () {
    expect(displayAssignments([kNoRemoteDisplay, 2]).toString(), '[1->2]');
    expect(displayAssignments([2, 0]).toString(), '[0->2, 1->0]');
  });
}
