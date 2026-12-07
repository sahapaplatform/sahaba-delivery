/// روابط الخروج للتطبيقات التانية في مكان واحد. السلاسل مش بتتكتب جوه الشاشات.
library;

/// اتجاهات جوجل ماب للعميل/التاجر.
String mapsDirectionsUrl(num lat, num lng) =>
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving';

/// فتح الاتصال برقم. بيسيب الأرقام والـ+ بس.
String telUrl(String phone) => 'tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}';

/// محادثة واتساب مع رقم الدعم اللي جاي من السيرفر.
String whatsappUrl(String number) => 'https://wa.me/$number';
