import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/subscriber.dart';
import '../services/database_service.dart';

class AddEditSubscriberScreen extends StatefulWidget {
  final Subscriber? subscriber;

  const AddEditSubscriberScreen({super.key, this.subscriber});

  @override
  State<AddEditSubscriberScreen> createState() => _AddEditSubscriberScreenState();
}

class _AddEditSubscriberScreenState extends State<AddEditSubscriberScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _notesController;
  late TextEditingController _priceController;

  late DateTime _startDate;
  late DateTime _expiryDate;
  String? _photoPath;
  bool _photoChanged = false;
  String _selectedPlan = 'اشتراك شهري (30 يوم)';
  int _planDays = 30;
  bool _isSaving = false;

  final List<Map<String, dynamic>> _plans = [
    {'name': 'اشتراك شهري (30 يوم)', 'days': 30, 'price': 50000.0},
    {'name': 'اشتراك ربع سنوي (90 يوم)', 'days': 90, 'price': 130000.0},
    {'name': 'اشتراك نصف سنوي (180 يوم)', 'days': 180, 'price': 240000.0},
    {'name': 'اشتراك سنوي (365 يوم)', 'days': 365, 'price': 450000.0},
  ];

  @override
  void initState() {
    super.initState();
    final sub = widget.subscriber;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _nameController = TextEditingController(text: sub?.fullName ?? '');
    _phoneController = TextEditingController(text: sub?.phone ?? '');
    _emailController = TextEditingController(text: sub?.email ?? '');
    _notesController = TextEditingController(text: sub?.notes ?? '');
    _priceController = TextEditingController(
      text: sub != null ? sub.price.toStringAsFixed(0) : '50000',
    );

    _photoPath = sub?.photoPath;
    _startDate = sub?.startDate ?? today;
    _expiryDate = sub?.expiryDate ?? today.add(const Duration(days: 30));
    if (sub != null) {
      _selectedPlan = sub.planName;
      final diff = _expiryDate.difference(_startDate).inDays;
      _planDays = diff > 0 ? diff : 30;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _photoPath = picked.path;
          _photoChanged = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر اختيار الصورة: $e')),
        );
      }
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1B18),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'الصورة الشخصية للمشترك',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFFFF6A00)),
                  title: const Text('التقاط صورة بالكاميرا'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickPhoto(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: Color(0xFFFF6A00)),
                  title: const Text('اختيار من معرض الصور'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickPhoto(ImageSource.gallery);
                  },
                ),
                if (_photoPath != null && _photoPath!.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                    title: const Text('إزالة الصورة الحالية'),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _photoPath = null;
                        _photoChanged = true;
                      });
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _expiryDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFF6A00),
              surface: Color(0xFF1E1B18),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          _expiryDate = _startDate.add(Duration(days: _planDays));
        } else {
          _expiryDate = picked;
        }
      });
    }
  }

  void _onPlanSelected(Map<String, dynamic> plan) {
    setState(() {
      _selectedPlan = plan['name'] as String;
      _planDays = plan['days'] as int;
      _priceController.text = (plan['price'] as double).toStringAsFixed(0);
      _expiryDate = _startDate.add(Duration(days: _planDays));
    });
  }

  Future<void> _saveSubscriber() async {
    if (!_formKey.currentState!.validate()) return;

    if (_expiryDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تاريخ نفاذ الاشتراك يجب أن يكون بعد تاريخ الاشتراك')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      String? finalPhotoPath = _photoPath;
      if (_photoChanged && _photoPath != null && _photoPath!.isNotEmpty) {
        finalPhotoPath = await DatabaseService.instance.saveSubscriberPhoto(_photoPath!);
      }

      final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
      final sub = Subscriber(
        id: widget.subscriber?.id,
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        photoPath: finalPhotoPath,
        planName: _selectedPlan,
        price: price,
        startDate: _startDate,
        expiryDate: _expiryDate,
        createdAt: widget.subscriber?.createdAt,
      );

      if (widget.subscriber == null) {
        await DatabaseService.instance.insertSubscriber(sub);
      } else {
        await DatabaseService.instance.updateSubscriber(sub);
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء الحفظ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy/MM/dd');
    final isEditing = widget.subscriber != null;
    final hasPhoto = _photoPath != null && _photoPath!.isNotEmpty && File(_photoPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'تعديل بيانات المشترك' : 'إضافة مشترك جديد'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: GestureDetector(
                onTap: _showPhotoOptions,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 52,
                      backgroundColor: const Color(0xFFFF6A00).withOpacity(0.16),
                      backgroundImage: hasPhoto ? FileImage(File(_photoPath!)) : null,
                      child: !hasPhoto
                          ? const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 42,
                              color: Color(0xFFFF6A00),
                            )
                          : null,
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF6A00),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt_rounded, size: 18, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: _showPhotoOptions,
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: Text(hasPhoto ? 'تغيير الصورة الشخصية' : 'إضافة صورة شخصية للمشترك'),
              ),
            ),
            const SizedBox(height: 12),
            _sectionTitle('المعلومات الشخصية'),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل للمشترك *',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (val) =>
                  (val == null || val.trim().isEmpty) ? 'يرجى إدخال اسم المشترك' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف *',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (val) =>
                  (val == null || val.trim().isEmpty) ? 'يرجى إدخال رقم الهاتف' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'البريد الإلكتروني (اختياري)',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('باقة الاشتراك والمدة'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _plans.map((plan) {
                final isSelected = _selectedPlan == plan['name'];
                return ChoiceChip(
                  label: Text(plan['name'] as String),
                  selected: isSelected,
                  selectedColor: const Color(0xFFFF6A00),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (_) => _onPlanSelected(plan),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'قيمة الاشتراك',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DatePickerTile(
                    title: 'تاريخ الاشتراك',
                    dateText: dateFmt.format(_startDate),
                    onTap: () => _pickDate(isStart: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DatePickerTile(
                    title: 'تاريخ نفاذ الاشتراك',
                    dateText: dateFmt.format(_expiryDate),
                    onTap: () => _pickDate(isStart: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'ملاحظات إضافية (هدف التدريب، خزانة، إلخ)',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveSubscriber,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(isEditing ? 'حفظ التعديلات' : 'إضافة المشترك'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF6A00),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Color(0xFFFF6A00),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final String title;
  final String dateText;
  final VoidCallback onTap;

  const _DatePickerTile({
    required this.title,
    required this.dateText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: title,
          prefixIcon: const Icon(Icons.calendar_month_rounded, size: 20),
        ),
        child: Text(
          dateText,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }
}
