/// Sample drivers of the mock backend, JSON-shaped like `DriverModel`.
///
/// Phone numbers are masked proxy numbers, as a real platform would expose.
abstract final class MockDriverPool {
  static Map<String, dynamic> _driver(
    String id,
    String name,
    double rating,
    int trips,
    String phone,
    String category,
    String model,
    String color,
    String plate,
  ) => {
    'id': id,
    'name': name,
    'rating': rating,
    'total_trips': trips,
    'phone_number': phone,
    'vehicle': {
      'model': model,
      'color': color,
      'plate_number': plate,
      'category': category,
    },
  };

  static final List<Map<String, dynamic>> drivers = [
    _driver(
      'drv_suresh',
      'Suresh Gowda',
      4.8,
      3120,
      '+91 80 6100 2101',
      'bike',
      'Honda Shine',
      'Black',
      'KA 03 HY 7712',
    ),
    _driver(
      'drv_farhan',
      'Farhan Ali',
      4.7,
      1840,
      '+91 80 6100 2102',
      'bike',
      'TVS Apache RTR 160',
      'Red',
      'KA 01 JS 4410',
    ),
    _driver(
      'drv_imran',
      'Imran Pasha',
      4.7,
      5210,
      '+91 80 6100 2103',
      'auto',
      'Bajaj RE Compact',
      'Green & yellow',
      'KA 01 AB 3390',
    ),
    _driver(
      'drv_kumar',
      'Kumaraswamy B',
      4.6,
      6930,
      '+91 80 6100 2104',
      'auto',
      'Piaggio Ape City',
      'Green & yellow',
      'KA 41 C 8823',
    ),
    _driver(
      'drv_ravi',
      'Ravi Kumar',
      4.9,
      2140,
      '+91 80 6100 2105',
      'mini',
      'Maruti Suzuki Swift',
      'White',
      'KA 05 MN 4821',
    ),
    _driver(
      'drv_manju',
      'Manjunath S',
      4.8,
      2890,
      '+91 80 6100 2106',
      'mini',
      'Hyundai Grand i10',
      'Grey',
      'KA 02 JK 5567',
    ),
    _driver(
      'drv_lakshmi',
      'Lakshmi Narayan',
      4.9,
      1980,
      '+91 80 6100 2107',
      'sedan',
      'Honda City',
      'Silver',
      'KA 51 MK 2045',
    ),
    _driver(
      'drv_deepa',
      'Deepa Rao',
      4.8,
      1420,
      '+91 80 6100 2108',
      'sedan',
      'Maruti Suzuki Dzire',
      'Blue',
      'KA 53 P 6619',
    ),
    _driver(
      'drv_vikram',
      'Vikram Shetty',
      4.95,
      980,
      '+91 80 6100 2109',
      'premium',
      'Toyota Camry Hybrid',
      'Black',
      'KA 04 PQ 9001',
    ),
    _driver(
      'drv_rohan',
      'Rohan Menon',
      4.9,
      760,
      '+91 80 6100 2110',
      'premium',
      'Skoda Superb',
      'Midnight blue',
      'KA 03 NA 1188',
    ),
  ];

  static List<Map<String, dynamic>> forCategory(String category) => drivers
      .where((d) => (d['vehicle'] as Map)['category'] == category)
      .toList();

  static Map<String, dynamic>? byId(String id) =>
      drivers.where((d) => d['id'] == id).firstOrNull;
}
