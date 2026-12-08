import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../session.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';

class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('포트폴리오')),
      floatingActionButton: ValueListenableBuilder<Session?>(
        valueListenable: session,
        builder: (context, s, _) => s == null
            ? const SizedBox.shrink()
            : FloatingActionButton.extended(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const _AddHolding(),
                ),
                icon: const Icon(Icons.add),
                label: const Text('종목 추가'),
              ),
      ),
      body: MemberOnly(
        builder: (_) => Loader<(List<Holding>, List<StockPrice>)>(
          listen: memberData,
          load: (_) => (fetchPortfolio(), latestPrices()).wait,
          builder: (context, data, reload) {
            final (items, all) = data;
            final byTicker = {for (final s in all) s.ticker: s};
            final prices = {for (final s in all) if (s.close > 0) s.ticker: s.close};
            final t = valuate(items, prices);
            return RefreshIndicator(
              onRefresh: reload,
              child: items.isEmpty
                  ? emptyList('보유 종목이 없습니다. 아래 \'종목 추가\'로 담아 주십시오.')
                  : ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 96), children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            _row(context, '총 매수금액', '${formatNumber(t.buy.round())}원'),
                            _row(context, '총 평가금액', '${formatNumber(t.value.round())}원'),
                            _row(context, '총 손익', _pnlText(t.pnl, t.rate), color: changeColor(context, t.pnl)),
                          ]),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                        child: Text('평가금액은 최근 거래일 종가 기준입니다.',
                            style: TextStyle(color: muted(context), fontSize: 12)),
                      ),
                      for (final h in items) _tile(context, h, prices, byTicker[h.ticker]),
                      const SizedBox(height: 16),
                      AiPanel(prompt: () => portfolioPrompt(items, prices)),
                    ]),
            );
          },
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, Holding h, Map<String, int> prices, StockPrice? stock) {
    final v = valuate([h], prices);
    return Card(
      child: ListTile(
        title: Text(h.name),
        subtitle: Text(
          '${h.ticker} · ${formatQuantity(h.quantity)}주 · 매수 ${formatNumber(h.buyPrice)}원',
          style: mono.copyWith(fontSize: 12),
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${formatNumber(currentPrice(h, prices))}원',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(_pnlText(v.pnl, v.rate), style: TextStyle(color: changeColor(context, v.pnl), fontSize: 12)),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: '삭제',
            onPressed: () async {
              if (!await confirm(context, '${h.name}을(를) 포트폴리오에서 삭제하시겠습니까?')) return;
              try {
                await deleteHolding(h.id);
              } catch (e) {
                if (context.mounted) showMessage(context, errorMessage(e));
              }
            },
          ),
        ]),
        onTap: stock == null ? null : () => openDetail(context, stock),
      ),
    );
  }

  static String _pnlText(double pnl, double rate) =>
      '${pnl >= 0 ? '+' : ''}${formatNumber(pnl.round())}원 (${rate >= 0 ? '+' : ''}${rate.toStringAsFixed(2)}%)';

  static Widget _row(BuildContext context, String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: TextStyle(color: muted(context))),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        ]),
      );
}

/// 종목 추가 시트: 종목 선택 → 수량·매수가·매수일.
class _AddHolding extends StatefulWidget {
  const _AddHolding();

  @override
  State<_AddHolding> createState() => _AddHoldingState();
}

class _AddHoldingState extends State<_AddHolding> {
  StockPrice? _stock;
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  DateTime _date = DateTime.now();
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final s = await pickStock(context);
    if (s == null) return;
    setState(() {
      _stock = s;
      _price.text = '${s.close}';
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit() async {
    final s = _stock;
    final q = double.tryParse(_quantity.text.trim());
    final p = int.tryParse(_price.text.trim());
    if (s == null || q == null || q <= 0 || p == null || p <= 0) {
      setState(() => _error = '종목을 고르고 수량과 매수가를 0보다 크게 입력해 주십시오.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await addHolding(s.ticker, q, p, ymd(_date));
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, '포트폴리오에 추가했습니다.');
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // 키보드가 올라오면 시트도 같이 올라간다.
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('종목 추가', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.search),
          label: Text(_stock == null ? '종목 선택' : '${_stock!.name} (${_stock!.ticker})'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _quantity,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: '수량 (주)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _price,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: '매수가 (원)'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text('매수일 ${formatDate(ymd(_date))}'),
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(_busy ? '추가 중...' : '추가'),
        ),
      ]),
    );
  }
}
