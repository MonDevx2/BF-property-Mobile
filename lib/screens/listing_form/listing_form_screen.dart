import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/thai_provinces.dart';
import '../../core/utils/validators.dart';
import '../../models/property_model.dart';
import '../../providers/core_providers.dart';
import '../../providers/properties_provider.dart';

class ListingFormScreen extends ConsumerStatefulWidget {
  final PropertyModel? initialProperty;

  const ListingFormScreen({super.key, this.initialProperty});

  @override
  ConsumerState<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState extends ConsumerState<ListingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  int _step = 0;

  late int _propertyType;
  late String _province;
  late double _lat;
  late double _lng;
  late int _familySize;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _sizeCtrl;
  late final TextEditingController _bedsCtrl;
  late final TextEditingController _bathsCtrl;
  late final TextEditingController _floorsCtrl;
  late final TextEditingController _parkingCtrl;
  late final TextEditingController _detailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _subDistrictCtrl;
  late final TextEditingController _zipCtrl;
  late final TextEditingController _landmarkCtrl;

  late Set<String> _furniture;
  late Set<String> _centralServices;
  late List<ImageItem> _outsideImages;
  late List<ImageItem> _insideImages;
  bool _saving = false;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProperty;
    _propertyType = p?.propertyType ?? 1;
    _province = p?.province.isNotEmpty == true ? p!.province : 'กรุงเทพมหานคร';
    _lat = p?.latitude ?? 13.750573;
    _lng = p?.longitude ?? 100.498519;
    _familySize = p?.familySize ?? 1;

    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _priceCtrl = TextEditingController(text: p?.price.toString() ?? '');
    _sizeCtrl = TextEditingController(text: p?.propertySize.toString() ?? '');
    _bedsCtrl = TextEditingController(text: (p?.bedrooms ?? 2).toString());
    _bathsCtrl = TextEditingController(text: (p?.bathrooms ?? 1).toString());
    _floorsCtrl = TextEditingController(text: (p?.floors ?? 1).toString());
    _parkingCtrl = TextEditingController(text: (p?.parkingSpaces ?? 1).toString());
    _detailCtrl = TextEditingController(text: p?.detail ?? '');
    _addressCtrl = TextEditingController(text: p?.address ?? '');
    _districtCtrl = TextEditingController(text: p?.district ?? '');
    _subDistrictCtrl = TextEditingController(text: p?.subDistrict ?? '');
    _zipCtrl = TextEditingController(text: p?.zipCode ?? '');
    _landmarkCtrl = TextEditingController(text: p?.landmark ?? '');

