import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

/// Experience yang disinkronkan dengan Django REST Framework API.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    required this.title,
    required this.description,
    required this.startedAt,
    this.category = 'full-time',
    this.thumbnail = '',
    this.endedAt,
    this.id,
    this.isOngoing = false,
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  /// UUID dibuat oleh server, jadi tidak dikirim saat POST.
  @JsonKey(includeToJson: false)
  final String? id;

  final String title;
  final String description;

  /// Nilai harus salah satu dari: internship, research, volunteer,
  /// part-time, full-time, freelance (sesuai EXPERIENCE_CHOICES Django).
  @JsonKey(defaultValue: 'full-time')
  final String category;

  /// Di Django: URLField(blank=True, null=True), jadi bisa null atau kosong.
  @JsonKey(defaultValue: '')
  final String thumbnail;

  /// DateTimeField -> string ISO 8601 di JSON, di-parse jadi DateTime.
  final DateTime startedAt;

  /// Null berarti experience masih berjalan.
  final DateTime? endedAt;

  /// Property di Django (read-only), tidak dikirim saat POST.
  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isOngoing;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);
}
