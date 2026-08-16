import 'package:equatable/equatable.dart';

class League extends Equatable {
  const League({
    required this.id,
    required this.providerId,
    required this.name,
    required this.country,
    required this.logoUrl,
    required this.isEnabled,
    this.isFeatured = false,
    this.displayOrder = 0,
  });

  final String id;
  final String providerId;
  final String name;
  final String country;
  final String logoUrl;
  final bool isEnabled;
  final bool isFeatured;
  final int displayOrder;

  @override
  List<Object?> get props => [
    id,
    providerId,
    name,
    country,
    logoUrl,
    isEnabled,
    isFeatured,
    displayOrder,
  ];
}
