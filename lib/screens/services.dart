import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../db.dart';
import '../pdf_nota.dart';
import '../theme.dart';
import '../utils.dart';
import 'vehicles.dart';

class ServiceTile extends StatelessWidget {
  final Rec s;
  const ServiceTile(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final complaint = (s['complaint'] ?? '').toString();
    return AppCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetail(id: s['id']))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${s['invoice']}', style: const TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              StatusChip(s['status']),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: C.navy.withAlpha(18), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.two_wheeler_rounded, color: C.navy, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${s['plate']}  \u2022  ${s['brand']} ${s['model']}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy)),
                    Text('${s['cname']}', style: const TextStyle(color: C.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          if (complaint.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(complaint, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.text)),
          ],
          const Divider(height: 20, color: C.line),
          Row(
            children: [
              const Icon(Icons.event_rounded, size: 15, color: C.muted),
              const SizedBox(width: 4),
              Text(fmtDate(s['date']), style: const TextStyle(color: C.muted, fontSize: 12)),
              const Spacer(),
              Text(rp(s['total']), style: const TextStyle(fontWeight: FontWeight.w800, color: C.orange, fontSize: 15)),
            ],
          ),
        ],
      ),
    );
  }
}

// ======================= DAFTAR SERVIS =======================
class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key});

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  final _q = TextEditingController();
  int _tab = 0; // 0 = aktif, 1 = riwayat
  String? _filter;
  List<Rec> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    DB.I.version.addListener(_load);
  }

  @override
  void dispose() {
    DB.I.version.removeListener(_load);
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final statuses = _tab == 1 ? ['Diambil'] : (_filter == null ? ['Menunggu', 'Dikerjakan', 'Selesai'] : [_filter!]);
    final r = await DB.I.services(q: _q.text, statuses: statuses);
    if (!mounted) return;
    setState(() {
      _list = r;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Servis')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServiceForm())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Servis Baru'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              children: [
                SearchField(controller: _q, hint: 'Cari nota, pelanggan, plat, keluhan', onChanged: (_) => _load()),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      backgroundColor: Colors.white,
                      selectedBackgroundColor: C.navy,
                      selectedForegroundColor: Colors.white,
                    ),
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Aktif'), icon: Icon(Icons.build_rounded, size: 18)),
                      ButtonSegment(value: 1, label: Text('Riwayat'), icon: Icon(Icons.history_rounded, size: 18)),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (s) {
                      _tab = s.first;
                      _filter = null;
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          if (_tab == 0)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final f in <String?>[null, 'Menunggu', 'Dikerjakan', 'Selesai'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f ?? 'Semua'),
                        selected: _filter == f,
                        showCheckmark: false,
                        selectedColor: (f == null ? C.navy : statusColor(f)).withAlpha(40),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _filter == f ? (f == null ? C.navy : statusColor(f)) : C.muted,
                        ),
                        onSelected: (_) {
                          _filter = f;
                          _load();
                        },
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _list.isEmpty
                    ? EmptyState(
                        icon: Icons.build_circle_outlined,
                        title: _q.text.isNotEmpty ? 'Data tidak ditemukan' : (_tab == 0 ? 'Belum ada servis aktif' : 'Belum ada riwayat'),
                        subtitle: _tab == 0 && _q.text.isEmpty ? 'Tekan Servis Baru untuk mencatat servis.' : null)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                        itemCount: _list.length,
                        itemBuilder: (_, i) => ServiceTile(_list[i]),
                      ),
          ),
        ],
      ),
    );
  }
}

// ======================= FORM SERVIS =======================
class ServiceForm extends StatefulWidget {
  final int? id;
  final int? customerId;
  final int? vehicleId;
  const ServiceForm({super.key, this.id, this.customerId, this.vehicleId});

