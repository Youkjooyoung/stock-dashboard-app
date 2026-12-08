import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';
import 'chart_view.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.stock});

  final StockPrice stock;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(stock.name),
          // 종목별 이력 API로 들어온 종목은 itemId가 없어(0) 관심종목에 담을 수 없다.
          actions: [if (stock.itemId > 0) _WatchStar(itemId: stock.itemId)],
          bottom: const TabBar(
              tabs: [Tab(text: '개요'), Tab(text: '차트'), Tab(text: '뉴스'), Tab(text: 'AI 분석')]),
        ),
        body: TabBarView(
          // 차트 터치와 탭 넘기기가 겹치지 않도록 탭은 눌러서만 바꾼다.
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _Overview(stock: stock),
            ChartView(ticker: stock.ticker),
            _News(stockName: stock.name),
            MemberOnly(
              builder: (_) => ListView(
                padding: const EdgeInsets.all(16),
                children: [AiPanel(prompt: () => stockPrompt(stock))],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.stock});

  final StockPrice stock;

  @override
  Widget build(BuildContext context) {
    final s = stock;
    final c = openToClose(s);
    final text = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('${s.ticker} · ${s.market} · ${formatDate(s.date)} 기준',
          style: mono.copyWith(color: muted(context), fontSize: 12)),
      const SizedBox(height: 4),
      Text('${formatNumber(s.close)}원', style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
      Text(
        '$changeBasis ${changeArrow(c.diff)} ${formatNumber(c.diff.abs())}원 '
        '(${c.rate.abs().toStringAsFixed(2)}%)',
        style: TextStyle(color: changeColor(context, c.diff)),
      ),
      const SizedBox(height: 16),
      _row(context, '시가', '${formatNumber(s.open)}원'),
      _row(context, '고가', '${formatNumber(s.high)}원'),
      _row(context, '저가', '${formatNumber(s.low)}원'),
      _row(context, '거래량', '${formatNumber(s.volume)}주'),
      const Divider(height: 32),
      Text('목표가 알림', style: text.titleMedium),
      const SizedBox(height: 12),
      _AlertForm(stock: s),
    ]);
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(label, style: TextStyle(color: muted(context))), Text(value, style: mono)],
        ),
      );
}

class _News extends StatelessWidget {
  const _News({required this.stockName});

  final String stockName;

  @override
  Widget build(BuildContext context) {
    return Loader<List<Map<String, dynamic>>>(
      load: (_) => fetchNews(stockName),
      builder: (context, items, reload) => RefreshIndicator(
        onRefresh: reload,
        child: items.isEmpty
            ? emptyList("'$stockName' 관련 뉴스가 없습니다.")
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final n = items[i];
                  final origin = n['originallink'] as String? ?? '';
                  return ListTile(
                    title: Text(stripTags(n['title'] as String? ?? '')),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(stripTags(n['description'] as String? ?? ''),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      Text(newsDate(n['pubDate'] as String? ?? ''),
                          style: mono.copyWith(fontSize: 12, color: muted(context))),
                    ]),
                    onTap: () => openUrl(context, origin.isNotEmpty ? origin : n['link'] as String),
                  );
                },
              ),
      ),
    );
  }
}

class _WatchStar extends StatefulWidget {
  const _WatchStar({required this.itemId});

  final int itemId;

  @override
  State<_WatchStar> createState() => _WatchStarState();
}

class _WatchStarState extends State<_WatchStar> {
  bool _on = false;

  @override
  void initState() {
    super.initState();
    session.addListener(_load);
    if (session.value != null) _load();
  }

  @override
  void dispose() {
    session.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (session.value == null) {
      setState(() => _on = false);
      return;
    }
    try {
      final ids = await fetchWatchlistIds();
      if (mounted) setState(() => _on = ids.contains(widget.itemId));
    } catch (_) {
      // 별 표시만 못 하는 것이라 조용히 넘어간다. 누르면 오류 문구가 나온다.
    }
  }

  Future<void> _toggle() async {
    if (session.value == null) return openLogin(context);
    final next = !_on;
    try {
      await setWatch(widget.itemId, next);
      if (!mounted) return;
      setState(() => _on = next);
      showMessage(context, next ? '관심종목에 추가했습니다.' : '관심종목에서 삭제했습니다.');
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(_on ? Icons.star : Icons.star_border),
        tooltip: _on ? '관심종목에서 삭제' : '관심종목에 추가',
        onPressed: _toggle,
      );
}

class _AlertForm extends StatefulWidget {
  const _AlertForm({required this.stock});

  final StockPrice stock;

  @override
  State<_AlertForm> createState() => _AlertFormState();
}

class _AlertFormState extends State<_AlertForm> {
  late final _price = TextEditingController(text: '${widget.stock.close}');
  String _type = 'ABOVE';
  bool _busy = false;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (session.value == null) return openLogin(context);
    final p = int.tryParse(_price.text.trim());
    if (p == null || p <= 0) return showMessage(context, '목표가를 0보다 크게 입력해 주십시오.');
    setState(() => _busy = true);
    try {
      await addAlert(widget.stock, p, _type);
      if (mounted) showMessage(context, '알림이 등록되었습니다.');
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '목표가 (원)'),
          ),
        ),
        const SizedBox(width: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'ABOVE', label: Text('이상')),
            ButtonSegment(value: 'BELOW', label: Text('이하')),
          ],
          selected: {_type},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _type = v.first),
        ),
      ]),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _submit, child: const Text('알림 등록')),
      const SizedBox(height: 8),
      Text('앱 푸시 알림은 준비 중입니다. 지금은 웹에 접속해 있을 때 알림을 받습니다.',
          style: TextStyle(color: muted(context), fontSize: 12)),
    ]);
  }
}
