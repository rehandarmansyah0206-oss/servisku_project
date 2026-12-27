import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'utils.dart';

final _navy = PdfColor.fromInt(0xFF0B2545);
final _orange = PdfColor.fromInt(0xFFFF7A1A);

pw.Widget _cell(String t, {bool bold = false, bool right = false, PdfColor? color, double size = 9}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: pw.Text(
        t,
        textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, color: color),
      ),
    );

pw.Widget _kv(String k, String v) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: 70, child: pw.Text(k, style: pw.TextStyle(color: PdfColors.grey700, fontSize: 10))),
        pw.Text(': ', style: const pw.TextStyle(fontSize: 10)),
        pw.Expanded(child: pw.Text(v.isEmpty ? '-' : v, style: const pw.TextStyle(fontSize: 10))),
      ]),
    );

pw.Widget _total(String k, String v, {bool big = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(k, style: pw.TextStyle(fontSize: big ? 11 : 9.5, fontWeight: big ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(v,
            style: pw.TextStyle(
                fontSize: big ? 13 : 9.5,
                fontWeight: big ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: big ? _orange : null)),
      ]),
    );

Future<Uint8List> buildNota(Rec s, List<Rec> items) async {
  final doc = pw.Document(title: 'Nota ${s['invoice']}', author: 'ServisKu');
  var jasa = 0, part = 0;
  for (final i in items) {
    final t = (i['qty'] as int) * (i['price'] as int);
    if (i['type'] == 'Jasa') {
      jasa += t;
    } else {
      part += t;
    }
  }
  final grand = jasa + part;

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a5,
    margin: const pw.EdgeInsets.all(28),
    build: (ctx) => [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('ServisKu', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _navy)),
          pw.Text('Nota Servis Bengkel Motor', style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ]),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('NOTA SERVIS', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _orange)),
          pw.Text('${s['invoice']}', style: const pw.TextStyle(fontSize: 10)),
          pw.Text(fmtDate(s['date']), style: const pw.TextStyle(fontSize: 10)),
        ]),
      ]),
      pw.SizedBox(height: 8),
      pw.Divider(color: _navy, thickness: 1.2),
      pw.SizedBox(height: 4),
      _kv('Pelanggan', '${s['cname']}'),
      _kv('Telepon', '${s['cphone']}'),
      _kv('Kendaraan', '${s['plate']} - ${s['brand']} ${s['model']}'),
      _kv('Status', '${s['status']}'),
      _kv('Keluhan', '${s['complaint'] ?? ''}'),
      _kv('Kerusakan', '${s['damage'] ?? ''}'),
      pw.SizedBox(height: 10),
      pw.Table(
        columnWidths: {
          0: const pw.FixedColumnWidth(22),
          1: const pw.FlexColumnWidth(3),
          2: const pw.FixedColumnWidth(52),
          3: const pw.FixedColumnWidth(24),
          4: const pw.FixedColumnWidth(58),
          5: const pw.FixedColumnWidth(62),
        },
        border: pw.TableBorder(
          horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
          bottom: pw.BorderSide(color: PdfColors.grey500, width: 0.8),
        ),
        children: [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _navy),
            children: [
              _cell('No', bold: true, color: PdfColors.white),
              _cell('Rincian', bold: true, color: PdfColors.white),
              _cell('Jenis', bold: true, color: PdfColors.white),
              _cell('Qty', bold: true, right: true, color: PdfColors.white),
              _cell('Harga', bold: true, right: true, color: PdfColors.white),
              _cell('Subtotal', bold: true, right: true, color: PdfColors.white),
            ],
          ),
          for (var i = 0; i < items.length; i++)
            pw.TableRow(children: [
              _cell('${i + 1}'),
              _cell('${items[i]['name']}'),
              _cell('${items[i]['type']}'),
              _cell('${items[i]['qty']}', right: true),
              _cell(rp(items[i]['price']), right: true),
              _cell(rp((items[i]['qty'] as int) * (items[i]['price'] as int)), right: true),
            ]),
        ],
      ),
      if (items.isEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text('Belum ada rincian biaya.', style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
        ),
      pw.SizedBox(height: 10),
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.SizedBox(
          width: 200,
          child: pw.Column(children: [
            _total('Total Jasa', rp(jasa)),
            _total('Total Sparepart', rp(part)),
            pw.Divider(color: PdfColors.grey500),
            _total('TOTAL BAYAR', rp(grand), big: true),
          ]),
        ),
      ),
      pw.SizedBox(height: 24),
      pw.Center(
        child: pw.Text(
          'Terima kasih telah mempercayakan kendaraan Anda kepada ServisKu.',
          style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700),
        ),
      ),
    ],
  ));
  return doc.save();
}

Future<Uint8List> buildLaporan(String monthLabel, Rec r) async {
  final doc = pw.Document(title: 'Laporan $monthLabel', author: 'ServisKu');
  final list = (r['services'] as List).cast<Rec>();
  final by = (r['byStatus'] as Map).cast<String, int>();

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(32),
    build: (ctx) => [
      pw.Text('ServisKu', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: _navy)),
      pw.Text('Laporan Bulanan - $monthLabel', style: pw.TextStyle(fontSize: 12, color: _orange, fontWeight: pw.FontWeight.bold)),
      pw.Divider(color: _navy, thickness: 1.2),
      pw.SizedBox(height: 6),
      _kv('Total servis', '${r['count']} transaksi'),
      _kv('Menunggu', '${by['Menunggu']}'),
      _kv('Dikerjakan', '${by['Dikerjakan']}'),
      _kv('Selesai', '${by['Selesai']}'),
      _kv('Diambil', '${by['Diambil']}'),
      _kv('Pendapatan jasa', rp(r['jasa'])),
      _kv('Pendapatan part', rp(r['part'])),
      _kv('Total pendapatan', rp(r['revenue'])),
      pw.Text('Pendapatan dihitung dari servis berstatus Selesai dan Diambil.',
          style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      pw.SizedBox(height: 14),
      pw.Table(
        columnWidths: {
          0: const pw.FixedColumnWidth(88),
          1: const pw.FixedColumnWidth(58),
          2: const pw.FlexColumnWidth(2),
          3: const pw.FixedColumnWidth(62),
          4: const pw.FixedColumnWidth(58),
          5: const pw.FixedColumnWidth(70),
        },
        border: pw.TableBorder(
          horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
          bottom: pw.BorderSide(color: PdfColors.grey500, width: 0.8),
        ),
        children: [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: _navy),
            children: [
              _cell('Nota', bold: true, color: PdfColors.white),
              _cell('Tanggal', bold: true, color: PdfColors.white),
              _cell('Pelanggan', bold: true, color: PdfColors.white),
              _cell('Plat', bold: true, color: PdfColors.white),
              _cell('Status', bold: true, color: PdfColors.white),
              _cell('Total', bold: true, right: true, color: PdfColors.white),
            ],
          ),
          for (final s in list)
            pw.TableRow(children: [
              _cell('${s['invoice']}', size: 8),
              _cell(fmtDate(s['date']), size: 8),
              _cell('${s['cname']}', size: 8),
              _cell('${s['plate']}', size: 8),
              _cell('${s['status']}', size: 8),
              _cell(rp(s['total']), right: true, size: 8),
            ]),
        ],
      ),
      if (list.isEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.all(10),
          child: pw.Text('Tidak ada data servis pada bulan ini.', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        ),
    ],
  ));
  return doc.save();
}
