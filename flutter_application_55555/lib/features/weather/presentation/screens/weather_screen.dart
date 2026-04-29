import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_application_55555/core/api_client.dart';
import 'package:flutter_application_55555/features/weather/data/weather_location_repository.dart';
import 'package:flutter_application_55555/features/weather/domain/models/saved_location.dart';
import 'package:flutter_application_55555/features/weather/presentation/weather_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:flutter_application_55555/features/weather/presentation/screens/select_farm_location_screen.dart';
import 'package:flutter_application_55555/features/weather/presentation/widgets/weather_farm_card.dart';

final sl = GetIt.instance;

/// شاشة الطقس الرئيسية التي تعرض قائمة المزارع المحفوظة والطبيعة الجوية لكل مزرعة.
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  // خدمة الطقس لجلب بيانات الطقس حسب الإحداثيات.
  final WeatherService _service = sl.get<WeatherService>();

  // المستودع الذي يتعامل مع المواقع المحلية والـ backend.
  final WeatherLocationRepository _repository = WeatherLocationRepository(
    sl.get<ApiClient>(),
  );

  // قائمة المزارع المحفوظة محليًا وفي الخادم بعد الدمج.
  List<SavedLocation> _locations = [];

  // معرف الموقع الافتراضي الذي يظهر أولاً.
  String? _defaultLocationId;

  // ذاكرة مؤقتة لحفظ بيانات الطقس لكل مزرعة.
  final Map<String, WeatherInfo?> _weatherCache = {};

  // حالة التحميل العامة لشاشة الطقس.
  bool _loading = false;

  // رسالة الخطأ العامة إن وجدت.
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedLocations();
  }

  /// تعرض رسالة ترحيبية لطلب إضافة الموقع الحالي إذا كانت هذه أول مرة.
  Future<void> _maybeOfferAddCurrentOnFirstRun() async {
    if (_locations.isNotEmpty) return;

    // ننتظر قليلًا حتى يستقر واجهة المستخدم قبل عرض الحوار.
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('إضافة مزرعة جديدة'),
          content: const Text('هل تريد إضافة موقعك الحالي كمزرعتك الأولى؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('لا'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('نعم'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await _addCurrentLocation();
    }
  }

  /// يحمل المواقع المحفوظة محليًا ثم يدمجها مع المزارع من الخادم.
  /// إذا توفر معرف مستخدم backend يتم مزامنة البيانات مع الخادم أيضًا.
  Future<void> _loadSavedLocations() async {
    final localLocations = await _repository.loadLocalLocations();
    if (localLocations.isNotEmpty) {
      setState(() {
        _locations = localLocations;
        _sortLocations();
      });
    }

    try {
      final serverLocations = await _repository.fetchFarmsFromBackend();
      final changed = _mergeBackendLocations(serverLocations);
      if (changed) {
        if (mounted) setState(() {});
        await _saveLocations();
      }
    } catch (_) {
      // نتجاهل أخطاء الخادم هنا حتى يستمر التطبيق بالعمل من الذاكرة المحلية.
    }

    final defaultLocationId = await _repository.getDefaultLocationId();
    if (defaultLocationId != null) {
      if (mounted) {
        setState(() {
          _defaultLocationId = defaultLocationId;
          _sortLocations();
        });
      } else {
        _defaultLocationId = defaultLocationId;
        _sortLocations();
      }
    }

    await _refreshAllWeather();
    await _maybeOfferAddCurrentOnFirstRun();
  }

  /// يدمج المزارع من الخادم مع القائمة المحلية دون تكرار.
  /// إذا وجدت نفس الإحداثيات ولكن بدون نفس المعرف، يتم تحديث المعرف المحلي.
  bool _mergeBackendLocations(List<SavedLocation> serverLocations) {
    var changed = false;
    for (final serverLoc in serverLocations) {
      final existsById = _locations.any((l) => l.id == serverLoc.id);
      final existsByCoords = _locations.any(
        (l) => l.lat == serverLoc.lat && l.lon == serverLoc.lon,
      );

      if (!existsById && !existsByCoords) {
        _locations.add(serverLoc);
        changed = true;
      } else if (existsByCoords && !existsById) {
        final idx = _locations.indexWhere(
          (l) => l.lat == serverLoc.lat && l.lon == serverLoc.lon,
        );
        if (idx >= 0) {
          _locations[idx].id = serverLoc.id;
          changed = true;
        }
      }
    }

    if (changed) {
      _sortLocations();
    }

    return changed;
  }

  /// يخزن القائمة المحدثة من المواقع في التخزين المحلي.
  Future<void> _saveLocations() async {
    await _repository.saveLocalLocations(_locations);
  }

  /// يجلب آخر حالة طقس لكل موقع محفوظ ويخزنها في الذاكرة المؤقتة.
  Future<void> _refreshAllWeather() async {
    if (mounted) setState(() => _loading = true);
    try {
      final lang = Localizations.localeOf(context).languageCode;
      for (final loc in _locations) {
        try {
          final info = await _service.fetchCurrentWeatherByCoords(
            loc.lat,
            loc.lon,
            lang: lang,
          );
          _weatherCache[loc.id] = info;
        } catch (_) {
          // نتجاهل أي فشل لموقع واحد ونستمر بالمواقع الأخرى.
        }
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// يتحقق ما إذا كان الموقع المضاف مكررًا بالاسم أو الإحداثيات.
  bool _isDuplicateLocation(SavedLocation loc) {
    const eps = 0.01; // تقريبًا 1 كم فرق في الإحداثيات.
    final name = loc.name.toLowerCase().trim();
    return _locations.any((l) {
      if (l.name.toLowerCase().trim() == name) return true;
      if ((l.lat - loc.lat).abs() <= eps && (l.lon - loc.lon).abs() <= eps)
        return true;
      return false;
    });
  }

  /// يرتب المواقع بحيث يظهر الموقع الافتراضي أولًا ثم الأخرى حسب تاريخ الإنشاء.
  void _sortLocations() {
    _locations.sort((a, b) {
      if (_defaultLocationId != null) {
        if (a.id == _defaultLocationId && b.id != _defaultLocationId) return -1;
        if (b.id == _defaultLocationId && a.id != _defaultLocationId) return 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  /// يضيف موقعًا جديدًا للقائمة بعد التحقق من التكرار ثم يحاول مزامنته مع الخادم.
  Future<void> _addLocation(SavedLocation loc, WeatherInfo? info) async {
    if (_isDuplicateLocation(loc)) {
      if (mounted) setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الموقع موجود بالفعل في قائمتك')),
      );
      return;
    }

    setState(() {
      _locations.add(loc);
      _sortLocations();
      _weatherCache[loc.id] = info;
    });

    try {
      final serverId = await _repository.createFarmOnBackend(loc);
      if (serverId != null) {
        _updateLocationId(loc.id, serverId);
      }
    } catch (_) {
      // نتجاهل فشل اتصال الخادم، يظل الموقع محفوظًا محليًا.
    }

    await _saveLocations();
  }

  /// يحدّث المعرف المحلي بعد إنشاء الموقع في الخادم.
  void _updateLocationId(String oldId, String serverId) {
    final idx = _locations.indexWhere((l) => l.id == oldId);
    if (idx < 0) return;

    _locations[idx].id = serverId;
    if (_defaultLocationId == oldId) {
      _defaultLocationId = serverId;
    }
    final moved = _weatherCache.remove(oldId);
    if (moved != null) {
      _weatherCache[serverId] = moved;
    }
    _sortLocations();
    if (mounted) setState(() {});
  }

  /// يطلب من المستخدم اسم المزرعة عند الإضافة.
  Future<String?> _promptForFarmName(String defaultName) async {
    final ctl = TextEditingController(text: defaultName);
    final res = await showDialog<String?>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('اسم المزرعة'),
          content: TextField(
            controller: ctl,
            decoration: const InputDecoration(hintText: 'أدخل اسم المزرعة'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () {
                final val = ctl.text.trim();
                Navigator.pop(ctx, val.isEmpty ? 'مزرعتي' : val);
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );
    return res;
  }

  /// يضيف الموقع الحالي للمستخدم بعد طلب صلاحية الموقع.
  Future<void> _addCurrentLocation() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _error = 'يجب منح صلاحية الموقع لإضافة الموقع الحالي');
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      WeatherInfo? info;
      try {
        info = await _service.fetchCurrentWeatherByCoords(
          pos.latitude,
          pos.longitude,
        );
      } catch (_) {
        info = null;
      }

      final defaultName = (info != null && info.city.isNotEmpty)
          ? info.city
          : 'مزرعتي';
      final name = await _promptForFarmName(defaultName);
      if (name == null) return;

      final loc = SavedLocation(
        id: UniqueKey().toString(),
        name: name,
        lat: pos.latitude,
        lon: pos.longitude,
      );

      await _addLocation(loc, info);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// يحدث الطقس لموقع واحد فقط.
  Future<void> _refreshWeatherForLocation(SavedLocation loc) async {
    try {
      final info = await _service.fetchCurrentWeatherByCoords(loc.lat, loc.lon);
      if (mounted) setState(() => _weatherCache[loc.id] = info);
    } catch (_) {}
  }

  /// يحذف الموقع محليًا مع إمكانية التراجع، وإذا كان معرف الخادم موجودًا يتم حذفه من backend أيضًا.
  Future<void> _deleteLocationWithUndo(SavedLocation loc) async {
    final id = loc.id;
    final idx = _locations.indexWhere((l) => l.id == id);
    if (idx < 0) return;

    setState(() {
      _locations.removeAt(idx);
      _weatherCache.remove(id);
      if (_defaultLocationId == id) {
        _defaultLocationId = null;
      }
    });
    await _saveLocations();

    final snack = SnackBar(
      content: const Text('تم حذف المزرعة'),
      action: SnackBarAction(label: 'تراجع', onPressed: () {}),
      duration: const Duration(seconds: 4),
    );

    final controller = ScaffoldMessenger.of(context).showSnackBar(snack);
    final reason = await controller.closed;

    if (reason == SnackBarClosedReason.action) {
      if (mounted) {
        setState(() {
          _locations.insert(idx, loc);
          _sortLocations();
        });
      }
      await _saveLocations();
      await _refreshWeatherForLocation(loc);
    } else {
      try {
        final isServerId = RegExp(r'^[0-9a-fA-F\-]{20,}$').hasMatch(id);
        if (isServerId) {
          await _repository.deleteFarmOnBackend(id);
        }
      } catch (_) {
        // نتجاهل فشل حذف الخادم إذا كان الحذف المحلي قد تم بالفعل.
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFEFFEF8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'الطقس',
            style: TextStyle(
              color: Color(0xFF016630),
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: const IconThemeData(color: Color(0xFF008236)),
          actions: [],
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: _buildBody(),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddOptions,
          tooltip: 'أضف موقع جديد',
          backgroundColor: const Color(0xFF008236),
          elevation: 4,
          child: const Icon(
            Icons.add_location_alt_outlined,
            color: Colors.white,
          ),
        ),
      ), // Scaffold
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        const SizedBox(height: 8),
        if (_loading)
          LinearProgressIndicator(
            color: const Color(0xFF008236),
            backgroundColor: Colors.green[50],
          ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 8),
        Expanded(
          child: _locations.isEmpty ? _buildEmptyState() : _buildLocationList(),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.agriculture, size: 84, color: Color(0xFF9CCC65)),
          const SizedBox(height: 16),
          const Text(
            'ما عندك مزارع بعد',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E2939),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(
              'أضف مزرعتك الأولى لمتابعة الطقس الزراعي',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationList() {
    return RefreshIndicator(
      onRefresh: _refreshAllWeather,
      child: ListView.separated(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _locations.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: _buildLocationCard,
      ),
    );
  }

  Widget _buildLocationCard(BuildContext ctx, int index) {
    final loc = _locations[index];
    final info = _weatherCache[loc.id];
    final textScale = MediaQuery.of(ctx).textScaleFactor;
    final minCardHeight = math.max(
      78.0,
      78.0 * (textScale > 1.4 ? 1.4 : textScale),
    );

    return Container(
      constraints: BoxConstraints(minHeight: minCardHeight),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: WeatherFarmCard(
        name: loc.name,
        info: info,
        isPrimary: _defaultLocationId != null && _defaultLocationId == loc.id,
        onTap: () {
          Navigator.of(context).pop({
            'id': loc.id,
            'lat': loc.lat,
            'lon': loc.lon,
            'name': loc.name,
          });
        },
        onLongPress: () => _showDetails(info, loc),
        onDelete: () => _deleteLocationWithUndo(loc),
      ),
    );
  }

  /// يعرض خيارات إضافة مزرعة جديدة: الموقع الحالي أو اختيار الخريطة.
  void _showAddOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'إضافة مزرعة جديدة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.my_location,
                      color: Color(0xFF008236),
                    ),
                    title: const Text('استخدام الموقع الحالي'),
                    subtitle: const Text('أضف موقعك الفعلي بسرعة'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _addCurrentLocation();
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.map, color: Color(0xFF008236)),
                    title: const Text('اختيار من الخريطة'),
                    subtitle: const Text('اختر موقع المزرعة بدقة على الخريطة'),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final picked = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SelectFarmLocationScreen(),
                        ),
                      );
                      if (picked is LatLng) {
                        // نطلب اسمًا للمزرعة قبل حفظ الموقع.
                        final name = await _promptForFarmName('مزرعتي');
                        if (name == null) return;
                        final loc = SavedLocation(
                          id: UniqueKey().toString(),
                          name: name,
                          lat: picked.latitude,
                          lon: picked.longitude,
                        );

                        if (_isDuplicateLocation(loc)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('الموقع موجود بالفعل في قائمتك'),
                            ),
                          );
                          return;
                        }

                        WeatherInfo? info;
                        try {
                          info = await _service.fetchCurrentWeatherByCoords(
                            loc.lat,
                            loc.lon,
                          );
                        } catch (_) {
                          info = null;
                        }

                        await _addLocation(loc, info);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// يعرض تفاصيل الطقس للمزرعة مع خيار تعيينها كموقع افتراضي.
  void _showDetails(WeatherInfo? info, SavedLocation loc) {
    if (info == null) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          // child: Column(
          //   mainAxisSize: MainAxisSize.min,
          //   crossAxisAlignment: CrossAxisAlignment.start,
          //   children: [
          //     Row(
          //       children: [
          //         Expanded(
          //           child: Text(
          //             loc.name,
          //             style: const TextStyle(
          //               fontSize: 20,
          //               fontWeight: FontWeight.bold,
          //             ),
          //           ),
          //         ),
          //         Text(
          //           '${info.tempC.toStringAsFixed(1)}°C',
          //           style: const TextStyle(fontSize: 20),
          //         ),
          //       ],
          //     ),
          //     const SizedBox(height: 8),
          //     Text(
          //       info.description,
          //       style: const TextStyle(color: Colors.grey),
          //     ),
          //     const SizedBox(height: 8),
          //     Text('الرطوبة: ${info.humidity}%'),
          //     const SizedBox(height: 8),
          //     Text(
          //       'الإحداثيات: ${loc.lat.toStringAsFixed(4)}, ${loc.lon.toStringAsFixed(4)}',
          //     ),
          //     const SizedBox(height: 12),
          //     if (info.icon.isNotEmpty)
          //       Center(
          //         child: Image.network(
          //           'https://openweathermap.org/img/wn/${info.icon}@2x.png',
          //         ),
          //       ),
          //     const SizedBox(height: 8),
          //     Row(
          //       mainAxisAlignment: MainAxisAlignment.end,
          //       children: [
          //         TextButton(
          //           onPressed: () async {
          //             await _repository.setDefaultLocation(loc);
          //             setState(() {
          //               _defaultLocationId = loc.id;
          //               _sortLocations();
          //             });
          //             await _saveLocations();
          //             Navigator.pop(ctx);
          //             ScaffoldMessenger.of(context).showSnackBar(
          //               const SnackBar(
          //                 content: Text('تم تعيين الموقع كموقع افتراضي'),
          //               ),
          //             );
          //           },
          //           child: const Text('تعيين كموقع افتراضي'),
          //         ),
          //         TextButton(
          //           onPressed: () => Navigator.pop(ctx),
          //           child: const Text('إغلاق'),
          //         ),
          //       ],
          //     ),
          //   ],
          // ),
        );
      },
    );
  }
}
