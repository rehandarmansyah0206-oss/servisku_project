import 'package:flutter/material.dart';

import '../db.dart';
import '../theme.dart';
import '../utils.dart';
import 'services.dart';
import 'vehicles.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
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
    final r = await DB.I.customers(_q.text.trim());
    if (!mounted) return;
    setState(() {
      _list = r;
      _loading = false;
    });
  }

  Future<void> _delete(Rec c) async {
    final ok = await confirm(context, 'Hapus pelanggan?',
        '${c['name']} beserta seluruh kendaraan dan riwayat servisnya akan dihapus permanen.');
    if (!ok) return;
    await DB.I.delete('customers', c['id']);
    if (mounted) toast(context, 'Pelanggan dihapus');
  }

  void _open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pelanggan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const CustomerForm()),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Pelanggan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: SearchField(controller: _q, hint: 'Cari nama, telepon, alamat', onChanged: (_) => _load()),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _list.isEmpty
                    ? EmptyState(
                        icon: Icons.people_outline_rounded,
                        title: _q.text.isEmpty ? 'Belum ada pelanggan' : 'Data tidak ditemukan',
                        subtitle: _q.text.isEmpty ? 'Tekan tombol Pelanggan untuk menambah data.' : null)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                        itemCount: _list.length,
                        itemBuilder: (_, i) {
                          final c = _list[i];
                          return AppCard(
                            onTap: () => _open(CustomerDetail(id: c['id'])),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: C.navy,
                                  child: Text((c['name'] as String).substring(0, 1).toUpperCase(),
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c['name'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: C.text)),
                                      const SizedBox(height: 2),
                                      Text(c['phone'], style: const TextStyle(color: C.muted)),
                                      const SizedBox(height: 2),
                                      Text('${c['vcount']} kendaraan',
                                          style: const TextStyle(color: C.orange, fontSize: 12, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (v) => v == 'edit' ? _open(CustomerForm(data: c)) : _delete(c),
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(value: 'del', child: Text('Hapus', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class CustomerForm extends StatefulWidget {
  final Rec? data;
  const CustomerForm({super.key, this.data});

  @override
  State<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<CustomerForm> {
  final _fk = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.data?['name'] ?? '');
  late final _phone = TextEditingController(text: widget.data?['phone'] ?? '');
  late final _addr = TextEditingController(text: widget.data?['address'] ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _addr.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_fk.currentState!.validate()) return;
    setState(() => _saving = true);
    final v = {'name': _name.text.trim(), 'phone': _phone.text.trim(), 'address': _addr.text.trim()};
    int id;
    if (widget.data == null) {
      id = await DB.I.insert('customers', v);
    } else {
      id = widget.data!['id'];
      await DB.I.update('customers', id, v);
    }
    if (!mounted) return;
    toast(context, widget.data == null ? 'Pelanggan ditambahkan' : 'Data pelanggan diperbarui');
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.data == null ? 'Tambah Pelanggan' : 'Edit Pelanggan')),
      body: Form(
        key: _fk,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama pelanggan', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. telepon / WhatsApp', prefixIcon: Icon(Icons.phone_outlined)),
              validator: (v) => (v == null || v.trim().length < 6) ? 'No. telepon tidak valid' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _addr,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Alamat (opsional)', prefixIcon: Icon(Icons.location_on_outlined)),
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Simpan', icon: Icons.check_rounded, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

class CustomerDetail extends StatefulWidget {
  final int id;
  const CustomerDetail({super.key, required this.id});

  @override
  State<CustomerDetail> createState() => _CustomerDetailState();
}

class _CustomerDetailState extends State<CustomerDetail> {
  Rec? _c;
  List<Rec> _veh = [];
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
    final c = await DB.I.get('customers', widget.id);
    if (c == null) return;
    final v = await DB.I.vehicles(customerId: widget.id);
    final s = await DB.I.services(customerId: widget.id);
    if (!mounted) return;
    setState(() {
      _c = c;
      _veh = v;
      _svc = s;
    });
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Hapus pelanggan?', 'Semua kendaraan dan riwayat servis pelanggan ini ikut terhapus.');
    if (!ok || !mounted) return;
    DB.I.version.removeListener(_load);
    await DB.I.delete('customers', widget.id);
    if (!mounted) return;
    toast(context, 'Pelanggan dihapus');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pelanggan'),
        actions: c == null
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerForm(data: c))),
                ),
                IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
              ],
      ),
      body: c == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      InfoRow(Icons.person_rounded, 'Nama', c['name']),
                      InfoRow(Icons.phone_rounded, 'Telepon', c['phone']),
                      InfoRow(Icons.location_on_rounded, 'Alamat', c['address'] ?? ''),
                    ],
                  ),
                ),
                SectionTitle(
                  'Kendaraan (${_veh.length})',
                  trailing: TextButton.icon(
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => VehicleForm(customerId: widget.id))),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ),
                if (_veh.isEmpty)
                  const Padding(padding: EdgeInsets.all(8), child: Text('Belum ada kendaraan.', style: TextStyle(color: C.muted)))
                else
                  for (final v in _veh) VehicleTile(v, showOwner: false),
                SectionTitle(
                  'Riwayat Servis (${_svc.length})',
                  trailing: TextButton.icon(
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => ServiceForm(customerId: widget.id))),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Servis'),
                  ),
                ),
                if (_svc.isEmpty)
                  const Padding(padding: EdgeInsets.all(8), child: Text('Belum ada servis.', style: TextStyle(color: C.muted)))
                else
                  for (final s in _svc) ServiceTile(s),
              ],
            ),
    );
  }
}
