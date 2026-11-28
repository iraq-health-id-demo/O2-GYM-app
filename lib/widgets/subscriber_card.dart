import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/subscriber.dart';
import 'subscriber_avatar.dart';

class SubscriberCard extends StatelessWidget {
  final Subscriber subscriber;
  final VoidCallback onTap;
  final VoidCallback onRenew;
  final VoidCallback? onCall;

  const SubscriberCard({
    super.key,
    required this.subscriber,
    required this.onTap,
    required this.onRenew,
    this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy/MM/dd');
    final bool expired = subscriber.isExpired;
    final bool soon = subscriber.isExpiringSoon;

    final Color statusColor = expired
        ? const Color(0xFFEF4444)
        : (soon ? const Color(0xFFF59E0B) : const Color(0xFF22C55E));

    final String statusText = expired
        ? 'منتهي منذ ${subscriber.daysOverdue} يوم'
        : (soon
            ? 'ينتهي خلال ${subscriber.daysRemaining} يوم'
            : 'فعال (${subscriber.daysRemaining} يوم متبقي)');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SubscriberAvatar(subscriber: subscriber, radius: 25),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subscriber.fullName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.phone_rounded, size: 14, color: Colors.white60),
                            const SizedBox(width: 4),
                            Text(
                              subscriber.phone,
                              style: const TextStyle(fontSize: 13, color: Colors.white70),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.5)),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0xFF141210),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _DateInfo(
                      label: 'تاريخ الاشتراك',
                      value: dateFmt.format(subscriber.startDate),
                      icon: Icons.play_circle_outline_rounded,
                    ),
                    Container(width: 1, height: 28, color: Colors.white12),
                    _DateInfo(
                      label: 'تاريخ النفاذ',
                      value: dateFmt.format(subscriber.expiryDate),
                      icon: Icons.event_busy_rounded,
                      valueColor: expired ? const Color(0xFFEF4444) : Colors.white,
                    ),
                    Container(width: 1, height: 28, color: Colors.white12),
                    _DateInfo(
                      label: 'الباقة',
                      value: subscriber.planName.split(' (').first,
                      icon: Icons.fitness_center_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onRenew,
                      icon: const Icon(Icons.autorenew_rounded, size: 18),
                      label: const Text('تجديد الاشتراك'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF6A00),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  if (onCall != null) ...[
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onCall,
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: const Text('اتصال'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateInfo extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _DateInfo({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: Colors.white54),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 10.5, color: Colors.white54),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Colors.white,
          ),
        ),
      ],
    );
  }
}
