// ... existing code ...
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../models/models.dart';
// ... existing code ...
class _SiteFormPageState extends ConsumerState<SiteFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _mapController = MapController();
  late final _name = TextEditingController(text: widget.site?.name ?? '');
  late final _address = TextEditingController(text: widget.site?.address ?? '');
  late final _lat = TextEditingController(text: widget.site?.latitude?.toString() ?? '');
  late final _lng = TextEditingController(text: widget.site?.longitude?.toString() ?? '');
  late final _notes = TextEditingController(text: widget.site?.notes ?? '');
  late String _category = widget.site?.category ?? '';
  late int _radius = widget.site?.radiusMeters ?? 200;
  late String? _unitId = widget.site?.unitId;
  bool _locating = false;
  bool _saving = false;

  // Koordinat lalai: Kuala Klawang, Jelebu
  static const LatLng _defaultCenter = LatLng(2.9378, 102.0754);

  LatLng? get _selectedPoint {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat != null && lng != null && lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180) {
      return LatLng(lat, lng);
    }
    return null;
  }

  void _setPoint(LatLng point, {bool moveMap = false}) {
    setState(() {
      _lat.text = point.latitude.toStringAsFixed(6);
      _lng.text = point.longitude.toStringAsFixed(6);
    });
    if (moveMap) {
      _mapController.move(point, 16.5);
    }
  }

  @override
  void initState() {
// ... existing code ...
      setState(() {
        _lat.text = loc.latitude.toStringAsFixed(6);
        _lng.text = loc.longitude.toStringAsFixed(6);
        if (_address.text.trim().isEmpty) _address.text = loc.address;
      });
      _mapController.move(LatLng(loc.latitude, loc.longitude), 16.5);
    } catch (e) {
// ... existing code ...
              PanelCard(
                title: 'Koordinat GPS (OpenStreetMap)',
                action: TextButton.icon(
                  onPressed: _locating ? null : _useCurrentLocation,
                  icon: _locating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location, size: 18),
                  label: const Text('Guna lokasi semasa'),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Klik atau ketik di atas peta di bawah untuk menetapkan pin lokasi secara automatik.', style: ClayTypography.bodySmall),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 280,
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _selectedPoint ?? _defaultCenter,
                            initialZoom: _selectedPoint != null ? 16.5 : 14.0,
                            onTap: (_, point) => _setPoint(point),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'my.gov.mdjelebu.epantau',
                            ),
                            if (_selectedPoint != null) ...[
                              CircleLayer(
                                circles: [
                                  CircleMarker(
                                    point: _selectedPoint!,
                                    radius: _radius.toDouble(),
                                    useRadiusInMeter: true,
                                    color: ClayColors.primaryAccent.withValues(alpha: 0.18),
                                    borderColor: ClayColors.primaryAccent,
                                    borderStrokeWidth: 2,
                                  ),
                                ],
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _selectedPoint!,
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.topCenter,
                                    child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _lat,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: const InputDecoration(labelText: 'Latitud'),
                            validator: (v) => _coord(v, -90, 90),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _lng,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: const InputDecoration(labelText: 'Longitud'),
                            validator: (v) => _coord(v, -180, 180),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Radius pengesahan: $_radius m', style: ClayTypography.cardTitle),
// ... existing code ...