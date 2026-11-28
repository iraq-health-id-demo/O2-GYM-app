import 'dart:io';
import 'package:flutter/material.dart';
import '../models/subscriber.dart';

class SubscriberAvatar extends StatelessWidget {
  final Subscriber subscriber;
  final double radius;

  const SubscriberAvatar({
    super.key,
    required this.subscriber,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final path = subscriber.photoPath;
    final hasValidFile = path != null && path.isNotEmpty && File(path).existsSync();

    if (hasValidFile) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFFF6A00).withOpacity(0.2),
        backgroundImage: FileImage(File(path)),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFFF6A00).withOpacity(0.16),
      child: Text(
        subscriber.fullName.isNotEmpty ? subscriber.fullName.characters.first : 'O',
        style: TextStyle(
          color: const Color(0xFFFF6A00),
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.82,
        ),
      ),
    );
  }
}
