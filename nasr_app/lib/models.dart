import 'package:flutter/material.dart';

class Service {
  const Service({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.fromPrice,
    required this.icon,
    required this.workHours,
  });

  final String id;
  final String title;
  final String subtitle;
  final int fromPrice;
  final IconData icon;
  final int workHours;
}

/// The four services exactly as drawn on the home screen.
const List<Service> kServices = [
  Service(
    id: 'paint',
    title: 'دهان كامل',
    subtitle: 'دهان كامل للعربية بضمان سنتين على اللون',
    fromPrice: 2400,
    icon: Icons.format_paint_outlined,
    workHours: 8,
  ),
  Service(
    id: 'ceramic',
    title: 'حماية سيراميك',
    subtitle: 'طبقة حماية لمعان تدوم سنة كاملة',
    fromPrice: 4300,
    icon: Icons.shield_outlined,
    workHours: 9,
  ),
  Service(
    id: 'polish',
    title: 'بوليش وتلميع',
    subtitle: 'تلميع وإزالة الخدوش السطحية والبهتان',
    fromPrice: 900,
    icon: Icons.auto_awesome_outlined,
    workHours: 4,
  ),
  Service(
    id: 'scratch',
    title: 'إصلاح خدوش',
    subtitle: 'معالجة خدوش ورش موضعي على البارد',
    fromPrice: 600,
    icon: Icons.brush_outlined,
    workHours: 3,
  ),
];

Service serviceById(String id) =>
    kServices.firstWhere((s) => s.id == id, orElse: () => kServices.first);

/// Slots offered every day. Two of them are blocked by the shop in this build.
class SlotOption {
  const SlotOption(this.minutes, {this.blockedByShop = false});
  final int minutes;
  final bool blockedByShop;
}

const List<SlotOption> kMorningSlots = [
  SlotOption(540), // 9:00
  SlotOption(630), // 10:30
  SlotOption(720, blockedByShop: true), // 12:00
];

const List<SlotOption> kAfternoonSlots = [
  SlotOption(810), // 13:30
  SlotOption(900, blockedByShop: true), // 15:00
  SlotOption(990), // 16:30
  SlotOption(1080), // 18:00
];

enum BStatus { pending, working, delivered }

String statusLabel(BStatus s) => switch (s) {
      BStatus.pending => 'في انتظار التأكيد',
      BStatus.working => 'تحت الشغل',
      BStatus.delivered => 'مستلم',
    };

class Booking {
  Booking({
    required this.id,
    required this.number,
    required this.serviceId,
    required this.day,
    required this.slot,
    required this.createdAt,
    required this.price,
    this.status = BStatus.pending,
    this.notes = '',
    this.photos = const [],
    this.customerName,
    this.carModel,
    this.sample = false,
  });

  final String id;
  final int number;
  final String serviceId;
  final DateTime day;
  final int slot;
  final DateTime createdAt;
  final int price;
  final BStatus status;
  final String notes;
  final List<String> photos;
  final String? customerName;
  final String? carModel;
  final bool sample;

  Service get service => serviceById(serviceId);
  String get displayName => (customerName == null || customerName!.isEmpty) ? 'عميل جديد' : customerName!;

  Booking copyWith({BStatus? status}) => Booking(
        id: id,
        number: number,
        serviceId: serviceId,
        day: day,
        slot: slot,
        createdAt: createdAt,
        price: price,
        status: status ?? this.status,
        notes: notes,
        photos: photos,
        customerName: customerName,
        carModel: carModel,
        sample: sample,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'serviceId': serviceId,
        'day': day.toIso8601String(),
        'slot': slot,
        'createdAt': createdAt.toIso8601String(),
        'price': price,
        'status': status.name,
        'notes': notes,
        'photos': photos,
        'customerName': customerName,
        'carModel': carModel,
        'sample': sample,
      };

  static Booking fromJson(Map<String, dynamic> j) => Booking(
        id: j['id'] as String,
        number: j['number'] as int,
        serviceId: j['serviceId'] as String,
        day: DateTime.parse(j['day'] as String),
        slot: j['slot'] as int,
        createdAt: DateTime.parse(j['createdAt'] as String),
        price: j['price'] as int,
        status: BStatus.values.firstWhere(
          (s) => s.name == j['status'],
          orElse: () => BStatus.pending,
        ),
        notes: (j['notes'] as String?) ?? '',
        photos: ((j['photos'] as List?) ?? const []).cast<String>(),
        customerName: j['customerName'] as String?,
        carModel: j['carModel'] as String?,
        sample: (j['sample'] as bool?) ?? false,
      );
}

/// What the customer is building up across the three steps.
class Draft {
  Draft({required this.service});
  final Service service;
  final Set<String> photos = {};
  String notes = '';
  DateTime? day;
  int? slot;
}
