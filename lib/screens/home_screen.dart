import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/subscriber.dart';
import '../services/database_service.dart';
import '../widgets/subscriber_card.dart';
import 'add_edit_subscriber_screen.dart';
import 'expired_alerts_screen.dart';
import 'subscriber_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  List<Subscriber> _allSubscribers = [];
  String _searchQuery = '';
  String _filterType = 'all'; // all, active, expired
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubscribers();
  }

  Future<void> _loadSubscribers() async {
    setState(() => _isLoading = true);
    final subs = await DatabaseService.instance.getAllSubscribers();
    if (mounted) {
      setState(() {
        _allSubscribers = subs;
        _isLoading = false;
      });
    }
  }

  List<Subscriber> get _expiredSubscribers =>
      _allSubscribers.where((s) => s.isExpired).toList();

  List<Subscriber> get _filteredSubscribers {
    return _allSubscribers.where((sub) {
      final matchesQuery = _searchQuery.trim().isEmpty ||
          sub.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          sub.phone.contains(_searchQuery.trim()) ||
          sub.planName.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesQuery) return false;

      if (_filterType == 'active') return !sub.isExpired;
      if (_filterType == 'expired') return sub.isExpired;
      return true;
    }).toList();
  }

  Future<void> _renewSubscriber(Subscriber sub) async {
    await DatabaseService.instance.renewSubscriber(
      sub,
      durationDays: 30,
      planName: 'اشتراك شهري (30 يوم)',
      price: sub.price > 0 ? sub.price : 50000,
    );
    await _loadSubscribers();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تجديد اشتراك ${sub.fullName} لمدة 30 يوماً')),
      );
    }
  }

  Future<void> _exportBackup() async {
    try {
      final jsonStr = await DatabaseService.instance.exportToJson();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/o2_gym_backup.json');
      await file.writeAsString(jsonStr, flush: true);
      await Share.shareXFiles([XFile(file.path)], text: 'نسخة احتياطية لمشتركي O2-GYM');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تصدير النسخة الاحتياطية: $e')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;

      final content = await File(result.files.single.path!).readAsString();
      final count = await DatabaseService.instance.importFromJson(content);
      await _loadSubscribers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم استيراد $count مشترك بنجاح')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر استيراد الملف: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final expiredCount = _expiredSubscribers.length;
    final activeCount = _allSubscribers.length - expiredCount;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'O2-GYM',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.8),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'تحديث',
            onPressed: _loadSubscribers,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'export') _exportBackup();
              if (value == 'import') _importBackup();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.upload_file_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('تصدير نسخة احتياطية (JSON)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.download_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('استيراد نسخة احتياطية'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6A00)))
          : (_currentIndex == 0
              ? _buildSubscribersTab(activeCount: activeCount, expiredCount: expiredCount)
              : ExpiredAlertsScreen(
                  expiredSubscribers: _expiredSubscribers,
                  onDataChanged: _loadSubscribers,
                )),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final added = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const AddEditSubscriberScreen()),
          );
          if (added == true) {
            await _loadSubscribers();
          }
        },
        backgroundColor: const Color(0xFFFF6A00),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('إضافة مشترك', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: const Color(0xFF1A1714),
        indicatorColor: const Color(0xFFFF6A00).withOpacity(0.22),
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded, color: Color(0xFFFF6A00)),
            label: 'المشتركون',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: expiredCount > 0,
              label: Text('$expiredCount'),
              backgroundColor: const Color(0xFFEF4444),
              child: const Icon(Icons.notifications_none_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: expiredCount > 0,
              label: Text('$expiredCount'),
              backgroundColor: const Color(0xFFEF4444),
              child: const Icon(Icons.notifications_active_rounded, color: Color(0xFFFF6A00)),
            ),
            label: 'تنبيهات الانتهاء',
          ),
        ],
      ),
    );
  }

  Widget _buildSubscribersTab({required int activeCount, required int expiredCount}) {
    final list = _filteredSubscribers;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: _StatBox(
                  title: 'إجمالي المشتركين',
                  value: '${_allSubscribers.length}',
                  color: const Color(0xFFFF6A00),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(
                  title: 'اشتراكات فعالة',
                  value: '$activeCount',
                  color: const Color(0xFF22C55E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(
                  title: 'منتهية',
                  value: '$expiredCount',
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: const InputDecoration(
              hintText: 'ابحث باسم المشترك أو رقم الهاتف...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              _FilterChipItem(
                label: 'الكل (${_allSubscribers.length})',
                selected: _filterType == 'all',
                onTap: () => setState(() => _filterType = 'all'),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'الفعالة ($activeCount)',
                selected: _filterType == 'active',
                onTap: () => setState(() => _filterType = 'active'),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'المنتهية ($expiredCount)',
                selected: _filterType == 'expired',
                onTap: () => setState(() => _filterType = 'expired'),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد نتائج مطابقة',
                    style: TextStyle(color: Colors.white60, fontSize: 15),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 84),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final sub = list[index];
                    return SubscriberCard(
                      subscriber: sub,
                      onTap: () async {
                        final changed = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => SubscriberDetailScreen(subscriber: sub),
                          ),
                        );
                        if (changed == true) await _loadSubscribers();
                      },
                      onRenew: () => _renewSubscriber(sub),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatBox({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: const Color(0xFFFF6A00),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white70,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
