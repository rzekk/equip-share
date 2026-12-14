import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/image_picking.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../data/mock_data.dart';
import '../../data/models/equipment.dart';
import '../../state/equipment_notifier.dart';
import '../../state/media_notifier.dart';

/// Форма створення (existing == null) або редагування обладнання.
class EquipmentFormScreen extends StatefulWidget {
  const EquipmentFormScreen({super.key, this.existing});

  final Equipment? existing;

  static Future<void> open(BuildContext context, {Equipment? existing}) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EquipmentFormScreen(existing: existing),
    );
  }

  @override
  State<EquipmentFormScreen> createState() => _EquipmentFormScreenState();
}

class _EquipmentFormScreenState extends State<EquipmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _inventory;
  late final TextEditingController _location;
  late final TextEditingController _hold;
  late final TextEditingController _description;
  late String _category;
  late EquipmentStatus _status;
  bool _saving = false;
  String? _error;

  // Вибране, але ще не завантажене фото (вантажиться під час збереження).
  Uint8List? _pendingBytes;
  String? _pendingName;
  bool _removePhoto = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _inventory = TextEditingController(text: e?.inventoryNumber ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _hold = TextEditingController(text: '${e?.maxHoldHours ?? 24}');
    _description = TextEditingController(text: e?.description ?? '');
    _category = e?.category ?? MockData.formCategories.first;
    _status = e?.status ?? EquipmentStatus.available;
  }

  @override
  void dispose() {
    for (final c in [_title, _inventory, _location, _hold, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validateInventory(String? value) {
    final required =
        Validators.required(value, message: 'Введіть інвентарний номер');
    if (required != null) return required;
    final taken = context
        .read<EquipmentNotifier>()
        .inventoryNumberTaken(value!, excludeId: widget.existing?.id);
    return taken ? 'Такий інвентарний номер уже існує' : null;
  }

  String? _validateHold(String? value) {
    final n = int.tryParse((value ?? '').trim());
    if (n == null || n < 1 || n > 72) return 'Вкажіть ціле число від 1 до 72';
    return null;
  }

  Future<void> _pickPhoto() async {
    final picked = await pickImageFromGallery();
    if (picked == null || !mounted) return;
    setState(() {
      _pendingBytes = picked.bytes;
      _pendingName = picked.name;
      _removePhoto = false;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final notifier = context.read<EquipmentNotifier>();
    final media = context.read<MediaNotifier>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.existing;
    final id = existing?.id ?? notifier.newId();

    // 1) Якщо вибрано нове фото — спочатку завантажуємо його в хмарне сховище.
    String? photoUrl = _removePhoto ? null : existing?.photoUrl;
    final bytes = _pendingBytes;
    if (bytes != null) {
      final result = await media.uploadEquipmentPhoto(
        equipmentId: id,
        bytes: bytes,
        fileName: _pendingName ?? 'photo.jpg',
      );
      if (!mounted) return;
      if (!result.ok) {
        setState(() {
          _saving = false;
          _error = result.error;
        });
        return;
      }
      photoUrl = result.url;
    }

    // 2) Зберігаємо документ у Firestore разом з посиланням на фото.
    final item = Equipment(
      id: id,
      title: _title.text.trim(),
      category: _category,
      inventoryNumber: _inventory.text.trim(),
      status: _status,
      location: _location.text.trim(),
      description: _description.text.trim(),
      maxHoldHours: int.parse(_hold.text.trim()),
      ownerId: existing?.ownerId ?? '',
      photoUrl: photoUrl,
    );
    try {
      if (existing == null) {
        await notifier.add(item);
      } else {
        await notifier.update(item);
      }
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
            content: Text(
                existing == null ? 'Обладнання додано.' : 'Зміни збережено.')),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Не вдалося зберегти. Спробуйте ще раз.';
        });
      }
    }
  }

  Widget _buildPhotoSection() {
    final existingUrl = _removePhoto ? null : widget.existing?.photoUrl;
    final Widget preview;
    if (_pendingBytes != null) {
      preview = Image.memory(_pendingBytes!, fit: BoxFit.cover);
    } else if (existingUrl != null) {
      preview = Image.network(
        existingUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.broken_image_outlined, color: AppColors.textHint),
      );
    } else {
      preview =
          const Icon(Icons.image_outlined, size: 32, color: AppColors.textHint);
    }
    final hasPhoto = _pendingBytes != null || existingUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Photo',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text)),
        const SizedBox(height: AppSpacing.small),
        Row(
          children: [
            Container(
              width: 96,
              height: 72,
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: preview,
            ),
            const SizedBox(width: AppSpacing.normal),
            Expanded(
              child: Wrap(
                spacing: AppSpacing.small,
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickPhoto,
                    icon: const Icon(Icons.upload_outlined, size: 16),
                    label: Text(hasPhoto ? 'Change photo' : 'Choose photo'),
                  ),
                  if (hasPhoto)
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => setState(() {
                                _pendingBytes = null;
                                _pendingName = null;
                                _removePhoto = true;
                              }),
                      child: const Text('Remove'),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'JPG, PNG або WebP, до 5 МБ. Файл завантажується у хмарне сховище під час збереження.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 820),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit ? 'Edit Equipment' : 'Add Equipment',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontSize: 20),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEdit
                                ? 'Update the equipment details and availability.'
                                : 'Add shared equipment to the inventory.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.normal),
                AppTextField(
                  label: 'Title',
                  controller: _title,
                  validator: (v) =>
                      Validators.required(v, message: 'Введіть назву'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.normal),
                AppTextField(
                  label: 'Inventory Number',
                  hint: 'INV-000-X',
                  controller: _inventory,
                  validator: _validateInventory,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.normal),
                AppDropdown<String>(
                  label: 'Category',
                  value: _category,
                  items: MockData.formCategories,
                  labelOf: (c) => c,
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: AppSpacing.normal),
                AppDropdown<EquipmentStatus>(
                  label: 'Status',
                  value: _status,
                  items: EquipmentStatus.values,
                  labelOf: (s) => s.label,
                  onChanged: (v) => setState(() => _status = v),
                ),
                const SizedBox(height: AppSpacing.normal),
                AppTextField(
                  label: 'Location',
                  hint: 'Imaging Core · Lab 3.214',
                  controller: _location,
                  validator: (v) =>
                      Validators.required(v, message: 'Вкажіть розташування'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.normal),
                AppTextField(
                  label: 'Standard hold (hours)',
                  controller: _hold,
                  keyboardType: TextInputType.number,
                  validator: _validateHold,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.normal),
                AppTextField(
                  label: 'Description',
                  controller: _description,
                  maxLines: 4,
                ),
                const SizedBox(height: AppSpacing.normal),
                _buildPhotoSection(),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.normal),
                  StatusBanner(message: _error!),
                ],
                const SizedBox(height: AppSpacing.medium),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppSpacing.small),
                    LoadingButton(
                      label: _isEdit ? 'Save Changes' : 'Create',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
