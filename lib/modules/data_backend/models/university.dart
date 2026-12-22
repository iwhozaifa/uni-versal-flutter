/// The three cities covered. Values match the `city` column in Supabase.
enum City {
  islamabad('Islamabad'),
  lahore('Lahore'),
  multan('Multan');

  const City(this.label);
  final String label;

  static City parse(String? v) => values.firstWhere((c) => c.label == v, orElse: () => islamabad);
}

class University {
  const University({
    required this.id,
    required this.name,
    required this.city,
    this.sector,
    this.address,
    this.website,
    this.imageUrl,
    this.mapsQuery,
    this.programCount = 0,
    this.minFeeUg,
  });

  final String id;
  final String name;
  final City city;

  /// "Public" or "Private".
  final String? sector;
  final String? address;
  final String? website;
  final String? imageUrl;
  final String? mapsQuery;

  /// Derived by the `university_cards` view from approved programs.
  final int programCount;
  final int? minFeeUg;

  factory University.fromJson(Map<String, dynamic> j) => University(
    id: j['id'].toString(),
    name: j['name'] as String? ?? '',
    city: City.parse(j['city'] as String?),
    sector: j['sector'] as String?,
    address: j['address'] as String?,
    website: j['website'] as String?,
    imageUrl: j['image_url'] as String?,
    mapsQuery: j['maps_query'] as String?,
    programCount: (j['program_count'] as num?)?.toInt() ?? 0,
    minFeeUg: (j['min_fee_ug'] as num?)?.toInt(),
  );

  /// Full snapshot for the offline saved list.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'city': city.label,
    'sector': sector,
    'address': address,
    'website': website,
    'image_url': imageUrl,
    'maps_query': mapsQuery,
    'program_count': programCount,
    'min_fee_ug': minFeeUg,
  };
}
