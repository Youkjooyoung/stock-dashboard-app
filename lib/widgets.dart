import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'screens/detail_screen.dart';
import 'screens/login_screen.dart';
import 'session.dart';
import 'stock.dart';
import 'theme.dart';

/// 비동기 데이터를 불러와 로딩·오류(다시 시도)·결과를 보여 준다. [listen]이 바뀌면 다시 불러온다.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder, this.listen});

  /// refresh가 true면 캐시를 쓰지 말고 새로 받는다.
  final Future<T> Function(bool refresh) load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  final Listenable? listen;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load(false);

  @override
  void initState() {
    super.initState();
    widget.listen?.addListener(_reload);
  }

  @override
  void dispose() {
    widget.listen?.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final f = widget.load(true);
    setState(() {
      _future = f; // 화살표 함수로 쓰면 Future를 반환해 setState가 예외를 던진다.
    });
    try {
      await f;
    } catch (_) {
      // 오류 문구는 FutureBuilder가 보여 준다.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(errorMessage(snap.error!), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: const Text('다시 시도')),
              ]),
            ),
          );
        }
        return widget.builder(context, snap.data as T, _reload);
      },
    );
  }
}

/// 목록이 비었을 때도 당겨서 새로고침이 되도록 스크롤되는 안내 문구.
Widget emptyList(String message) => ListView(children: [
      Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(message))),
    ]);

String rateText(StockPrice s) {
  final c = openToClose(s);
  return '${changeArrow(c.diff)} ${c.rate.abs().toStringAsFixed(2)}%';
}

void openDetail(BuildContext context, StockPrice s) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(stock: s)));

class StockTile extends StatelessWidget {
  const StockTile({super.key, required this.stock, this.onTap});

  final StockPrice stock;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(stock.name),
      subtitle: Text('${stock.ticker} · ${stock.market}', style: mono),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${formatNumber(stock.close)}원',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(rateText(stock),
              style: TextStyle(color: changeColor(context, openToClose(stock).diff))),
        ],
      ),
      onTap: onTap ?? () => openDetail(context, stock),
    );
  }
}

/// 전 종목에서 하나를 검색해 고른다.
Future<StockPrice?> pickStock(BuildContext context) => showModalBottomSheet<StockPrice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const FractionallySizedBox(heightFactor: 0.85, child: _StockPicker()),
    );

class _StockPicker extends StatefulWidget {
  const _StockPicker();

  @override
  State<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<_StockPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: '종목명 또는 코드 검색',
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      Expanded(
        child: Loader<List<StockPrice>>(
          load: (refresh) => latestPrices(refresh: refresh),
          builder: (context, all, _) {
            final items = filterStocks(all, _query);
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) => StockTile(
                stock: items[i],
                onTap: () => Navigator.pop(context, items[i]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

List<StockPrice> filterStocks(List<StockPrice> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all.where((s) => s.name.toLowerCase().contains(q) || s.ticker.contains(q)).toList();
}

Future<void> openUrl(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('브라우저를 열 수 없습니다.')));
  }
}

void openLogin(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));

/// 로그인했으면 [builder]를, 아니면 로그인 안내를 보여 준다. 로그인·로그아웃하면 바로 바뀐다.
class MemberOnly extends StatelessWidget {
  const MemberOnly({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Session?>(
        valueListenable: session,
        builder: (context, s, _) => s != null
            ? builder(context)
            : Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('로그인이 필요합니다.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => openLogin(context), child: const Text('로그인')),
                ]),
              ),
      );
}

Future<bool> confirm(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('확인')),
        ],
      ),
    ) ??
    false;

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

/// AI 분석 버튼과 결과. [prompt]는 누를 때 만든다.
class AiPanel extends StatefulWidget {
  const AiPanel({super.key, required this.prompt});

  final String Function() prompt;

  @override
  State<AiPanel> createState() => _AiPanelState();
}

class _AiPanelState extends State<AiPanel> {
  bool _busy = false;
  String _result = '';
  String _error = '';

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final text = await analyze(widget.prompt());
      if (mounted) setState(() => _result = stripMarkdown(text));
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton.icon(
        onPressed: _busy ? null : _run,
        icon: const Icon(Icons.auto_awesome),
        label: Text(_busy ? '분석 중...' : _result.isEmpty ? 'AI 분석 시작' : '다시 분석'),
      ),
      if (_error.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
      if (_result.isNotEmpty && !_busy)
        Card(
          margin: const EdgeInsets.only(top: 12),
          child: Padding(padding: const EdgeInsets.all(16), child: SelectableText(_result)),
        ),
    ]);
  }
}
