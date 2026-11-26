import 'dart:ui';

class DanmuItem {
  DanmuItem({
    required this.time,
    required this.type,
    required Color color,
    required this.author,
    required this.content,
    this.count = 1,
  }) : colorValue = color.toARGB32(); // Store as int immediately

  factory DanmuItem.fromList(List<dynamic> list) => DanmuItem(
    time: (list[0] as num).toDouble(),
    type: (list[1] as num).toInt(),
    color: Color((list[2] as num).toInt() + 0xFF000000),
    author: list[3].toString(),
    content: list[4].toString(),
  );

  final double time;
  final int type;

  // [Optimized] Store int to save object overhead (approx 32-64 bytes per item saved)
  final int colorValue;

  // Transient getter to maintain API compatibility
  Color get color => Color(colorValue);

  final String author;
  final String content;
  int count;

  // To JSON for sending if needed (DPlayer usually sends JSON object, not list)
  Map<String, dynamic> toJson() => {
    'time': time,
    'type': type,
    'color': colorValue & 0xFFFFFF, // Strip alpha
    'author': author,
    'text': content,
  };
}
