class Team {
  final String id;          // Ej: "MEX", "ARG"
  final String name;        // Ej: "México", "Argentina"
  final String group;       // Ej: "Grupo A", "Grupo B"
  final String flagEmoji;   // Ej: "🇲🇽", "🇦🇷"
  final bool isConfirmed;   // true si ya dieron la lista oficial

  Team({
    required this.id,
    required this.name,
    required this.group,
    required this.flagEmoji,
    required this.isConfirmed,
  });

  Team copyWith({
    String? id,
    String? name,
    String? group,
    String? flagEmoji,
    bool? isConfirmed,
  }) {
    return Team(
      id: id ?? this.id,
      name: name ?? this.name,
      group: group ?? this.group,
      flagEmoji: flagEmoji ?? this.flagEmoji,
      isConfirmed: isConfirmed ?? this.isConfirmed,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'group': group,
    'flagEmoji': flagEmoji,
    'isConfirmed': isConfirmed,
  };

  factory Team.fromJson(Map<String, dynamic> json) => Team(
    id: json['id'] as String,
    name: json['name'] as String,
    group: json['group'] as String? ?? 'Grupo A',
    flagEmoji: json['flagEmoji'] as String? ?? '🏳️',
    isConfirmed: json['isConfirmed'] as bool,
  );
}
