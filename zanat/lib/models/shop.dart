enum ShopCategory { krojac, obucar, casovnicar }

extension ShopCategoryX on ShopCategory {
  String get label {
    switch (this) {
      case ShopCategory.krojac:
        return 'Krojači';
      case ShopCategory.obucar:
        return 'Obućari';
      case ShopCategory.casovnicar:
        return 'Časovničari';
    }
  }

  String get singular {
    switch (this) {
      case ShopCategory.krojac:
        return 'Krojač';
      case ShopCategory.obucar:
        return 'Obućar';
      case ShopCategory.casovnicar:
        return 'Časovničar';
    }
  }

  String get description {
    switch (this) {
      case ShopCategory.krojac:
        return 'Prepravke, šivenje po meri i popravke';
      case ShopCategory.obucar:
        return 'Popravka obuće, torbi i kožne galanterije';
      case ShopCategory.casovnicar:
        return 'Servis, baterije i restauracija satova';
    }
  }
}

/// Približne koordinate demo radnji (Beograd). Koriste se kao rezerva
/// kada radnja u bazi još nema polja lat/lng.
class ShopLocations {
  ShopLocations._();

  static const Map<String, (double, double)> byId = {
    's1': (44.8033, 20.4770), // Njegoševa, Vračar
    's2': (44.8200, 20.4560), // Dobračina, Dorćol
    's3': (44.8176, 20.4573), // Knez Mihailova, Stari grad
    's4': (44.8018, 20.4850), // Bulevar kralja Aleksandra, Zvezdara
    's5': (44.8105, 20.4165), // Novi Beograd
    's6': (44.8147, 20.4640), // Takovska, Palilula
  };
}

class Shop {
  final String id;
  final String name;
  final String description;
  final String address;
  final String city;
  final String district;
  final ShopCategory category;
  final String ownerId;
  final String workingHours;
  final String imageUrl;
  final double distanceKm; // u Firestore verziji se računa iz lokacije
  final int priceFrom; // RSD
  final double rating;
  final int reviewCount;

  /// Sirove koordinate iz baze (mogu biti null). Za prikaz koristi
  /// [latitude] i [longitude].
  final double? lat;
  final double? lng;

  const Shop({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.city,
    required this.district,
    required this.category,
    required this.ownerId,
    required this.workingHours,
    required this.imageUrl,
    required this.priceFrom,
    this.distanceKm = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.lat,
    this.lng,
  });

  /// Koordinate iz baze, a ako ih nema, rezervne za demo radnje.
  double? get latitude => lat ?? ShopLocations.byId[id]?.$1;
  double? get longitude => lng ?? ShopLocations.byId[id]?.$2;
  bool get hasLocation => latitude != null && longitude != null;

  /// Kopija sa izračunatim vrednostima (ocena, broj recenzija, najniža cena).
  Shop copyWith({double? rating, int? reviewCount, int? priceFrom}) => Shop(
    id: id,
    name: name,
    description: description,
    address: address,
    city: city,
    district: district,
    category: category,
    ownerId: ownerId,
    workingHours: workingHours,
    imageUrl: imageUrl,
    priceFrom: priceFrom ?? this.priceFrom,
    distanceKm: distanceKm,
    rating: rating ?? this.rating,
    reviewCount: reviewCount ?? this.reviewCount,
    lat: lat,
    lng: lng,
  );
  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'address': address,
    'city': city,
    'district': district,
    'category': category.name,
    'ownerId': ownerId,
    'workingHours': workingHours,
    'imageUrl': imageUrl,
    'priceFrom': priceFrom,
    'distanceKm': distanceKm,
    'rating': rating,
    'reviewCount': reviewCount,
    if (latitude != null) 'lat': latitude,
    if (longitude != null) 'lng': longitude,
  };

  factory Shop.fromMap(String id, Map<String, dynamic> map) => Shop(
    id: id,
    name: map['name'] ?? '',
    description: map['description'] ?? '',
    address: map['address'] ?? '',
    city: map['city'] ?? '',
    district: map['district'] ?? '',
    category: ShopCategory.values.firstWhere(
      (c) => c.name == map['category'],
      orElse: () => ShopCategory.krojac,
    ),
    ownerId: map['ownerId'] ?? '',
    workingHours: map['workingHours'] ?? '',
    imageUrl: map['imageUrl'] ?? '',
    priceFrom: map['priceFrom'] ?? 0,
    distanceKm: (map['distanceKm'] ?? 0).toDouble(),
    rating: (map['rating'] ?? 0).toDouble(),
    reviewCount: map['reviewCount'] ?? 0,
    lat: (map['lat'] as num?)?.toDouble(),
    lng: (map['lng'] as num?)?.toDouble(),
  );
}
