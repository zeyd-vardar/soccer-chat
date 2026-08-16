import '../../domain/models/team.dart';

class ApiFootballTeamDto {
  const ApiFootballTeamDto({
    required this.id,
    required this.name,
    required this.logo,
  });

  factory ApiFootballTeamDto.fromJson(Map<String, dynamic> json) =>
      ApiFootballTeamDto(
        id: (json['id'] ?? '').toString(),
        name: json['name'] as String? ?? 'Bilinmeyen takım',
        logo: json['logo'] as String? ?? '',
      );

  final String id;
  final String name;
  final String logo;

  Team toDomain() => Team(id: id, name: name, logoUrl: logo);
}
