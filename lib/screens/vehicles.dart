import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../theme.dart';
import '../utils.dart';
import 'customers.dart';
import 'services.dart';

class VehicleTile extends StatelessWidget {
  final Rec v;
  final bool showOwner;
  final VoidCallback? onMenuEdit;
  final VoidCallback? onMenuDelete;
  const VehicleTile(this.v, {super.key, this.showOwner = true, this.onMenuEdit, this.onMenuDelete});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VehicleDetail(id: v['id']))),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: C.navy.withAlpha(18), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.two_wheeler_rounded, color: C.navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v['plate'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: C.navy)),
                Text('${v['brand']} ${v['model']}${(v['year'] ?? '').toString().isEmpty ? '' : ' (${v['year']})'}',
                    style: const TextStyle(color: C.text)),
                if (showOwner && v['cname'] != null)
                  Text('Pemilik: ${v['cname']}', style: const TextStyle(color: C.muted, fontSize: 12)),
              ],
            ),
          ),
          if (onMenuEdit != null)
            PopupMenuButton<String>(
              onSelected: (s) => s == 'edit' ? onMenuEdit!() : onMenuDelete?.call(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'del', child: Text('Hapus', style: TextStyle(color: Colors.red))),
              ],
            )
          else
            const Icon(Icons.chevron_right_rounded, color: C.muted),
        ],
      ),
    );
  }
}

