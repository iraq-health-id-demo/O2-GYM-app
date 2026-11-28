import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/subscriber.dart';
import '../services/database_service.dart';
import '../widgets/subscriber_avatar.dart';
import 'add_edit_subscriber_screen.dart';

class SubscriberDetailScreen extends StatefulWidget {
  final Subscriber subscriber;

  const SubscriberDetailScreen({super.key, required this.subscriber});

  @override
  State<SubscriberDetailScreen> createState() => _SubscriberDetailScreenState();
}

class _SubscriberDetailScreenState extends State<SubscriberDetailScreen> {
  late Subscriber _sub;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _sub = widget.subscriber;
  }

  void _openPhotoPreview() {
    final path = _sub.photoPath;
    if (path == null || path.isEmpty || !File(path).existsSync()) return;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        child: InteractiveViewer(
          child: Image.file(File(path), fit: BoxFit.contain),
        ),
      ),
    );
  }

  Future<void> _renewDialog() async {
    int selectedDays = 30;
    String selectedPlan = 'اشتراك شهري (30 يوم)';
    double selectedPrice = 50000;

    final options = [
      {'name': 'اشتراك شهري (30 يوم)', 'days': 30, 'price': 50000.0},
      {'name': 'اشتراك ربع سنوي (90 يوم)', 'days': 90, 'price': 130000.0},
      {'name': 'اشتراك نصف سنوي (180 يوم)', 'days': 180, 'price': 240000.0},
      {'name': 'اشتراك سنوي (365 يوم)', 'days': 365, 'price': 450000.0},
    ];

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: const Color(0xFF1E1B18),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تجديد اشتراك: ${_sub.fullName}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  ...options.map((opt) {
                    final name = opt['name'] as String;
                    final days = opt['days'] as int;
                    final price = opt['price'] as double;
                    return RadioListTile<int>(
                      value: days,
                      groupValue: selectedDays,
                      activeColor: const Color(0xFFFF6A00),
                      title: Text(name),
                      subtitle: Text('السعر: ${price.toStringAsFixed(0)}'),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedDays = val;
                            selectedPlan = name;
                            selectedPrice = price;
                          });
                        }
                      },
                    );
                  }),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(ctx, true),
                      icon: const Icon(Icons.autorenew_rounded),
                      label: const Text('تأكيد التجديد'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6A00),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (confirmed == true) {
      final updated = await DatabaseService.instance.renewSubscriber(
        _sub,
        durationDays: selectedDays,
        planName: selectedPlan,
        price: selectedPrice,
      );
      setState(() {
        _sub = updated;
        _changed = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تجديد الاشتراك بنجاح')),
        );
      }
    }
  }

  Future<void> _deleteSubscriber() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B18),
        title: const Text('حذف المشترك'),
        content: Text('هل أنت متأكد من حذف "${_sub.fullName}" نهائياً؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm == true && _sub.id != null) {
      await DatabaseService.instance.deleteSubscriber(_sub.id!);
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  Future<void> _callPhone() async {
    final uri = Uri(scheme: 'tel', path: _sub.phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy/MM/dd');
    final expired = _sub.isExpired;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_changed);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تفاصيل المشترك'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'تعديل',
              onPressed: () async {
                final res = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => AddEditSubscriberScreen(subscriber: _sub),
                  ),
                );
                if (res == true) {
                  final all = await DatabaseService.instance.getAllSubscribers();
                  final refreshed = all.firstWhere(
                    (e) => e.id == _sub.id,
                    orElse: () => _sub,
                  );
                  setState(() {
                    _sub = refreshed;
                    _changed = true;
                  });
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
              tooltip: 'حذف',
              onPressed: _deleteSubscriber,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1B18),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: expired
                      ? const Color(0xFFEF4444).withOpacity(0.5)
                      : const Color(0xFFFF6A00).withOpacity(0.35),
                ),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _openPhotoPreview,
                    child: SubscriberAvatar(subscriber: _sub, radius: 46),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _sub.fullName,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    expired
                        ? 'الاشتراك منتهي منذ ${_sub.daysOverdue} يوم'
                        : 'الاشتراك فعال (${_sub.daysRemaining} يوم متبقي)',
                    style: TextStyle(
                      color: expired ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _infoRow(Icons.phone_rounded, 'رقم الهاتف', _sub.phone, onTap: _callPhone),
            _infoRow(Icons.email_outlined, 'البريد الإلكتروني', _sub.email ?? 'غير محدد'),
            _infoRow(Icons.fitness_center_rounded, 'الباقة', _sub.planName),
            _infoRow(Icons.payments_outlined, 'قيمة الاشتراك', '${_sub.price.toStringAsFixed(0)}'),
            _infoRow(Icons.play_circle_outline_rounded, 'تاريخ الاشتراك', dateFmt.format(_sub.startDate)),
            _infoRow(Icons.event_busy_rounded, 'تاريخ نفاذ الاشتراك', dateFmt.format(_sub.expiryDate)),
            _infoRow(Icons.note_alt_outlined, 'ملاحظات', _sub.notes ?? 'لا توجد ملاحظات'),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _renewDialog,
              icon: const Icon(Icons.autorenew_rounded),
              label: const Text('تجديد الاشتراك الآن'),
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

  Widget _infoRow(IconData icon, String label, String value, {VoidCallback? onTap}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFFF6A00)),
        title: Text(label, style: const TextStyle(fontSize: 12.5, color: Colors.white60)),
        subtitle: Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
        ),
        trailing: onTap != null ? const Icon(Icons.call_rounded, color: Color(0xFF22C55E)) : null,
        onTap: onTap,
      ),
    );
  }
}
