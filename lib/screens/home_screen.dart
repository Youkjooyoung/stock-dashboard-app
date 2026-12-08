import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';
  SortKey _sort = SortKey.volume;
  bool _desc = true;
  StockFilter _filter = noFilter;

  // 같은 기준을 다시 누르면 방향을 바꾼다(웹 표 머리글과 같다). 새 기준은 이름만 오름차순으로 시작한다.
  void _onSort(SortKey k) => setState(() {
        _desc = k == _sort ? !_desc : k != SortKey.name;
        _sort = k;
      });

  Future<void> _openFilter() async {
    final f = await showModalBottomSheet<StockFilter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: _filter),
    );
    if (f != null) setState(() => _filter = f);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Image.asset('assets/logo.png', height: 30),
          const SizedBox(width: 8),
          const Text('개미레이더'),
        ]),
      ),
      body: Loader<List<StockPrice>>(
        load: (refresh) => latestPrices(refresh: refresh),
        builder: (context, all, reload) {
          final items = sortStocks(
            filterStocks(all, _query).where((s) => matchesFilter(s, _filter)).toList(),
            _sort,
            desc: _desc,
          );
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: '종목명 또는 코드 검색',
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                ActionChip(
                  avatar: const Icon(Icons.tune, size: 18),
                  label: Text(_filter == noFilter ? '필터' : '필터 적용 중'),
                  onPressed: _openFilter,
                ),
                const SizedBox(width: 8),
                for (final k in SortKey.values) ...[
                  ChoiceChip(
                    label: Text(k == _sort ? '${k.label} ${_desc ? '↓' : '↑'}' : k.label),
                    selected: k == _sort,
                    showCheckmark: false,
                    onSelected: (_) => _onSort(k),
                  ),
                  const SizedBox(width: 6),
                ],
              ]),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: reload,
                child: ListView.builder(
                  itemCount: items.length + 1,
                  itemBuilder: (context, i) => i == 0
                      ? _Header(
                          all: all,
                          showSummary: _query.trim().isEmpty && _filter == noFilter,
                          empty: items.isEmpty,
                          caption: '${_sort.label} ${_desc ? '높은' : '낮은'}순'
                              '${_filter == noFilter ? '' : ' · 필터 결과 ${formatNumber(items.length)}개'}',
                        )
                      : StockTile(stock: items[i - 1]),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.all, required this.showSummary, required this.empty, required this.caption});

  final List<StockPrice> all;
  final bool showSummary;
  final bool empty;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = summarize(all);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (showSummary) ...[
          Row(children: [
            _Card(label: '전체 종목', value: '${formatNumber(all.length)}개'),
            _Card(
              label: '상승 · 보합 · 하락',
              valueWidget: Text.rich(TextSpan(style: text.titleMedium, children: [
                TextSpan(text: '${s.up}', style: TextStyle(color: changeColor(context, 1))),
                TextSpan(text: ' · ${s.flat} · '),
                TextSpan(text: '${s.down}', style: TextStyle(color: changeColor(context, -1))),
              ])),
            ),
          ]),
          Row(children: [
            if (s.topVolume case final v?)
              _Card(
                label: '거래량 1위',
                value: v.name,
                sub: '${formatNumber(v.volume)}주',
                onTap: () => openDetail(context, v),
              ),
            if (s.topRate case final r?)
              _Card(
                label: '상승률 1위',
                value: r.name,
                sub: rateText(r),
                subColor: changeColor(context, openToClose(r).diff),
                onTap: () => openDetail(context, r),
              ),
          ]),
        ],
        if (all.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Text('${formatDate(all.first.date)} 기준 · $caption · 등락은 $changeBasis',
                style: text.bodySmall?.copyWith(color: muted(context))),
          ),
        if (empty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('조건에 맞는 종목이 없습니다.')),
          ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.label,
    this.value,
    this.valueWidget,
    this.sub,
    this.subColor,
    this.onTap,
  });

  final String label;
  final String? value;
  final Widget? valueWidget;
  final String? sub;
  final Color? subColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: text.bodySmall?.copyWith(color: muted(context))),
              const SizedBox(height: 4),
              valueWidget ??
                  Text(value ?? '', style: text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (sub != null) Text(sub!, style: TextStyle(color: subColor)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final StockFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _market = widget.initial.market;
  late final _rateMin = TextEditingController(text: widget.initial.rateMin?.toString() ?? '');
  late final _rateMax = TextEditingController(text: widget.initial.rateMax?.toString() ?? '');
  late final _volMin = TextEditingController(text: widget.initial.volMin?.toString() ?? '');

  @override
  void dispose() {
    _rateMin.dispose();
    _rateMax.dispose();
    _volMin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const rateKeyboard = TextInputType.numberWithOptions(signed: true, decimal: true);
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('필터', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        const Text('시장'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final (value, label) in [('all', '전체'), ('KOSPI', 'KOSPI'), ('KOSDAQ', 'KOSDAQ')])
            ChoiceChip(
              label: Text(label),
              selected: _market == value,
              showCheckmark: false,
              onSelected: (_) => setState(() => _market = value),
            ),
        ]),
        const SizedBox(height: 16),
        const Text('등락률 (%, 시가 대비)'),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
                controller: _rateMin, keyboardType: rateKeyboard, decoration: const InputDecoration(hintText: '최소')),
          ),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('~')),
          Expanded(
            child: TextField(
                controller: _rateMax, keyboardType: rateKeyboard, decoration: const InputDecoration(hintText: '최대')),
          ),
        ]),
        const SizedBox(height: 16),
        const Text('거래량 최소 (주)'),
        const SizedBox(height: 8),
        TextField(
          controller: _volMin,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(hintText: '예: 100000'),
        ),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: OutlinedButton(
                onPressed: () => Navigator.pop(context, noFilter), child: const Text('초기화')),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop<StockFilter>(context, (
                market: _market,
                rateMin: double.tryParse(_rateMin.text.trim()),
                rateMax: double.tryParse(_rateMax.text.trim()),
                volMin: int.tryParse(_volMin.text.trim()),
              )),
              child: const Text('적용'),
            ),
          ),
        ]),
      ]),
    );
  }
}
