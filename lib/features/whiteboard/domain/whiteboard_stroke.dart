class WhiteboardStroke {
  const WhiteboardStroke({
    required this.color,
    required this.width,
    required this.points,
  });

  /// Hex color string, e.g. "#15211E".
  final String color;
  final double width;

  /// Ordered list of [x, y] pairs.
  final List<List<double>> points;

  factory WhiteboardStroke.fromMap(Map<String, dynamic> map) {
    final rawPoints = (map['points'] as List).cast<dynamic>();
    return WhiteboardStroke(
      color: map['color'] as String,
      width: (map['width'] as num).toDouble(),
      points: rawPoints
          .map(
            (p) => (p as List)
                .map((v) => (v as num).toDouble())
                .toList(growable: false),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'color': color, 'width': width, 'points': points};
  }
}
