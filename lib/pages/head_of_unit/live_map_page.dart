// Live Map Page - Officer locations with OpenStreetMap

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../theme/clay_theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/location_log_service.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/epantau_widgets.dart' show EmptyMessage;
import '../../widgets/clay_header_banner.dart';

class LiveMapPage extends ConsumerStatefulWidget {
  const LiveMapPage({super.key});

  @override
  ConsumerState<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends ConsumerState<LiveMapPage> {
  final LocationLogService _locationService = LocationLogService();
  final MapController _mapController = MapController();
  List<LocationLogModel> _locations = [];
  bool _isLoading = true;
  String? _error;
  bool _mapReady = false;
  LocationLogModel? _selectedLocation;
  String? _selectedUnitId;

  static const LatLng _defaultCenter = LatLng(3.1390, 101.6869); // KL

  @override
  void initState() {
    super.initState();
    final userUnitId = ref.read(currentUserProvider)?.unitId;
    _selectedUnitId = userUnitId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final userUnitId = ref.read(currentUserProvider)?.unitId;
    final unitId = _selectedUnitId ?? userUnitId;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    if (unitId == null) {
      setState(() {
        _isLoading = false;
        _error = 'Akaun anda belum ditetapkan kepada jabatan.';
      });
      return;
    }

    try {
      final live = await _locationService.getLiveLocations(unitId);
      if (!mounted) return;
      final list = live.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      setState(() {
        _locations = list;
        _isLoading = false;
        _selectedLocation = list.isNotEmpty ? list.first : null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitBounds();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<LocationLogModel> get _validLocations {
    return _locations.where((loc) {
      final lat = loc.latitude;
      final lng = loc.longitude;
      return lat.isFinite && lng.isFinite &&
          lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
    }).toList();
  }

  void _fitBounds() {
    final valid = _validLocations;
    if (!_mapReady || valid.isEmpty) return;
    if (valid.length == 1) {
      _mapController.move(
        LatLng(valid.first.latitude, valid.first.longitude),
        14,
      );
      return;
    }
    double minLat = valid.first.latitude;
    double maxLat = valid.first.latitude;
    double minLng = valid.first.longitude;
    double maxLng = valid.first.longitude;
    for (final loc in valid) {
      if (loc.latitude < minLat) minLat = loc.latitude;
      if (loc.latitude > maxLat) maxLat = loc.latitude;
      if (loc.longitude < minLng) minLng = loc.longitude;
      if (loc.longitude > maxLng) maxLng = loc.longitude;
    }
    // Prevent zero-area bounds (all points same) from causing NaN in fitCamera
    const epsilon = 0.0001;
    if ((maxLat - minLat).abs() < epsilon && (maxLng - minLng).abs() < epsilon) {
      _mapController.move(LatLng(minLat, minLng), 14);
      return;
    }
    final bounds = LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(80)),
    );
  }

  void _onMarkerTapped(LocationLogModel loc) {
    setState(() => _selectedLocation = loc);
    _mapController.move(
      LatLng(loc.latitude, loc.longitude),
      16,
    );
  }

  List<Marker> get _markers {
    return _validLocations.map((loc) {
      final isSelected = _selectedLocation?.id == loc.id;
      return Marker(
        point: LatLng(loc.latitude, loc.longitude),
        width: 100,
        height: 60,
        child: GestureDetector(
          onTap: () => _onMarkerTapped(loc),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ClayColors.heroBanner,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  loc.userName.isNotEmpty ? loc.userName : 'Pegawai',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              Icon(
                Icons.location_pin,
                color: isSelected ? ClayColors.primaryAccent : ClayColors.primaryAccent,
                size: 32,
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Lokasi Pegawai'),
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final unitState = ref.watch(unitProvider);
              final units = unitState.units;
              
              if (units.isEmpty) {
                return const SizedBox.shrink();
              }
              
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: DropdownButton<String>(
                  value: _selectedUnitId,
                  hint: const Text('Jabatan', style: TextStyle(fontSize: 14, color: Colors.white)),
                  style: ClayTypography.body.copyWith(color: ClayColors.textPrimary),
                  dropdownColor: ClayColors.cardSurface,
                  iconEnabledColor: Colors.white,
                  underline: const SizedBox.shrink(),
                  isDense: true,
                  // Closed state sits on the navy app bar: white, width-limited label.
                  selectedItemBuilder: (context) => units.map((u) => u.name)
                      .map((name) => ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                            ),
                          ))
                      .toList(),
                  items: units.map((unit) {
                    return DropdownMenuItem(
                      value: unit.id,
                      child: Text(unit.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedUnitId = value;
                    });
                    _load();
                  },
                ),
              );
            },
          ),
          ClayHeaderAction(
            icon: Icons.refresh,
            semanticLabel: 'Muat semula',
            onPressed: _isLoading ? null : _load,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _defaultCenter,
            initialZoom: 10,
            onMapReady: () {
              setState(() => _mapReady = true);
              _fitBounds();
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'my.gov.mdj.epantau',
            ),
            MarkerLayer(markers: _markers),
          ],
        ),
        // Loading overlay
        if (_isLoading)
          Container(
            color: ClayColors.pageBackground.withValues(alpha: 0.6),
            child: const Center(child: CircularProgressIndicator()),
          ),
        // Error overlay: a readable card over a light scrim
        if (!_isLoading && _error != null)
          Container(
            color: ClayColors.pageBackground.withValues(alpha: 0.85),
            child: EmptyMessage(
              icon: Icons.error_outline,
              message: _error!,
              action: FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Cuba lagi')),
            ),
          ),
        // Empty state overlay
        if (!_isLoading && _error == null && _locations.isEmpty)
          Container(
            color: ClayColors.pageBackground.withValues(alpha: 0.85),
            child: const EmptyMessage(
              icon: Icons.location_off_outlined,
              message: 'Tiada lokasi pegawai terkini.\nLokasi yang dikongsi dalam 24 jam terakhir akan dipaparkan di sini.',
            ),
          ),
        // Bottom officer cards
        if (!_isLoading && _error == null && _locations.isNotEmpty)
          Positioned(
          left: 0,
          right: 0,
          bottom: 16 + MediaQuery.of(context).padding.bottom,
          child: SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _locations.length,
              itemBuilder: (context, index) {
                final log = _locations[index];
                final isSelected = _selectedLocation?.id == log.id;
                return GestureDetector(
                  onTap: () => _onMarkerTapped(log),
                  child: Container(
                    width: 220,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    child: ClayCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: isSelected ? ClayColors.primaryAccent : ClayColors.primaryAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  log.userName.isNotEmpty ? log.userName : 'Pegawai',
                                  style: ClayTypography.cardTitle.copyWith(fontSize: 14),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            log.displayStatus,
                            style: ClayTypography.bodySmall.copyWith(color: ClayColors.textSecondary),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Text(
                            formatDateTime(log.timestamp),
                            style: ClayTypography.bodySmall.copyWith(
                              color: ClayColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
