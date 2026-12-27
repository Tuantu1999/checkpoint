import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/app_constants.dart';
import '../../location/domain/location_models.dart';

class OfficeLocationScreen extends ConsumerStatefulWidget {
  const OfficeLocationScreen({super.key});
  @override
  ConsumerState<OfficeLocationScreen> createState() => _OfficeLocationScreenState();
}

class _OfficeLocationScreenState extends ConsumerState<OfficeLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _radius = TextEditingController();
  final _accuracy = TextEditingController();
  bool _loaded = false;
  bool _saving = false;
  String _radiusPreset = '100';

  @override
  void dispose() { for (final c in [_name,_address,_lat,_lng,_radius,_accuracy]) c.dispose(); super.dispose(); }

  void _load(OfficeLocationConfig c) {
    if (_loaded) return;
    _name.text = c.name;
    _address.text = c.address;
    _lat.text = c.latitude.toString();
    _lng.text = c.longitude.toString();
    _radius.text = c.geofenceRadiusMeters.toStringAsFixed(0);
    _accuracy.text = c.accuracyThresholdMeters.toStringAsFixed(0);
    final preset = ['50','100','150','200'].contains(_radius.text) ? _radius.text : 'custom';
    _radiusPreset = preset;
    _loaded = true;
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final config = OfficeLocationConfig(
      name: _name.text.trim(),
      address: _address.text.trim(),
      latitude: _d(_lat),
      longitude: _d(_lng),
      geofenceRadiusMeters: _d(_radius),
      accuracyThresholdMeters: _d(_accuracy),
    );
    await ref.read(settingsRepositoryProvider).saveOfficeConfig(config);
    ref.invalidate(officeConfigProvider);
    if (mounted) { setState(() => _saving = false); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Office location saved.'))); Navigator.pop(context); }
  }

  @override
  Widget build(BuildContext context) {
    final officeAsync = ref.watch(officeConfigProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Office location')),
      body: officeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (config) {
          _load(config);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text('GPS is used only when you tap an attendance action. No continuous tracking.', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 16),
                TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Office name'), validator: (v)=> (v==null||v.trim().isEmpty)?'Required':null),
                const SizedBox(height: 12),
                TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextFormField(controller: _lat, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Latitude'), validator: (v)=> double.tryParse(v??'')==null?'Invalid':null)),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _lng, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Longitude'), validator: (v)=> double.tryParse(v??'')==null?'Invalid':null)),
                ]),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _radiusPreset,
                  decoration: const InputDecoration(labelText: 'Geofence radius'),
                  items: const [
                    DropdownMenuItem(value: '50', child: Text('50 m')),
                    DropdownMenuItem(value: '100', child: Text('100 m')),
                    DropdownMenuItem(value: '150', child: Text('150 m')),
                    DropdownMenuItem(value: '200', child: Text('200 m')),
                    DropdownMenuItem(value: 'custom', child: Text('Custom')),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _radiusPreset = v ?? '100';
                      if (_radiusPreset != 'custom') _radius.text = _radiusPreset;
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _radius, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Geofence radius (meters)'), validator: (v)=> (_d(_radius) <= 0) ? 'Enter a valid radius' : null),
                const SizedBox(height: 12),
                TextFormField(controller: _accuracy, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'GPS accuracy threshold (meters)'), validator: (v)=> (_d(_accuracy) <= 0) ? 'Enter a valid threshold' : null),
                const SizedBox(height: 20),
                FilledButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Save')),
              ],
            ),
          );
        },
      ),
    );
  }
}
