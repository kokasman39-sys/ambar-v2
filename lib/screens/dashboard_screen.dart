import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import 'extra_pages.dart';

class DashboardScreen extends StatefulWidget {
  final String warehouseName;
  const DashboardScreen({super.key, required this.warehouseName});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    final data = await DatabaseHelper.instance.getSummaryStats();
    if (mounted) {
      setState(() {
        _summary = data;
        _loading = false;
      });
    }
  }

  Future<void> _openMovementForm(String type, {ProductRecord? prefillProduct, String? initialBarcode}) async {
    final savedMovement = await showModalBottomSheet<MovementRecord>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _MovementFormSheet(
        type: type,
        prefillProduct: prefillProduct,
        initialBarcode: initialBarcode,
      ),
    );
    if (savedMovement != null) {
      _loadSummary();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ساقلاندى! پاتۇرا بېسىپ چىقىرامسىز؟'),
          action: SnackBarAction(
            label: 'پاتۇرا بېسىش',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InvoicePreviewPage(
                    movement: savedMovement,
                    warehouseName: widget.warehouseName,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
  }

  Future<void> _scanAndHandle() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
    );
    if (code == null || !mounted) return;

    final product = await DatabaseHelper.instance.getProductByBarcode(code);
    if (!mounted) return;

    if (product == null) {
      await _openMovementForm('IN', initialBarcode: code);
    } else {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(product.name),
          content: Text('تاياقچە كود: $code\nھازىر نەق بار قالدۇق: ${product.currentQty} ${product.unit}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بىكار')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
              onPressed: () => Navigator.pop(ctx, 'IN'),
              child: const Text('كىرگۈزۈش (+)'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () => Navigator.pop(ctx, 'OUT'),
              child: const Text('چىقىرىش (-)'),
            ),
          ],
        ),
      );
      if (choice != null && mounted) {
        await _openMovementForm(choice, prefillProduct: product, initialBarcode: code);
      }
    }
  }

  void _openWindowDetail(String windowType) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _WindowDetailPage(
          windowType: windowType,
          warehouseName: widget.warehouseName,
        ),
      ),
    );
    _loadSummary();
  }

  @override
  Widget build(BuildContext context) {
    final counts = _summary?['counts'] as Map<String, dynamic>? ?? {};
    final latestIn = _summary?['latest_in'] as MovementRecord?;
    final latestOut = _summary?['latest_out'] as MovementRecord?;
    final latestInitial = _summary?['latest_initial'] as MovementRecord?;
    final latestAny = _summary?['latest_any'] as MovementRecord?;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.warehouseName),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded),
            tooltip: 'ستاتىستىكا',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsPage()));
            },
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadSummary),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _scanAndHandle,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('كامېرا سىكاننېر'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadSummary,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 90),
                children: [
                  // ئۈستۈنكى 2 كاتەكچە (ئوڭ - سول)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _GridWindowCard(
                            title: 'ئامبارغا كىرگەن',
                            countText: '${counts['total_in'] ?? 0} دانە',
                            smallInfo: latestIn != null
                                ? latestIn.summarySentence
                                : 'تېخى مال كىرمىدى.',
                            icon: Icons.arrow_downward_rounded,
                            color: Colors.green.shade700,
                            bgColor: Colors.green.shade50,
                            actionLabel: '+ كىرگۈزۈش',
                            onAction: () => _openMovementForm('IN'),
                            onTapCard: () => _openWindowDetail('IN'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _GridWindowCard(
                            title: 'ئامباردىن چىققان',
                            countText: '${counts['total_out'] ?? 0} دانە',
                            smallInfo: latestOut != null
                                ? latestOut.summarySentence
                                : 'تېخى مال چىقمىدى.',
                            icon: Icons.arrow_upward_rounded,
                            color: Colors.red.shade700,
                            bgColor: Colors.red.shade50,
                            actionLabel: '- چىقىرىش',
                            onAction: () => _openMovementForm('OUT'),
                            onTapCard: () => _openWindowDetail('OUT'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ئاستىنقى 2 كاتەكچە (ئوڭ - سول)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _GridWindowCard(
                            title: 'ھازىر نەق بار مال',
                            countText: '${counts['total_current'] ?? 0} دانە\n(${counts['product_count'] ?? 0} تۈر)',
                            smallInfo: latestAny != null
                                ? latestAny.summarySentence
                                : 'ھازىرچە مال يوق.',
                            icon: Icons.inventory_2_rounded,
                            color: Colors.teal.shade800,
                            bgColor: Colors.teal.shade50,
                            actionLabel: 'تەپسىلاتى',
                            onAction: () => _openWindowDetail('CURRENT'),
                            onTapCard: () => _openWindowDetail('CURRENT'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _GridWindowCard(
                            title: 'ئەسلى بار ماللار',
                            countText: '${counts['total_initial'] ?? 0} دانە',
                            smallInfo: latestInitial != null
                                ? latestInitial.summarySentence
                                : 'ئەسلى مال قوشۇڭ.',
                            icon: Icons.home_work_rounded,
                            color: Colors.amber.shade900,
                            bgColor: Colors.amber.shade50,
                            actionLabel: '+ ئەسلى مال',
                            onAction: () => _openMovementForm('INITIAL'),
                            onTapCard: () => _openWindowDetail('INITIAL'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ئاخىرىدا: ئومۇمىي ستاتىستىكا كۇنۇپكىسى
                  Card(
                    color: Colors.indigo.shade50,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.indigo.shade700,
                        child: const Icon(Icons.bar_chart_rounded, color: Colors.white),
                      ),
                      title: const Text('بارلىق ئۆزگىرىشلەر ستاتىستىكىسى',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('كۈنلۈك، ھەپتىلىك، ئايلىق ۋە تاۋار بويىچە ئومۇمىي ئانالىز'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsPage()));
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _GridWindowCard extends StatelessWidget {
  final String title;
  final String countText;
  final String smallInfo;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onTapCard;

  const _GridWindowCard({
    required this.title,
    required this.countText,
    required this.smallInfo,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.actionLabel,
    required this.onAction,
    required this.onTapCard,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: bgColor,
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withAlpha(80)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTapCard,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: color,
                    child: Icon(icon, color: Colors.white, size: 17),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(countText, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel, style: const TextStyle(fontSize: 12)),
                ),
              ),
              const Divider(height: 14),
              Text(
                smallInfo,
                style: const TextStyle(fontSize: 11.2, color: Colors.black87, height: 1.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ھەر بىر كۆزنەكنىڭ تولۇق تىزىملىكى ۋە پاتۇرا بېسىش بېتى
class _WindowDetailPage extends StatefulWidget {
  final String windowType;
  final String warehouseName;
  const _WindowDetailPage({required this.windowType, required this.warehouseName});

  @override
  State<_WindowDetailPage> createState() => _WindowDetailPageState();
}

class _WindowDetailPageState extends State<_WindowDetailPage> {
  List<MovementRecord> _movements = [];
  List<ProductRecord> _products = [];
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.windowType == 'CURRENT') {
      final prods = await DatabaseHelper.instance.getAllProducts(query: _search);
      if (mounted) setState(() { _products = prods; _loading = false; });
    } else {
      final movs = await DatabaseHelper.instance.getMovements(type: widget.windowType);
      if (mounted) setState(() { _movements = movs; _loading = false; });
    }
  }

  String get _pageTitle {
    switch (widget.windowType) {
      case 'IN':
        return 'ئامبارغا كىرگەن ماللار';
      case 'OUT':
        return 'ئامباردىن چىققان ماللار';
      case 'INITIAL':
        return 'ئەسلى بار بولغان ماللار';
      default:
        return 'ھازىر نەق بار ماللار';
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredMovements = _search.trim().isEmpty
        ? _movements
        : _movements.where((m) =>
            m.productName.contains(_search.trim()) ||
            m.giver.contains(_search.trim()) ||
            m.receiver.contains(_search.trim())).toList();

    return Scaffold(
      appBar: AppBar(title: Text(_pageTitle)),
      floatingActionButton: widget.windowType == 'CURRENT'
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final saved = await showModalBottomSheet<MovementRecord>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => _MovementFormSheet(type: widget.windowType),
                );
                if (saved != null) _load();
              },
              icon: Icon(widget.windowType == '