    _furniture = Set.from(p?.furniture ?? []);
    _centralServices = Set.from(p?.centralServices ?? []);
    _outsideImages = List.from(p?.outsideImages ?? []);
    _insideImages = List.from(p?.insideImages ?? []);
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _priceCtrl,
      _sizeCtrl,
      _bedsCtrl,
      _bathsCtrl,
      _floorsCtrl,
      _parkingCtrl,
      _detailCtrl,
      _addressCtrl,
      _districtCtrl,
      _subDistrictCtrl,
      _zipCtrl,
      _landmarkCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAndUpload(String category) async {
    final files = await _picker.pickMultiImage(limit: 5);
    if (files.isEmpty) return;
    setState(() => _uploading = true);
    try {
      final urls = await ref
          .read(propertyRepositoryProvider)
          .uploadImages(files.map((f) => f.path).toList(), category: category);
      setState(() {
        if (category == 'outside') {
          _outsideImages = [..._outsideImages, ...urls].take(5).toList();
        } else {
          _insideImages = [..._insideImages, ...urls].take(5).toList();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _step = 0);
      return;
    }
    setState(() => _saving = true);
    try {
      final payload = {
        'name': _nameCtrl.text.trim(),
        'property_type': _propertyType,
        'status': widget.initialProperty?.status ?? 1,
        'price': int.tryParse(_priceCtrl.text.trim()) ?? 0,
        'property_size': double.tryParse(_sizeCtrl.text.trim()) ?? 1,
        'family_size': _familySize,
        'bedrooms': int.tryParse(_bedsCtrl.text.trim()) ?? 0,
        'bathrooms': int.tryParse(_bathsCtrl.text.trim()) ?? 0,
        'floors': int.tryParse(_floorsCtrl.text.trim()) ?? 1,
        'parking_spaces': int.tryParse(_parkingCtrl.text.trim()) ?? 0,
        'detail': _detailCtrl.text.trim(),
        'latitude': _lat,
        'longitude': _lng,
        'address': _addressCtrl.text.trim(),
        'landmark': _landmarkCtrl.text.trim(),
        'sub_district': _subDistrictCtrl.text.trim(),
        'district': _districtCtrl.text.trim(),
        'province': _province,
        'zip_code': _zipCtrl.text.trim(),
        'furniture': _furniture.toList(),
        'central_services': _centralServices.toList(),
        'outside_images': _outsideImages.map((e) => e.toJson()).toList(),
        'inside_images': _insideImages.map((e) => e.toJson()).toList(),
      };
      final repo = ref.read(propertyRepositoryProvider);
      if (widget.initialProperty == null) {
        await repo.create(payload);
      } else {
        await repo.update(widget.initialProperty!.id, payload);
      }
      await ref.read(myListingsProvider.notifier).refresh();
      ref.invalidate(recommendedPropertiesProvider);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEdit = widget.initialProperty != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? l10n.tr('editListing') : l10n.tr('addListing'))),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _step,
          onStepTapped: (i) => setState(() => _step = i),
          onStepContinue: () {
            if (_step < 2) {
              setState(() => _step += 1);
            } else {
              _save();
            }
          },
          onStepCancel: () {
            if (_step > 0) setState(() => _step -= 1);
          },
          controlsBuilder: (_, details) => Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(
              children: [
                FilledButton(
                  onPressed: _saving ? null : details.onStepContinue,
                  child: Text(
                    _step == 2
                        ? (_saving ? '...' : l10n.tr('publishListing'))
                        : l10n.tr('next'),
                  ),
                ),
                const SizedBox(width: 10),
                if (_step > 0)
                  OutlinedButton(
                    onPressed: details.onStepCancel,
                    child: Text(l10n.tr('back')),
                  ),
              ],
            ),
          ),
          steps: [
            Step(
              title: Text(l10n.tr('browseType')),
              isActive: _step >= 0,
              content: Column(
                children: [
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _propertyType,
                    decoration: InputDecoration(labelText: l10n.tr('browseType')),
                    items: [1, 2, 3]
                        .map((t) => DropdownMenuItem(value: t, child: Text(l10n.propertyTypeLabel(t))))
                        .toList(),
                    onChanged: (v) => setState(() => _propertyType = v ?? 1),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(labelText: l10n.tr('searchHint')),
                    validator: (v) => Validators.requiredText(v, label: 'Name', minLength: 3),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: l10n.tr('price')),
                          validator: (v) => Validators.positiveNumber(v, label: 'Price'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _sizeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: '${l10n.tr('size')} (${l10n.sizeUnit(_propertyType)})'),
                          validator: (v) => Validators.positiveNumber(v, label: 'Size'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _bedsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.tr('bedrooms')))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _bathsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.tr('bathrooms')))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _parkingCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.tr('parking')))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _detailCtrl, maxLines: 3, decoration: InputDecoration(labelText: l10n.tr('description'))),
                ],
              ),
            ),
            Step(
              title: Text(l10n.tr('location')),
              isActive: _step >= 1,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 200,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(_lat, _lng),
                          initialZoom: 13,
                          onTap: (_, point) => setState(() {
                            _lat = point.latitude;
                            _lng = point.longitude;
                          }),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.housetoyou.bfproperty',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(_lat, _lng),
                                width: 34,
                                height: 34,
                                child: const Icon(Icons.location_pin, color: AppTheme.navy, size: 34),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _province,
                    decoration: InputDecoration(labelText: l10n.tr('province')),
                    items: ThaiProvinces.all
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) => setState(() => _province = v ?? 'กรุงเทพมหานคร'),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: _districtCtrl, decoration: const InputDecoration(labelText: 'District')),
                  const SizedBox(height: 10),
                  TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Address')),
                  const SizedBox(height: 10),
                  TextField(controller: _zipCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Zip Code')),
                ],
              ),
            ),
            Step(
              title: Text(l10n.tr('amenities')),
              isActive: _step >= 2,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.tr('furniture'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ThaiProvinces.furnitureOptions.map((item) {
                      final selected = _furniture.contains(item);
                      return FilterChip(
                        label: Text(item),
                        selected: selected,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _furniture.add(item);
                          } else {
                            _furniture.remove(item);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.tr('centralServices'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ThaiProvinces.centralServices.map((item) {
                      final selected = _centralServices.contains(item);
                      return FilterChip(
                        label: Text(item),
                        selected: selected,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _centralServices.add(item);
                          } else {
                            _centralServices.remove(item);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text('${l10n.tr('outsidePhotos')} (${_outsideImages.length})'),
                        onPressed: _uploading ? null : () => _pickAndUpload('outside'),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_outlined),
                        label: Text('${l10n.tr('insidePhotos')} (${_insideImages.length})'),
                        onPressed: _uploading ? null : () => _pickAndUpload('inside'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