class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final _q = TextEditingController();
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
    final r = await DB.I.vehicles(q: _q.text.trim());
    if (!mounted) return;
    setState(() {
      _list = r;
      _loading = false;
    });
  }

  Future<void> _delete(Rec v) async {
    final ok = await confirm(context, 'Hapus kendaraan?', '${v['plate']} beserta riwayat servisnya akan dihapus permanen.');
    if (!ok) return;
    await DB.I.delete('vehicles', v['id']);
    if (mounted) toast(context, 'Kendaraan dihapus');
  }

  void _open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kendaraan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const VehicleForm()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Kendaraan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: SearchField(controller: _q, hint: 'Cari plat, merek, model, pemilik', onChanged: (_) => _load()),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _list.isEmpty
                    ? EmptyState(
                        icon: Icons.two_wheeler_outlined,
                        title: _q.text.isEmpty ? 'Belum ada kendaraan' : 'Data tidak ditemukan',
                        subtitle: _q.text.isEmpty ? 'Tekan tombol Kendaraan untuk menambah data.' : null)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                        itemCount: _list.length,
                        itemBuilder: (_, i) {
                          final v = _list[i];
                          return VehicleTile(v, onMenuEdit: () => _open(VehicleForm(data: v)), onMenuDelete: () => _delete(v));
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class VehicleForm extends StatefulWidget {
  final Rec? data;
  final int? customerId;
  const VehicleForm({super.key, this.data, this.customerId});

  @override
  State<VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<VehicleForm> {
  final _fk = GlobalKey<FormState>();
  late final _plate = TextEditingController(text: widget.data?['plate'] ?? '');
  late final _brand = TextEditingController(text: widget.data?['brand'] ?? '');
  late final _model = TextEditingController(text: widget.data?['model'] ?? '');
  late final _year = TextEditingController(text: widget.data?['year'] ?? '');
  late final _color = TextEditingController(text: widget.data?['color'] ?? '');
  List<Rec> _customers = [];
  int? _cid;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _cid = widget.data?['customer_id'] ?? widget.customerId;
    _loadCustomers();
  }

  @override
  void dispose() {
    _plate.dispose();
    _brand.dispose();
    _model.dispose();
    _year.dispose();
    _color.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers({int? select}) async {
    final c = await DB.I.customers();
    if (!mounted) return;
    setState(() {
      _customers = c;
      if (select != null) _cid = select;
    });
  }

  Future<void> _addCustomer() async {
    final id = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const CustomerForm()));
    if (id != null) await _loadCustomers(select: id);
  }

  Future<void> _save() async {
    if (!_fk.currentState!.validate()) return;
    setState(() => _saving = true);
    final v = {
      'customer_id': _cid,
      'plate': _plate.text.trim().toUpperCase(),
      'brand': _brand.text.trim(),
      'model': _model.text.trim(),
      'year': _year.text.trim(),
      'color': _color.text.trim(),
    };
    int id;
    if (widget.data == null) {
      id = await DB.I.insert('vehicles', v);
    } else {
      id = widget.data!['id'];
      await DB.I.update('vehicles', id, v);
    }
    if (!mounted) return;
    toast(context, widget.data == null ? 'Kendaraan ditambahkan' : 'Data kendaraan diperbarui');
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.data == null ? 'Tambah Kendaraan' : 'Edit Kendaraan')),
      body: Form(
        key: _fk,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_customers.isEmpty)
              AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: C.orange),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Belum ada pelanggan. Tambahkan pelanggan terlebih dahulu.')),
                    TextButton(onPressed: _addCustomer, child: const Text('Tambah')),
                  ],
                ),
              )
            else
              DropdownButtonFormField<int>(
                value: _cid,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Pemilik', prefixIcon: Icon(Icons.person_outline_rounded)),
                items: [
                  for (final c in _customers)
                    DropdownMenuItem<int>(value: c['id'] as int, child: Text('${c['name']}', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _cid = v),
                validator: (v) => v == null ? 'Pilih pemilik kendaraan' : null,
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _plate,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Plat nomor', hintText: 'BH 1234 AB', prefixIcon: Icon(Icons.pin_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Plat nomor wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _brand,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Merek', hintText: 'Honda'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _model,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Model', hintText: 'Vario 125'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _year,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                    decoration: const InputDecoration(labelText: 'Tahun'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _color,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Warna'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Simpan', icon: Icons.check_rounded, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

class VehicleDetail extends StatefulWidget {
  final int id;
  const VehicleDetail({super.key, required this.id});

  @override
  State<VehicleDetail> createState() => _VehicleDetailState();
}

class _VehicleDetailState extends State<VehicleDetail> {
  Rec? _v;
  String _owner = '';
  List<Rec> _svc = [];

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
    final v = await DB.I.get('vehicles', widget.id);
    if (v == null) return;
    final c = await DB.I.get('customers', v['customer_id']);
    final s = await DB.I.services(vehicleId: widget.id);
    if (!mounted) return;
    setState(() {
      _v = v;
      _owner = c?['name'] ?? '';
      _svc = s;
    });
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus kendaraan?', 'Riwayat servis kendaraan ini ikut terhapus.');
    if (!ok || !mounted) return;
    DB.I.version.removeListener(_load);
    await DB.I.delete('vehicles', widget.id);
    if (!mounted) return;
    toast(context, 'Kendaraan dihapus');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final v = _v;
    final total = _svc.fold<int>(0, (a, s) => a + (s['total'] as int));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kendaraan'),
        actions: v == null
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VehicleForm(data: v))),
                ),
                IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
              ],
      ),
      body: v == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      InfoRow(Icons.pin_rounded, 'Plat', v['plate']),
                      InfoRow(Icons.two_wheeler_rounded, 'Motor', '${v['brand']} ${v['model']}'),
                      InfoRow(Icons.calendar_today_rounded, 'Tahun', v['year'] ?? ''),
                      InfoRow(Icons.palette_rounded, 'Warna', v['color'] ?? ''),
                      InfoRow(Icons.person_rounded, 'Pemilik', _owner),
                    ],
                  ),
                ),
                PrimaryButton(
                  label: 'Buat Servis Baru',
                  icon: Icons.add_task_rounded,
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => ServiceForm(customerId: v['customer_id'], vehicleId: widget.id))),
                ),
                SectionTitle('Riwayat Servis (${_svc.length})',
                    trailing: Text(rp(total), style: const TextStyle(fontWeight: FontWeight.w800, color: C.orange))),
                if (_svc.isEmpty)
                  const Padding(padding: EdgeInsets.all(8), child: Text('Belum ada riwayat servis.', style: TextStyle(color: C.muted)))
                else
                  for (final s in _svc) ServiceTile(s),
              ],
            ),
    );
  }
}
