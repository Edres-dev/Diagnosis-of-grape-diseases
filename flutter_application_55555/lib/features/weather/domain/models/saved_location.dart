import 'package:flutter/foundation.dart';

/// نموذج يمثل موقعًا محفوظًا في ميزة الطقس.
///
/// يحتوي على بيانات الموقع الأساسية مثل الاسم والإحداثيات،
/// بالإضافة إلى ملاحظات اختيارية وتاريخ الإنشاء.
class SavedLocation {
  String id;
  final String name;
  final double lat;
  final double lon;
  final String? notes;
  final DateTime createdAt;

  SavedLocation({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// يحول الكائن إلى JSON ليخزن محليًا في SharedPreferences.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lat': lat,
    'lon': lon,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
  };

  /// يقرأ الكائن من JSON محلي.
  ///
  /// هذا يُستخدم عند استرجاع المواقع من التخزين المحلي.
  factory SavedLocation.fromJson(Map<String, dynamic> json) => SavedLocation(
    id: json['id'] ?? UniqueKey().toString(),
    name: json['name'] ?? '',
    lat: (json['lat'] as num).toDouble(),
    lon: (json['lon'] as num).toDouble(),
    notes: json['notes']?.toString(),
    createdAt: json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
        : DateTime.now(),
  );

  /// يقرأ الكائن من JSON قادم من الـ backend.
  ///
  /// يدعم مفاتيح مختلفة لأن الاستجابة قد تحتوي على تنسيقات أسماء متعددة.
  factory SavedLocation.fromBackendJson(Map<String, dynamic> json) =>
      SavedLocation(
        id: (json['id'] ?? json['Id'] ?? UniqueKey().toString()).toString(),
        name: (json['name'] ?? json['Name'] ?? json['name_en'] ?? '')
            .toString(),
        lat:
            ((json['latitude'] ?? json['Latitude'] ?? json['lat']) as num?)
                ?.toDouble() ??
            0.0,
        lon:
            ((json['longitude'] ?? json['Longitude'] ?? json['lon']) as num?)
                ?.toDouble() ??
            0.0,
        notes: json['notes']?.toString(),
      );
}
