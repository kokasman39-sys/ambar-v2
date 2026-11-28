import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../database/db_helper.dart';

/// 1. كامېرا تاياقچە كود سىكاننېر بېتى
class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تاياقچە كود سىكاننېرلاش'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (_handled) return;
              final code = capture.barcodes.firstOrNull?.rawValue;
              if (code != null && code.trim().isNotEmpty) {
                _handled = true;
                Navigator.pop(context, code.trim());
              }
            },
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.tealAccent, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const Positioned(
            bottom: 32,
            left: 20,
            right: 20,
            child: Center(
              child: Card(
                color: Colors.black87,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(
                    'تاۋارنىڭ تاياقچە كودىنى رامكا ئىچىگە توغرىلاڭ',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2. پاتۇرا كۆرۈش ۋە بېسىپ چىقىرىش بېتى
class InvoicePreviewPage extends StatefulWidget {
  final MovementRecord movement;
  final String warehouseName;

  const InvoicePreviewPage({
    super.key,
    required this.movement,
    required this.warehouseName,
  });

  @override
  State<InvoicePreviewPage> createState() => _InvoicePreviewPageState();
}

class _InvoicePreviewPageState extends State<InvoicePreviewPage> {
  final GlobalKey _invoiceKey = GlobalKey();
  bool _busy = false;

  Future<pw.Document?> _buildPdfDoc() async {
    final boundary = _invoiceKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final doc = pw.Document();
    final pdfImage = pw.MemoryImage(byteData.buffer.asUint8List());
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.Center(child: pw.Image(pdfImage, fit: pw.BoxFit.contain)),
      ),
    );
    return doc;
  }

  Future<void> _printInvoice() async {
    setState(() => _busy = true);
    try {
      final doc = await _buildPdfDoc();
      if (doc != null) {
        await Printing.layoutPdf(
          onLayout: (_) async => doc.save(),
          name: 'patura_${widget.movement.id}',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _busy = true);
    try {
      final doc = await _buildPdfDoc();
      if (doc != null) {
        await Printing.sharePdf(
          bytes: await doc.save(),
          filename: 'patura_${widget.movement.id}.pdf',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.movement;
    final typeTitle = m.type == 'IN'
        ? 'ئامبارغا مال كىرىش پاتۇراسى'
        : m.type == 'OUT'
            ? 'ئامباردىن مال چىقىش پاتۇراسى'
            : 'ئەسلى مال تاپشۇرۇش پاتۇراسى';

    return Scaffold(
      appBar: AppBar(title: const Text('پاتۇرا بېسىپ چىقىرىش')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: RepaintBoundary(
                key: _invoiceKey,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black87, width: 1.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.warehouseName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        typeTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.teal),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'پاتۇرا نومۇرى: #${m.id}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      const Divider(thickness: 1.5, height: 24),
                      _InvoiceRow('تاۋار نامى:', m.productName),
                      _InvoiceRow('سانى (مىقدارى):', '${m.quantity} ${m.unit}'),
                      _InvoiceRow('تاپشۇرۇپ بەرگۈچى:', m.giver),
                      _InvoiceRow('تاپشۇرۇپ ئالغۇچى:', m.receiver),
                      _InvoiceRow('ئامباردىكى ھازىرقى قالدۇق:', '${m.balanceAfter} ${m.unit}'),
                      if (m.note != null && m.note!.isNotEmpty)
                        _InvoiceRow('ئىزاھات:', m.note!),
                      const Divider(height: 24),
                      Text(
                        m.summarySentence,
                        style: const TextStyle(fontSize: 12, color: Colors.black87, height: 1.5),
                      ),
                      const SizedBox(height: 28),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('تاپشۇرۇپ بەرگۈچى ئىمزاسى: _________', style: TextStyle(fontSize: 12)),
                          Text('تاپشۇرۇپ ئالغۇچى ئىمزاسى: _________', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _sharePdf,
                    icon: const Icon(Icons.share),
                    label: const Text('PDF ھەمبەھىرلەش'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _printInvoice,
                    icon: const Icon(Icons.print),
                    label: Text(_busy ? 'تەييارلىنىۋاتىدۇ...' : 'بېسىپ چىقىرىش'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  final String label;
  final String value;
  const _InvoiceRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}

/// 3. ئامباردىكى بارلىق ئۆزگىرىشلەر ستاتىستىكىسى بېتى
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  String _period = 'all'; // 'all', 'today', 'week', 'month'
  List<MovementRecord> _allMovements = [];
  List<ProductRecord> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final movs = await DatabaseHelper.instance.getMovements();
    final prods = await DatabaseHelper.instance.getAllProducts();
    if (mounted) {
      setState(() {
        _allMovements = movs;
        _products = prods;
        _loading = false;
      });
    }
  }

  List<MovementRecord> get _filtered {
    if (_period == 'all') return _allMovements;
    final now = DateTime.now();
    final fmt = DateFormat('yyyy-MM-dd HH:mm');
    return _allMovements.where((m) {
      DateTime? dt;
      try {
        dt = fmt.parse(m.eventTime);
      } catch (_) {
        dt = DateTime.tryParse(m.eventTime);
      }
      if (dt == null) return true;
      if (_period == 'today') {
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      } else if (_period == 'week') {
        return now.difference(dt).inDays <= 7;
      } else {
        return dt.year == now.year && dt.month == now.month;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    int sumIn = 0, sumOut = 0, sumInit = 0;
    final Map<String, int> personIn = {};
    final Map<String, int> personOut = {};

    for (final m in list) {
      if (m.type == 'IN') {
        sumIn += m.quantity;
        personIn[m.giver] = (personIn[m.giver] ?? 0) + m.quantity;
      } else if (m.type == 'OUT') {
        sumOut += m.quantity;
        personOut[m.receiver] = (personOut[m.receiver] ?? 0) + m.quantity;
      } else {
        sumInit += m.quantity;
      }
    }

    final totalCurrent = _products.fold<int>(0, (s, p) => s + p.currentQty);

    return Scaffold(
      appBar: AppBar(title: const Text('بارلىق ئۆزگىرىشلەر ستاتىستىكىسى')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('ھەممىسى')),
                    ButtonSegment(value: 'today', label: Text('بۈگۈن')),
                    ButtonSegment(value: 'week', label: Text('بۇ ھەپتە')),
                    ButtonSegment(value: 'month', label: Text('بۇ ئاي')),
                  ],
                  selected: {_period},
                  onSelectionChanged: (s) => setState(() => _period = s.first),
                ),
                const SizedBox(height: 14),
                Card(
                  color: Colors.teal.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('جەمئىي ھەرىكەت قېتىم سانى: ${list.length} قېتىم',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const Divider(),
                        Text('• كىرگەن ماللار: +$sumIn دانە', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold)),
                        Text('• چىققان ماللار: -$sumOut دانە', style: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.bold)),
                        Text('• ئەسلى بار قوشۇلغىنى: $sumInit دانە', style: TextStyle(color: Colors.amber.shade900)),
                        Text('• ساپ ئۆزگىرىش (كىرىش - چىقىش): ${sumIn - sumOut >= 0 ? '+' : ''}${sumIn - sumOut} دانە'),
                        const SizedBox(height: 4),
                        Text('• ھازىرقى جەمئىي ئامبار قالدۇقى: $totalCurrent دانە',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('تاۋارلار بويىچە ستاتىستىكا', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (_products.isEmpty)
                  const Text('تېخى تاۋار يوق.')
                else
                  ..._products.map((p) {
                    final total = (p.initialQty + p.inQty + p.outQty).clamp(1, 9999999);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
