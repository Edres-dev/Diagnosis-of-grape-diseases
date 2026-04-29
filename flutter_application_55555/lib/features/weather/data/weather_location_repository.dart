import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_55555/core/api_client.dart';
import 'package:flutter_application_55555/features/weather/domain/models/saved_location.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// هذا الكلاس مسؤول عن حفظ واسترجاع المواقع المحلية
/// بالإضافة إلى التفاعل مع الـ backend لحفظ واسترجاع المزارع.
class WeatherLocationRepository {
  // مفتاح التخزين المحلي للخرائط المحفوظة.
  static const _storageKey = 'weather_saved_locations_v1';

  final ApiClient apiClient;
  final http.Client _client;

  WeatherLocationRepository(this.apiClient, {http.Client? client})
    : _client = client ?? http.Client();

  /// تحميل المواقع المحفوظة من SharedPreferences.
  ///
  /// هذا يستخدم عندما يريد التطبيق عرض قائمة المواقع المحفوظة محليًا.
  Future<List<SavedLocation>> loadLocalLocations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return [];

    final List parsed = json.decode(raw) as List;
    return parsed
        .map((e) => SavedLocation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// حفظ مجموعة المواقع محليًا في SharedPreferences.
  Future<void> saveLocalLocations(List<SavedLocation> locations) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = json.encode(locations.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }

  /// جلب المزارع من الـ backend استنادًا إلى معرف المستخدم المخزن محليًا.
  ///
  /// هذه الدالة تُستخدم عندما يكون لدى المستخدم حساب مرتبط بالـ backend
  /// ونريد مزامنة المزارع المخزنة في الخادم.
  Future<List<SavedLocation>> fetchFarmsFromBackend() async {
    final prefs = await SharedPreferences.getInstance();
    final backendId = prefs.getString('backend_user_id');
    if (backendId == null || backendId.isEmpty) return [];

    final uri = Uri.parse('${apiClient.baseUrl}/api/farms?userId=$backendId');
    final resp = await _client.get(
      uri,
      headers: {'Content-Type': 'application/json'},
    );
    if (resp.statusCode != 200) return [];

    final List data = json.decode(resp.body) as List;
    return data
        .map((e) => SavedLocation.fromBackendJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// استرجاع المعرف الافتراضي للموقع من التخزين المحلي.
  ///
  /// يختلف المفتاح إذا كان المستخدم مسجل دخول أو لا.
  Future<String?> getDefaultLocationId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final key = (uid != null && uid.isNotEmpty)
          ? 'weather_default_location_$uid'
          : 'weather_default_location';
      final rawDefault = prefs.getString(key);
      if (rawDefault == null) return null;
      final Map<String, dynamic> decoded =
          json.decode(rawDefault) as Map<String, dynamic>;
      return decoded['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  /// حفظ الموقع الافتراضي للمستخدم في SharedPreferences.
  /// إذا كان المستخدم مسجل دخول، يُستخدم مفتاح خاص به.
  Future<void> setDefaultLocation(SavedLocation loc) async {
    final prefs = await SharedPreferences.getInstance();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final key = (uid != null && uid.isNotEmpty)
        ? 'weather_default_location_$uid'
        : 'weather_default_location';
    final payload = json.encode({
      'id': loc.id,
      'lat': loc.lat,
      'lon': loc.lon,
      'name': loc.name,
    });
    await prefs.setString(key, payload);
  }

  /// إنشاء مزرعة جديدة على الـ backend وربطها بالمستخدم.
  ///
  /// تُعيد الدالة المعرف الجديد إذا نجحت العملية.
  Future<String?> createFarmOnBackend(SavedLocation loc) async {
    final prefs = await SharedPreferences.getInstance();
    final backendId = prefs.getString('backend_user_id');
    if (backendId == null || backendId.isEmpty) return null;

    final uri = Uri.parse('${apiClient.baseUrl}/api/farms');
    final payload = json.encode({
      'UserId': backendId,
      'Name': loc.name,
      'Latitude': loc.lat,
      'Longitude': loc.lon,
    });

    final resp = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: payload,
    );

    if (resp.statusCode == 200 || resp.statusCode == 201) {
      final Map<String, dynamic> decoded =
          json.decode(resp.body) as Map<String, dynamic>;
      return decoded['id']?.toString() ?? decoded['Id']?.toString();
    }

    return null;
  }

  /// حذف مزرعة من الـ backend بواسطة المعرف.
  Future<void> deleteFarmOnBackend(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final backendId = prefs.getString('backend_user_id');
    if (backendId == null || backendId.isEmpty) return;

    final uri = Uri.parse('${apiClient.baseUrl}/api/farms/$id');
    final resp = await _client.delete(
      uri,
      headers: {'Content-Type': 'application/json'},
    );
    if (resp.statusCode >= 200 && resp.statusCode < 300) return;
  }
}
