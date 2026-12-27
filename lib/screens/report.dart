import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../db.dart';
import '../pdf_nota.dart';
import '../theme.dart';
import '../utils.dart';
import 'services.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late DateTime _m = DateTime(DateTime.now().year, DateTime.now().month);
  Rec? _r;

  String get _ym => DateFormat('yyyy-MM').format(_m);
  String get _label => DateFormat('MMMM yyyy', 'id_ID').format(_m);
  bool get _isCurrent => _m.year == DateTime.now().year && _m.month == DateTime.now().month;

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
    final r = await DB.I.report(_ym);
    if (!mounted) return;
    setState(() => _r = r);
  }

  void _shift(int d) {
    setState(() {
      _m = DateTime(_m.year, _m.month + d);
      _r = null;
    });
    _load();
  }

  Future<void> _pdf() async {
    final r = _r;
    if (r == null) return;
    try {
      final bytes = await buildLaporan(_label, r);
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: 'Laporan-$_ym.pdf');
    } catch (e) {
      if (mounted) toast(context, 'Gagal membuat laporan: $e');
    }
  }

  Widget _box(String label, String value, Color c, IconData i) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(i, color: c, size: 22),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.navy)),
              ),
              Text(label, style: const TextStyle(color: C.muted, fontSize: 12)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final r = _r;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Bulanan'),
        actions: [
          IconButton(tooltip: 'Cetak PDF', icon: const Icon(Icons.picture_as_pdf_rounded), onPressed: r == null ? null : _pdf),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: cardDeco(),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.chevron_left_rounded, size: 30), onPressed: () => _shift(-1)),
                Expanded(
                  child: Text(_label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: C.navy)),
                ),
                IconButton(icon: const Icon(Icons.chevron_right_rounded, size: 30), onPressed: _isCurrent ? null : () => _shift(1)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (r == null)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [C.navy, C.navy2], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Pendapatan', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(rp(r['revenue']), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Dihitung dari servis berstatus Selesai dan Diambil',
                      style: TextStyle(color: Color(0xFFFFB074), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              _box('Total Servis', '${r['count']}', C.navy, Icons.receipt_long_rounded),
              const SizedBox(width: 12),
              _box('Pendapatan Jasa', rp(r['jasa']), const Color(0xFF2563EB), Icons.build_rounded),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _box('Pendapatan Sparepart', rp(r['part']), C.orange, Icons.settings_rounded),
              const SizedBox(width: 12),
              _box('Rata-rata / Servis', rp((r['count'] as int) == 0 ? 0 : (r['revenue'] as int) ~/ (r['count'] as int)), const Color(0xFF16A34A),
                  Icons.trending_up_rounded),
            ]),
            const SectionTitle('Rincian Status'),
            AppCard(
              child: Column(
                children: [
                  for (final s in kStatuses)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SizedBox(width: 86, child: Text(s, style: const TextStyle(fontWeight: FontWeight.w600))),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: (r['count'] as int) == 0 ? 0 : (r['byStatus'][s] as int) / (r['count'] as int),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(8),
                              color: statusColor(s),
                              backgroundColor: statusColor(s).withAlpha(30),
                            ),
                          ),
                          SizedBox(
                            width: 34,
                            child: Text('${r['byStatus'][s]}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            SectionTitle('Daftar Servis (${r['count']})'),
            if ((r['services'] as List).isEmpty)
              const EmptyState(icon: Icons.insert_chart_outlined_rounded, title: 'Tidak ada servis', subtitle: 'Belum ada transaksi pada bulan ini.')
            else
              for (final s in (r['services'] as List).cast<Rec>()) ServiceTile(s),
          ],
        ],
      ),
    );
  }
}
