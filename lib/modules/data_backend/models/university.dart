import '../../../core/theme/city_palette.dart';

/// Review status of a crawled record. Students only ever see [approved].
enum RecordStatus {
  pending,
  approved;

  static RecordStatus parse(String? v) => v == 'approved' ? approved : pending;
}

class University {
  const University({
    required this.id,
    required this.name,
    required this.city,
    this.hecId,
    this.sector,
    this.address,
    this.website,
    this.imageUrl,
    this.mapsQuery,
    this.scholarships,
    this.status = RecordStatus.pending,
    this.locked = false,
    this.programCount = 0,
    this.minFeeUg,
    this.minFeeMs,
    this.updatedAt,
  });

  final String id;
  final String name;
  final City city;
  final String? hecId;

  /// "Public" or "Private".
  final String? sector;
  final String? address;
  final String? website;
  final String? imageUrl;
  final String? mapsQuery;
  final String? scholarships;
  final RecordStatus status;
  final bool locked;

  /// Derived from the programs table (approved programs only); not stored on the row.
  final int programCount;
  final int? minFeeUg;
  final int? minFeeMs;
  final DateTime? updatedAt;

  /// "COMSATS University Islamabad" → "CU"; skips filler words.
  String get initials {
    final paren = RegExp(r'\(([A-Z][A-Za-z&]{1,7})\)').firstMatch(name);
    if (paren != null) return paren.group(1)!;
    const skip = {'of', 'and', 'the', 'for', '&', '-', 'university', 'institute'};
    final words = name
        .replaceAll(RegExp(r'[(),.]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !skip.contains(w.toLowerCase()))
        .toList();
    if (words.isEmpty) return name.isEmpty ? '?' : name[0].toUpperCase();
    // A single all-caps acronym (NUST, LUMS) is used as-is.
    if (words.first.length <= 5 && words.first == words.first.toUpperCase()) {
      return words.first;
    }
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }

  factory University.fromJson(Map<String, dynamic> j) => University(
    id: j['id'].toString(),
    name: j['name'] as String? ?? '',
    city: City.fromLabel(j['city'] as String?) ?? City.islamabad,
    hecId: j['hec_id'] as String?,
    sector: j['sector'] as String?,
    address: j['address'] as String?,
    website: j['website'] as String?,
    imageUrl: j['image_url'] as String?,
    mapsQuery: j['maps_query'] as String?,
    scholarships: j['scholarships'] as String?,
    status: RecordStatus.parse(j['status'] as String?),
    locked: j['locked'] as bool? ?? false,
    programCount: (j['program_count'] as num?)?.toInt() ?? 0,
    minFeeUg: (j['min_fee_ug'] as num?)?.toInt(),
    minFeeMs: (j['min_fee_ms'] as num?)?.toInt(),
    updatedAt: DateTime.tryParse(j['updated_at']?.toString() ?? ''),
  );

  /// Full snapshot, used for SQLite saved items and compare. Includes derived fields.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'city': city.label,
    'hec_id': hecId,
    'sector': sector,
    'address': address,
    'website': website,
    'image_url': imageUrl,
    'maps_query': mapsQuery,
    'scholarships': scholarships,
    'status': status.name,
    'locked': locked,
    'program_count': programCount,
    'min_fee_ug': minFeeUg,
    'min_fee_ms': minFeeMs,
    'updated_at': updatedAt?.toIso8601String(),
  };

  /// Only the columns an Admin may edit (sent to Supabase on update).
  Map<String, dynamic> toEditableRow() => {
    'name': name,
    'city': city.label,
    'sector': sector,
    'address': address,
    'website': website,
    'image_url': imageUrl,
    'maps_query': mapsQuery,
    'scholarships': scholarships,
  };
}