  @override
  State<ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends State<ServiceForm> {
  final _fk = GlobalKey<FormState>();
  final _complaint = TextEditingController();
  final _damage = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  List<Rec> _customers = [];
  List<Rec> _vehicles = [];
  int? _cid;
  int? _vid;
  DateTime _date = DateTime.now();
  String _status = 'Menunggu';
  List<Rec> _items = [];

  int get _total => _items.fold<int>(0, (a, e) => a + (e['qty'] as int) * (e['price'] as int));

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _complaint.dispose();
    _damage.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _customers = await DB.I.customers();
    if (widget.id != null) {
      final s = await DB.I.service(widget.id!);
      if (s != null) {
        _cid = s['customer_id'];
        _vid = s['vehicle_id'];
        _date = DateTime.tryParse(s['date']) ?? DateTime.now();
        _complaint.text = s['complaint'] ?? '';
        _damage.text = s['damage'] ?? '';
        _status = s['status'];
        _items = await DB.I.items(widget.id!);
      }
    } else {
      _cid = widget.customerId;
      _vid = widget.vehicleId;
      if (_vid != null && _cid == null) {
        final v = await DB.I.get('vehicles', _vid!);
        _cid = v?['customer_id'];
      }
    }
    if (_cid != null) _vehicles = await DB.I.vehicles(customerId: _cid);
    if (_vid != null && !_vehicles.any((v) => v['id'] == _vid)) _vid = null;
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _pickCustomer(int? v) async {
    final veh = v == null ? <Rec>[] : await DB.I.vehicles(customerId: v);
    if (!mounted) return;
    setState(() {
      _cid = v;
      _vid = null;
      _vehicles = veh;
    });
  }

  Future<void> _addVehicle() async {
    final id = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => VehicleForm(customerId: _cid)));
    if (id == null || !mounted) return;
    final veh = await DB.I.vehicles(customerId: _cid);
    final v = await DB.I.get('vehicles', id);
    if (!mounted) return;
    setState(() {
      _vehicles = veh;
      if (v != null && v['customer_id'] == _cid) _vid = id;
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _editItem([int? index]) async {
    final r = await showModalBottomSheet<Rec>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _ItemSheet(item: index == null ? null : _items[index]),
    );
    if (r == null) return;
    setState(() {
      if (index == null) {
        _items.add(r);
      } else {
        _items[index] = r;
      }
    });
  }

  Future<void> _save() async {
    if (!_fk.currentState!.validate()) return;
    if (_cid == null || _vid == null) {
      toast(context, 'Pilih pelanggan dan kendaraan terlebih dahulu');
      return;
    }
    setState(() => _saving = true);
    final s = <String, dynamic>{
      'customer_id': _cid,
      'vehicle_id': _vid,
      'date': ymd(_date),
      'complaint': _complaint.text.trim(),
      'damage': _damage.text.trim(),
      'status': _status,
    };
    await DB.I.saveService(s, _items, id: widget.id);
    if (!mounted) return;
    toast(context, widget.id == null ? 'Servis tersimpan' : 'Servis diperbarui');
    Navigator.pop(context, true);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy)),
      );

  @override
  Widget build(BuildContext context) {
    final title = widget.id == null ? 'Servis Baru' : 'Edit Servis';
    if (_loading) {
      return Scaffold(appBar: AppBar(title: Text(title)), body: const Center(child: CircularProgressIndicator()));
    }
    final jasa = _items.where((e) => e['type'] == 'Jasa').fold<int>(0, (a, e) => a + (e['qty'] as int) * (e['price'] as int));
    final part = _total - jasa;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A0B2545), blurRadius: 14, offset: Offset(0, -4))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Biaya', style: TextStyle(color: C.muted, fontSize: 12)),
                    Text(rp(_total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.navy)),
                  ],
                ),
              ),
              SizedBox(
                width: 150,
                child: PrimaryButton(label: 'Simpan', icon: Icons.check_rounded, loading: _saving, onPressed: _save),
              ),
            ],
          ),
        ),
      ),
      body: Form(
        key: _fk,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _label('Pelanggan & Kendaraan'),
            if (_customers.isEmpty)
              const AppCard(child: Text('Belum ada pelanggan. Tambahkan pelanggan di menu Pelanggan terlebih dahulu.'))
            else
              DropdownButtonFormField<int>(
                value: _cid,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Pelanggan', prefixIcon: Icon(Icons.person_outline_rounded)),
                items: [
                  for (final c in _customers)
                    DropdownMenuItem<int>(value: c['id'] as int, child: Text('${c['name']}', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: _pickCustomer,
                validator: (v) => v == null ? 'Pilih pelanggan' : null,
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _vid,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kendaraan', prefixIcon: Icon(Icons.two_wheeler_rounded)),
              items: [
                for (final v in _vehicles)
                  DropdownMenuItem<int>(
                      value: v['id'] as int, child: Text('${v['plate']} - ${v['brand']} ${v['model']}', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: _cid == null ? null : (v) => setState(() => _vid = v),
              validator: (v) => v == null ? 'Pilih kendaraan' : null,
            ),
            if (_cid != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addVehicle,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(_vehicles.isEmpty ? 'Pelanggan ini belum punya kendaraan, tambah' : 'Tambah kendaraan baru'),
                ),
              ),
            _label('Detail Servis'),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Tanggal servis', prefixIcon: Icon(Icons.event_rounded)),
                child: Text(fmtDate(ymd(_date))),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _complaint,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Keluhan pelanggan', prefixIcon: Icon(Icons.record_voice_over_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Keluhan wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _damage,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Kerusakan / hasil pemeriksaan', prefixIcon: Icon(Icons.report_problem_outlined)),
            ),
            _label('Status Servis'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in kStatuses)
                  ChoiceChip(
                    avatar: Icon(statusIcon(s), size: 16, color: statusColor(s)),
                    label: Text(s),
                    selected: _status == s,
                    showCheckmark: false,
                    selectedColor: statusColor(s).withAlpha(40),
                    labelStyle: TextStyle(fontWeight: FontWeight.w700, color: _status == s ? statusColor(s) : C.muted),
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
            SectionTitle(
              'Rincian Biaya',
              trailing: TextButton.icon(
                onPressed: () => _editItem(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah'),
              ),
            ),
            if (_items.isEmpty)
              const AppCard(child: Text('Belum ada biaya. Tambahkan jasa atau sparepart.', style: TextStyle(color: C.muted)))
            else
              for (var i = 0; i < _items.length; i++)
                AppCard(
                  onTap: () => _editItem(i),
                  padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (_items[i]['type'] == 'Jasa' ? C.navy : C.orange).withAlpha(25),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_items[i]['type'] == 'Jasa' ? Icons.build_rounded : Icons.settings_rounded,
                            size: 20, color: _items[i]['type'] == 'Jasa' ? C.navy : C.orange),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_items[i]['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${_items[i]['type']}  \u2022  ${_items[i]['qty']} x ${rp(_items[i]['price'])}',
                                style: const TextStyle(color: C.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(rp((_items[i]['qty'] as int) * (_items[i]['price'] as int)),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy)),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20, color: Colors.red),
                        onPressed: () => setState(() => _items.removeAt(i)),
                      ),
                    ],
                  ),
                ),
            if (_items.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: C.navy.withAlpha(14), borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: [
                    _sumRow('Total jasa', rp(jasa)),
                    _sumRow('Total sparepart', rp(part)),
                    const Divider(color: C.line),
                    _sumRow('Total biaya', rp(_total), bold: true),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sumRow(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: bold ? C.orange : C.navy, fontSize: bold ? 17 : 14)),
          ],
        ),
      );
}

