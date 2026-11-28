import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/subscriber.dart';
import '../services/database_service.dart';
import '../widgets/subscriber_card.dart';
import 'subscriber_detail_screen.dart';

class ExpiredAlertsScreen extends StatelessWidget {
  final List<Subscriber> expiredSubscribers;
  final VoidCallback onDataChanged;

  const ExpiredAlertsScreen({
    super.key,
    required this.expiredSubscribers,
    required this.onDataChanged,
  });

  Future<void> _quickRenew(BuildContext context, Subscriber sub) async {
    await DatabaseService.instance.renewSubscriber(
      sub,
      durationDays: 30,
      planName: 'اشتراك شهري (30 يوم)',
      price: sub.price > 0 ? sub.price : 50000,
    );
    onDataChanged();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تجديد اشتراك ${sub.fullName} لمدة 30 يوماً')),
      );
    }
  }

  Future<void> _callSubscriber(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy/MM/dd');

    if (expiredSubscribers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withOpacity(0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  size: 54,
                  color: Color(0xFF22C55E),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'لا توجد اشتراكات منتهية حالياً',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'جميع المشتركين في O2-GYM اشتراكاتهم سارية المفعول.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444).withOpacity(0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.45)),
          ),
          child: Row(
            children: [
              const Icon(Icons.notifications_active_rounded, color: Color(0xFFEF4444)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'تنبيه: يوجد ${expiredSubscribers.length} مشترك انتهى اشتراكهم ويحتاجون إلى تجديد.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: expiredSubscribers.length,
            itemBuilder: (context, index) {
              final sub = expiredSubscribers[index];
              return SubscriberCard(
                subscriber: sub,
                onTap: () async {
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => SubscriberDetailScreen(subscriber: sub),
                    ),
                  );
                  if (updated == true) onDataChanged();
                },
                onRenew: () => _quickRenew(context, sub),
                onCall: () => _callSubscriber(sub.phone),
              );
            },
          ),
        ),
      ],
    );
  }
}
