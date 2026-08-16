import 'league.dart';

abstract final class LeagueCatalog {
  static const leagues = <League>[
    League(
      id: 'premier-league',
      providerId: '39',
      name: 'Premier League',
      country: 'İngiltere',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 1,
    ),
    League(
      id: 'la-liga',
      providerId: '140',
      name: 'La Liga',
      country: 'İspanya',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 2,
    ),
    League(
      id: 'bundesliga',
      providerId: '78',
      name: 'Bundesliga',
      country: 'Almanya',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 3,
    ),
    League(
      id: 'serie-a',
      providerId: '135',
      name: 'Serie A',
      country: 'İtalya',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 4,
    ),
    League(
      id: 'ligue-1',
      providerId: '61',
      name: 'Ligue 1',
      country: 'Fransa',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 5,
    ),
    League(
      id: 'super-lig',
      providerId: '203',
      name: 'Süper Lig',
      country: 'Türkiye',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 6,
    ),
    League(
      id: 'eredivisie',
      providerId: '88',
      name: 'Eredivisie',
      country: 'Hollanda',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 7,
    ),
    League(
      id: 'primeira-liga',
      providerId: '94',
      name: 'Primeira Liga',
      country: 'Portekiz',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 8,
    ),
    League(
      id: 'mls',
      providerId: '253',
      name: 'Major League Soccer',
      country: 'ABD',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 9,
    ),
    League(
      id: 'saudi-pro-league',
      providerId: '307',
      name: 'Saudi Pro League',
      country: 'Suudi Arabistan',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 10,
    ),
    League(
      id: 'brazil-serie-a',
      providerId: '71',
      name: 'Brazilian Série A',
      country: 'Brezilya',
      logoUrl: '',
      isEnabled: true,
      isFeatured: true,
      displayOrder: 11,
    ),
  ];

  static List<League> get enabled =>
      [...leagues.where((league) => league.isEnabled)]
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

  static League? byId(String id) =>
      leagues.where((item) => item.id == id).firstOrNull;

  static League? byProviderId(String providerId) =>
      leagues.where((item) => item.providerId == providerId).firstOrNull;
}