class _ItemSheet extends StatefulWidget {
  final Rec? item;
  const _ItemSheet({this.item});

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  final _fk = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?['name'] ?? '');
  late final _qty = TextEditingController(text: '${widget.item?['qty'] ?? 1}');
  late final _price = TextEditingController(text: widget.item == null ? '' : '${widget.item!['price']}');
  late String _type = widget.item?['type'] ?? 'Jasa';

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sub = toInt(_qty.text) * toInt(_price.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _fk,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 14),
              Text(widget.item == null ? 'Tambah Biaya' : 'Edit Biaya',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.navy)),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(selectedBackgroundColor: C.navy, selectedForegroundColor: Colors.white),
                segments: const [
                  ButtonSegment(value: 'Jasa', label: Text('Jasa'), icon: Icon(Icons.build_rounded, size: 18)),
                  ButtonSegment(value: 'Sparepart', label: Text('Sparepart'), icon: Icon(Icons.settings_rounded, size: 18)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: _type == 'Jasa' ? 'Nama jasa (mis. Ganti oli)' : 'Nama sparepart (mis. Kampas rem)'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _qty,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Jumlah'),
                      validator: (v) => toInt(v ?? '') < 1 ? 'Min. 1' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Harga satuan', prefixText: 'Rp '),
                      validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal', style: TextStyle(color: C.muted)),
                  Text(rp(sub), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: C.orange)),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Simpan Item',
                icon: Icons.check_rounded,
                onPressed: () {
                  if (!_fk.currentState!.validate()) return;
                  Navigator.pop<Rec>(context, {
                    'name': _name.text.trim(),
                    'type': _type,
                    'qty': toInt(_qty.text),
                    'price': toInt(_price.text),
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= DETAIL SERVIS =======================
class ServiceDetail extends StatefulWidget {
  final int id;
  const ServiceDetail({super.key, required this.id});

  @override
  State<ServiceDetail> createState() => _ServiceDetailState();
}

class _ServiceDetailState extends State<ServiceDetail> {
  Rec? _s;
  List<Rec> _items = [];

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
    final s = await DB.I.service(widget.id);
    if (s == null) return;
    final it = await DB.I.items(widget.id);
    if (!mounted) return;
    setState(() {
      _s = s;
      _items = it;
    });
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus servis?', 'Data servis ${_s!['invoice']} akan dihapus permanen.');
    if (!ok || !mounted) return;
    DB.I.version.removeListener(_load);
    await DB.I.delete('services', widget.id);
    if (!mounted) return;
    toast(context, 'Servis dihapus');
    Navigator.pop(context);
  }

  Future<void> _print() async {
    try {
      final bytes = await buildNota(_s!, _items);
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: 'Nota-${_s!['invoice']}.pdf');
    } catch (e) {
      if (mounted) toast(context, 'Gagal membuat nota: $e');
    }
  }

  Future<void> _share() async {
    try {
      final bytes = await buildNota(_s!, _items);
      await Printing.sharePdf(bytes: bytes, filename: 'Nota-${_s!['invoice']}.pdf');
    } catch (e) {
      if (mounted) toast(context, 'Gagal membagikan nota: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) {
      return Scaffold(appBar: AppBar(title: const Text('Detail Servis')), body: const Center(child: CircularProgressIndicator()));
    }
    final total = _items.fold<int>(0, (a, e) => a + (e['qty'] as int) * (e['price'] as int));
    final jasa = _items.where((e) => e['type'] == 'Jasa').fold<int>(0, (a, e) => a + (e['qty'] as int) * (e['price'] as int));

    return Scaffold(
      appBar: AppBar(
        title: Text('${s['invoice']}', style: const TextStyle(fontSize: 17)),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceForm(id: widget.id))),
          ),
          IconButton(tooltip: 'Hapus', icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A0B2545), blurRadius: 14, offset: Offset(0, -4))],
          ),
          child: Row(
            children: [
              Expanded(child: PrimaryButton(label: 'Bagikan', icon: Icons.share_rounded, outlined: true, onPressed: _share)),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: PrimaryButton(label: 'Cetak Nota PDF', icon: Icons.picture_as_pdf_rounded, onPressed: _print)),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [C.navy, C.navy2], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(fmtDate(s['date']), style: const TextStyle(color: Colors.white70))),
                    StatusChip(s['status']),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Total Biaya', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text(rp(total), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SectionTitle('Ubah Status'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final st in kStatuses)
                ChoiceChip(
                  avatar: Icon(statusIcon(st), size: 16, color: statusColor(st)),
                  label: Text(st),
                  selected: s['status'] == st,
                  showCheckmark: false,
                  selectedColor: statusColor(st).withAlpha(40),
                  labelStyle: TextStyle(fontWeight: FontWeight.w700, color: s['status'] == st ? statusColor(st) : C.muted),
                  onSelected: (_) async {
                    await DB.I.setStatus(widget.id, st);
                    if (mounted) toast(context, 'Status diubah menjadi $st');
                  },
                ),
            ],
          ),
          const SectionTitle('Pelanggan & Kendaraan'),
          AppCard(
            child: Column(
              children: [
                InfoRow(Icons.person_rounded, 'Pelanggan', s['cname']),
                InfoRow(Icons.phone_rounded, 'Telepon', s['cphone']),
                InfoRow(Icons.pin_rounded, 'Plat', s['plate']),
                InfoRow(Icons.two_wheeler_rounded, 'Motor', '${s['brand']} ${s['model']}'),
              ],
            ),
          ),
          const SectionTitle('Keluhan & Kerusakan'),
          AppCard(
            child: Column(
              children: [
                InfoRow(Icons.record_voice_over_rounded, 'Keluhan', s['complaint'] ?? ''),
                InfoRow(Icons.report_problem_rounded, 'Kerusakan', s['damage'] ?? ''),
              ],
            ),
          ),
          const SectionTitle('Rincian Biaya'),
          AppCard(
            child: Column(
              children: [
                if (_items.isEmpty)
                  const Padding(padding: EdgeInsets.all(6), child: Text('Belum ada rincian biaya.', style: TextStyle(color: C.muted))),
                for (final e in _items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(e['type'] == 'Jasa' ? Icons.build_rounded : Icons.settings_rounded,
                            size: 18, color: e['type'] == 'Jasa' ? C.navy : C.orange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${e['type']}  \u2022  ${e['qty']} x ${rp(e['price'])}', style: const TextStyle(color: C.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text(rp((e['qty'] as int) * (e['price'] as int)), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                const Divider(color: C.line),
                _row('Total jasa', rp(jasa)),
                _row('Total sparepart', rp(total - jasa)),
                _row('Total biaya', rp(total), bold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(k, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: bold ? C.orange : C.navy, fontSize: bold ? 17 : 14)),
          ],
        ),
      );
}
