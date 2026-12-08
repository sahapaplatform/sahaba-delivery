/// بيانات وهمية للقطات ولاختبارات الشل — مكان واحد، ومفيش أرقام مكتوبة في أي حتة تانية.
///
/// **الرصيد لازم يفضل متسق:** الصافي = فلوس الطلب + رسوم سحابة + أجرك،
/// والأجر بييجي من السيرفر بالسالب (رصيد ليه)، والرسوم بالموجب (فلوس حصّلها لسحابة).
/// الأرقام اللي تحت **منقولة من رد حقيقي** لـ`GET courier/me` (حساب المندوب التجريبي،
/// 2026-12-08): 226 + 843.58 − 1070.46 = −0.88 → «سحابة مديانة لك 0.88 ج».
/// لو غيّرت رقم، ظبّط الصافي معاه بنفس المعادلة.
library;

/// صناديق المحفظة + الصافي (المعادلة فوق).
const kSampleBalance = <String, dynamic>{
  'order_money': 226,
  'sahaba_fee': 843.58,
  'courier_pay': -1070.46,
  'net': -0.88,
};

/// مكونات أجر آخر ٥ طلبات — من نفس رد `courier/me` الحقيقي:
/// 20 + 18 + 122 + 16.8 + 80 + 0 = 256.8.
const kSamplePayParts = <String, dynamic>{
  'n': 5,
  'pickup_fee': 20,
  'pickup_distance': 18,
  'delivery_fee': 122,
  'delivery_distance': 16.8,
  'order_fee': 80,
  'return_distance': 0,
  'total': 256.8,
};

/// طلب حالي: كاش، لسه عند التاجر، وأجر ٤٧ (نفس مكونات kSamplePayParts).
Map<String, dynamic> sampleOrder() => {
  'id': '11111111-1111-1111-1111-111111111111',
  'order_number': 4242,
  'status': 'ready',
  'payment_method': 'cash',
  'total': 125.0,
  'pay_store_amount': 100,
  'collect_from_customer': 125,
  'paid_to_store_amount': 0,
  'store_refund_amount': 0,
  'store_name': 'مطعم الشام',
  'store_address': 'شارع 7، سموحة',
  'store_phone': '01000000000',
  'store_lat': 31.2,
  'store_lng': 29.9,
  'customer_name': 'أحمد',
  'customer_phone': '01100000000',
  'delivery_address': 'شارع 9، سيدي جابر',
  'delivery_lat': 31.21,
  'delivery_lng': 29.95,
  'arrived_store_at': '2026-12-07T10:00:00Z',
  'items': [
    {'name': 'شاورما فراخ', 'qty': 2, 'price': 60},
    {'name': 'بيبسي', 'qty': 1, 'price': 5},
  ],
  'courier_pay': {
    'parts': {
      'pickup_fee': 5,
      'pickup_distance': 4,
      'delivery_fee': 28,
      'delivery_distance': 10,
    },
    'km': {'pickup': 2, 'delivery': 5},
    'rates': {
      'pickup_fee': 5,
      'per_km_pickup': 2,
      'delivery_fee': 28,
      'per_km_delivery': 2,
      'currency': 'EGP',
    },
    'total': 47,
    'currency': 'EGP',
  },
};

/// عرض طلب مفتوح.
Map<String, dynamic> sampleOffer() => {
  'id': '22222222-2222-2222-2222-222222222222',
  'order_number': 4243,
  'store_name': 'مطعم الشام',
  'store_address': 'شارع 7، سموحة',
  'delivery_distance_km': 5,
  'total': 125.0,
  'payment_method': 'cash',
  'offer_expires_at': DateTime.now()
      .toUtc()
      .add(const Duration(seconds: 55))
      .toIso8601String(),
};

/// طلبات سابقة: واحد اتسلّم وواحد فشل قبل الاستلام.
List<Map<String, dynamic>> sampleHistory() => [
  {
    'order_number': 4200,
    'store_name': 'مطعم الشام',
    'courier_fee': 47,
    'status': 'delivered',
    'payment_method': 'cash',
    'closed_at': '2026-12-06T18:20:00Z',
    'courier_pay': {'kind': 'delivered'},
  },
  {
    'order_number': 4198,
    'store_name': 'كافيه النيل',
    'courier_fee': 22,
    'status': 'cancelled',
    'payment_method': 'card',
    'closed_at': '2026-12-05T12:10:00Z',
    'courier_pay': {'kind': 'failed_before_pickup'},
  },
];

/// رد courier/me كامل للعرض بدون سيرفر.
Map<String, dynamic> shellMe({
  Map<String, dynamic>? order,
  Map<String, dynamic>? offer,
}) => {
  'courier': {
    'name': 'أحمد',
    'number': 12,
    'is_available': true,
    'location_ok': true,
  },
  'balance': kSampleBalance,
  'pay_parts_recent': kSamplePayParts,
  'location_seconds': 45,
  'support_whatsapp': '201000000000',
  'server_time': DateTime.now().toUtc().toIso8601String(),
  'order': order,
  'offer': offer,
  'history': sampleHistory(),
};
