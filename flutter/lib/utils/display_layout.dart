import 'dart:convert';

/// Which remote display is shown on which local screen when
/// "Use all my displays for the remote session" is enabled.
///
/// Kept free of Flutter imports, so it can be tested with the plain Dart VM.

/// The local screen is left free.
const int kNoRemoteDisplay = -1;

/// Peer option that holds the saved layouts, one per local screen arrangement.
const String kPeerOptionDisplayLayouts = 'display-layouts';

/// Identifies a local screen by its position and size, because the order in
/// which the system lists the screens may change.
String screenKey(num left, num top, num right, num bottom) =>
    '${left.round()},${top.round()},'
    '${(right - left).round()}x${(bottom - top).round()}';

/// Identifies a set of local screens, regardless of their order.
String screenSetupKey(List<String> screenKeys) =>
    (List.of(screenKeys)..sort()).join('|');

class DisplayAssignment {
  final int screen;
  final int display;
  const DisplayAssignment(this.screen, this.display);

  @override
  String toString() => '$screen->$display';
}

Map<String, dynamic> _decode(String raw) {
  if (raw.isEmpty) return {};
  try {
    final v = jsonDecode(raw);
    return v is Map<String, dynamic> ? v : {};
  } on FormatException {
    return {};
  }
}

/// The remote display index for each local screen, or [kNoRemoteDisplay].
///
/// Without a usable saved layout, remote display `i` goes to local screen `i`.
List<int> loadDisplayLayout(
    String raw, List<String> screenKeys, int displayCount) {
  final fallback = List.generate(
      screenKeys.length, (i) => i < displayCount ? i : kNoRemoteDisplay);
  final saved = _decode(raw)[screenSetupKey(screenKeys)];
  if (saved is! Map) return fallback;

  final used = <int>{};
  final layout = screenKeys.map((key) {
    final d = saved[key];
    if (d is! int || d < 0 || d >= displayCount || !used.add(d)) {
      return kNoRemoteDisplay;
    }
    return d;
  }).toList();
  return used.isEmpty ? fallback : layout;
}

/// Returns [raw] with the layout of the current local screens replaced.
String saveDisplayLayout(
    String raw, List<String> screenKeys, List<int> layout) {
  final all = _decode(raw);
  all[screenSetupKey(screenKeys)] = {
    for (var i = 0; i < screenKeys.length; i++) screenKeys[i]: layout[i],
  };
  return jsonEncode(all);
}

/// Puts [display] on [screen]. If another screen already shows it, the two
/// screens swap, so that a remote display is never shown twice.
List<int> assignDisplay(List<int> layout, int screen, int display) {
  final next = List.of(layout);
  if (display != kNoRemoteDisplay) {
    final other = next.indexOf(display);
    if (other != -1) next[other] = next[screen];
  }
  next[screen] = display;
  return next;
}

/// The windows to open. The first one is the window that is already open.
List<DisplayAssignment> displayAssignments(List<int> layout) => [
      for (var i = 0; i < layout.length; i++)
        if (layout[i] != kNoRemoteDisplay) DisplayAssignment(i, layout[i]),
    ];
