import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db.dart';
import '../theme.dart';
import '../utils.dart';
import 'auth.dart';
import 'customers.dart';
import 'services.dart';
import 'vehicles.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int) onTab;
  const DashboardScreen({super.key, required this.onTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Rec? _st;
  List<Rec> _recent = [];
  List<Rec> _series = [];
  String _name = '';

  @override
  void initState() {
    super.initState();
    _load();
    DB.I.version.addListener(_load);
  }

  @override
  void dispose() {
    DB.I.version.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final st = await DB.I.stats();
    final recent = await DB.I.services(limit: 5);
    final series = await DB.I.revenueSeries(6);
    final name = await Session.name();
    if (!mounted) return;
    setState(() {
      _st = st;
      _recent = recent;
      _series = series;
      _name = name;
    });
  }

  Future<void> _logout() async {
    final ok = await confirm(context, 'Keluar dari akun?', 'Anda perlu masuk kembali untuk membuka aplikasi.', ok: 'Keluar');
    if (!ok || !mounted) return;
    await Session.clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (r) => false);
  }

  void _open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final st = _st;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _header(st),
            Padding(
              padding: const EdgeInsets.all(16),
              child: st == null
                  ? const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
                  : _content(st),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Rec? st) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [C.navy, C.navy2], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppLogo(size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Selamat datang,', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(_name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Keluar',
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('Pendapatan bulan ini', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          Text(st == null ? 'Rp 0' : rp(st['income']),
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(st == null ? '' : '${st['monthCount']} servis tercatat bulan ini',
              style: const TextStyle(color: Color(0xFFFFB074), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _stat(IconData i, Color c, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDeco(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: c.withAlpha(30), borderRadius: BorderRadius.circular(10)),
              child: Icon(i, color: c, size: 22),
            ),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.navy)),
            Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _action(IconData i, String label, VoidCallback onTap) {
    return Expanded(
      child: Container(
        decoration: cardDeco(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(color: C.orange, shape: BoxShape.circle),
                    child: Icon(i, color: Colors.white, size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: C.navy, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(Rec st) {
    final by = (st['byStatus'] as Map).cast<String, int>();
    final active = (by['Menunggu'] ?? 0) + (by['Dikerjakan'] ?? 0) + (by['Selesai'] ?? 0);
    final maxV = _series.fold<int>(1, (m, e) => (e['total'] as int) > m ? e['total'] as int : m);
    final compact = NumberFormat.compact(locale: 'id_ID');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          _stat(Icons.people_alt_rounded, const Color(0xFF2563EB), 'Pelanggan', '${st['customers']}'),
          const SizedBox(width: 12),
          _stat(Icons.two_wheeler_rounded, C.orange, 'Kendaraan', '${st['vehicles']}'),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _stat(Icons.build_rounded, const Color(0xFF16A34A), 'Servis Aktif', '$active'),
          const SizedBox(width: 12),
          _stat(Icons.receipt_long_rounded, C.navy, 'Total Servis', '${st['total']}'),
        ]),
        const SectionTitle('Aksi Cepat'),
        Row(children: [
          _action(Icons.add_task_rounded, 'Servis Baru', () => _open(const ServiceForm())),
          const SizedBox(width: 12),
          _action(Icons.person_add_alt_1_rounded, 'Pelanggan', () => _open(const CustomerForm())),
          const SizedBox(width: 12),
          _action(Icons.add_circle_outline_rounded, 'Kendaraan', () => _open(const VehicleForm())),
        ]),
        const SectionTitle('Status Servis'),
        Row(
          children: [
            for (var i = 0; i < kStatuses.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => widget.onTab(1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: cardDeco(),
                    child: Column(
                      children: [
                        Text('${by[kStatuses[i]] ?? 0}',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: statusColor(kStatuses[i]))),
                        const SizedBox(height: 2),
                        Text(kStatuses[i], style: const TextStyle(fontSize: 10.5, color: C.muted, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SectionTitle('Pendapatan 6 Bulan Terakhir'),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
          decoration: cardDeco(),
          child: SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final e in _series)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(compact.format(e['total']), style: const TextStyle(fontSize: 10, color: C.muted)),
                        const SizedBox(height: 4),
                        Container(
                          height: ((e['total'] as int) / maxV * 90).clamp(4.0, 90.0).toDouble(),
                          margin: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            color: (e['total'] as int) == 0 ? C.line : C.orange,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(e['label'], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: C.navy)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        SectionTitle(
          'Servis Terbaru',
          trailing: TextButton(onPressed: () => widget.onTab(1), child: const Text('Lihat semua')),
        ),
        if (_recent.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: EmptyState(icon: Icons.build_circle_outlined, title: 'Belum ada servis', subtitle: 'Mulai dengan menambah pelanggan, kendaraan, lalu servis baru.'),
          )
        else
          for (final s in _recent) ServiceTile(s),
      ],
    );
  }
}
