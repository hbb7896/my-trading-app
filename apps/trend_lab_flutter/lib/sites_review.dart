import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'main.dart' show percent, money;
import 'trade.dart';
part 'sites_price_painter.dart';

const sitePanel = bgSurface,
    siteLine = borderHairline,
    siteMuted = textMuted,
    siteMint = accentMint;
const averagesColors = <int, Color>{
  20: Color(0xffe5be67),
  50: Color(0xff6ba0f2),
  150: Color(0xffa58fe8),
  200: Color(0xffe07b8a),
};
Color sign(num n) => signedColor(n);

/// Supporting copy. 13px and above reads as secondary, smaller as caption.
Widget note(String text, {double size = 13}) => Text(
  text,
  style: TextStyle(
    color: size >= 13 ? textSecondary : textMuted,
    fontSize: size,
    height: 1.5,
  ),
);
Widget title(String text, {double size = 16}) => Text(
  text,
  style: TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: textPrimary,
    height: 1.3,
  ),
);

/// Quiet section label above a heading.
Widget eyebrow(String text, {bool tabular = false}) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 12,
      color: textMuted,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      fontFeatures: tabular ? appTabular : null,
    ),
  ),
);
Widget pill(String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(
    color: bgRaised,
    border: Border.all(color: borderHairline),
    borderRadius: BorderRadius.circular(rChip),
  ),
  child: Text(text, style: const TextStyle(color: textSecondary, fontSize: 12)),
);
Widget box(Widget child, {double padding = 24}) => Container(
  padding: EdgeInsets.all(padding),
  decoration: BoxDecoration(
    color: bgSurface,
    border: Border.all(color: borderHairline),
    borderRadius: BorderRadius.circular(rCard),
  ),
  child: Material(type: MaterialType.transparency, child: child),
);
Widget foot(String text) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const Divider(height: 32, color: borderHairline),
    note(text, size: 12),
  ],
);

/// Rows of [perRow] children sharing one height per row.
Widget equalRows(List<Widget> children, int perRow, {double gap = 12}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int start = 0; start < children.length; start += perRow) ...[
          if (start > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < perRow; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: start + i < children.length
                        ? children[start + i]
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );

class SitesReview extends StatefulWidget {
  final List<Trade> trades;
  final Trade? selected;
  final Map<String, dynamic>? report;
  final bool loading, analyzing, connected;
  final String? error, reviewError;
  final Future<void> Function(Trade) analyze, remove;
  final Future<void> Function(Trade?) edit;
  final Future<void> Function() refresh, importRecords, settings;
  final VoidCallback? openMaster;
  final Map<String, dynamic>? sampleData;
  const SitesReview({
    super.key,
    required this.trades,
    this.selected,
    this.report,
    required this.loading,
    required this.analyzing,
    required this.connected,
    this.error,
    this.reviewError,
    required this.analyze,
    required this.remove,
    required this.edit,
    required this.refresh,
    required this.importRecords,
    required this.settings,
    this.openMaster,
    this.sampleData,
  });
  @override
  State<SitesReview> createState() => _SitesReviewState();
}

class _SitesReviewState extends State<SitesReview> {
  final code = TextEditingController(),
      entry = TextEditingController(),
      exit = TextEditingController();
  final form = GlobalKey<FormState>();
  String? record;
  final pageScroll = ScrollController();
  Map<String, dynamic>? sample;
  bool sampleVisible = false, showEmpty = false;
  @override
  void initState() {
    super.initState();
    if (widget.sampleData != null) {
      sample = widget.sampleData;
      if (widget.connected && widget.trades.isEmpty) {
        selectSample();
      }
    }
  }

  void selectSample() {
    if (sample == null) {
      return;
    }
    final t = sample!['trade'];
    setState(() {
      record = 'sample';
      sampleVisible = true;
      showEmpty = false;
      code.text = t['code'];
      entry.text = t['entry'];
      exit.text = t['exit'];
    });
  }

  @override
  void dispose() {
    code.dispose();
    entry.dispose();
    exit.dispose();
    pageScroll.dispose();
    super.dispose();
  }

  bool validDate(String s) {
    final d = DateTime.tryParse(s);
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
        d != null &&
        d.toIso8601String().substring(0, 10) == s;
  }

  Widget input(
    String name,
    TextEditingController c, {
    bool stock = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(name, style: const TextStyle(fontSize: 13, color: textSecondary)),
      const SizedBox(height: 8),
      TextFormField(
        controller: c,
        style: const TextStyle(
          fontSize: 14,
          color: textPrimary,
          fontFeatures: appTabular,
        ),
        keyboardType: stock ? TextInputType.number : TextInputType.datetime,
        inputFormatters: stock
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ]
            : null,
        decoration: InputDecoration(
          hintText: stock ? '예: 005930' : 'YYYY-MM-DD',
          hintStyle: const TextStyle(fontSize: 13, color: textMuted),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 40,
          ),
          suffixIcon: stock
              ? null
              : IconButton(
                  tooltip: '$name 선택',
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: textMuted,
                  ),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(c.text) ?? DateTime.now(),
                      firstDate: DateTime(1990),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) {
                      c.text = d.toIso8601String().substring(0, 10);
                    }
                  },
                ),
        ),
        validator: (v) {
          final s = v?.trim() ?? '';
          if (stock) {
            return RegExp(r'^\d{6}$').hasMatch(s) ? null : '6자리 종목코드를 입력하세요.';
          }
          if (!validDate(s)) {
            return '올바른 날짜를 입력하세요.';
          }
          if (c == exit && s.compareTo(entry.text.trim()) < 0) {
            return '청산일은 진입일 이후여야 합니다.';
          }
          return null;
        },
      ),
    ],
  );
  void review() {
    if (!form.currentState!.validate()) {
      return;
    }
    if (record == 'sample' &&
        sample != null &&
        code.text.trim() == sample!['trade']['code'] &&
        entry.text.trim() == sample!['trade']['entry'] &&
        exit.text.trim() == sample!['trade']['exit']) {
      setState(() {
        sampleVisible = true;
        showEmpty = false;
      });
      return;
    }
    setState(() {
      sampleVisible = false;
      showEmpty = false;
    });
    final chosen = widget.trades.where((t) => t.id == record).firstOrNull;
    widget.analyze(
      Trade(
        ticker: chosen?.ticker ?? code.text,
        code: code.text.trim(),
        entry: entry.text.trim(),
        exit: exit.text.trim(),
        buy: 1,
        sell: 1,
      ),
    );
  }

  Widget controls(bool mobile) {
    final current = record == 'sample'
        ? 'sample'
        : widget.trades.any((t) => t.id == record)
        ? record
        : null;
    return box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: title('거래 선택')),
              Text(
                sampleVisible ? '샘플' : '${widget.trades.length}건',
                style: const TextStyle(
                  fontSize: 12,
                  color: textMuted,
                  fontFeatures: appTabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            '공유 거래 기록 · Trading Master',
            style: TextStyle(fontSize: 13, color: textSecondary),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(current),
            initialValue: current,
            isExpanded: true,
            dropdownColor: bgRaised,
            borderRadius: BorderRadius.circular(rControl),
            hint: const Text('직접 입력하기', style: TextStyle(fontSize: 13)),
            items: [
              const DropdownMenuItem(value: null, child: Text('직접 입력하기')),
              if (sample != null)
                const DropdownMenuItem(
                  value: 'sample',
                  child: Text(
                    '에이피알 · 2026-08-06 ~ 2026-09-03',
                    style: TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              for (final t in widget.trades)
                DropdownMenuItem(
                  value: t.id,
                  child: Text(
                    '${t.ticker} · ${t.entry} ~ ${t.exit}',
                    style: const TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              if (id == 'sample') {
                selectSample();
                return;
              }
              setState(() {
                record = id;
                sampleVisible = false;
                showEmpty = id == null;
              });
              if (id == null) {
                return;
              }
              final t = widget.trades.firstWhere((t) => t.id == id);
              code.text = t.code;
              entry.text = t.entry;
              exit.text = t.exit;
              if (t.code.isNotEmpty && t.entry.isNotEmpty) {
                widget.analyze(t);
              }
            },
          ),
          const SizedBox(height: 8),
          note(
            sampleVisible
                ? '읽기 전용 샘플 · 실제 거래로 저장되지 않습니다.'
                : widget.trades.isEmpty
                ? '저장된 거래가 없습니다. 날짜를 직접 입력해 복기해 보세요.'
                : '본인 거래 기록을 연결했습니다.',
            size: 12,
          ),
          const Divider(height: 40, color: borderHairline),
          Form(
            key: form,
            child: Column(
              children: [
                input('종목코드', code, stock: true),
                const SizedBox(height: 16),
                if (mobile)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: input('진입일', entry)),
                      const SizedBox(width: 12),
                      Expanded(child: input('청산일', exit)),
                    ],
                  )
                else ...[
                  input('진입일', entry),
                  const SizedBox(height: 12),
                  input('청산일', exit),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: widget.analyzing
                        ? null
                        : widget.connected
                        ? review
                        : widget.settings,
                    child: Text(
                      !widget.connected
                          ? '서버 연결하기'
                          : widget.analyzing
                          ? '시세 연결 중…'
                          : '차트 복기하기',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          note(
            widget.analyzing
                ? '일별 가격을 불러오고 있습니다…'
                : !sampleVisible && widget.report == null
                ? '거래를 선택하거나 날짜를 직접 입력하세요.'
                : '분석 완료 · 입력한 날짜 기준으로 표시합니다.',
            size: 12,
          ),
          if (widget.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                widget.error!,
                style: const TextStyle(color: semanticNeg, fontSize: 13),
              ),
            ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: borderStrong, width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow('분석 기준'),
                note('실제 체결가 대신 해당 날짜의 종가를 기준으로 가격 변화를 계산합니다.'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: widget.openMaster,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 24),
              foregroundColor: textSecondary,
            ),
            child: const Text(
              'Trading Master 열기 ↗',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
      padding: mobile
          ? 20
          : MediaQuery.sizeOf(context).width <= 1100
          ? 16
          : 24,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bgCanvas,
    body: LayoutBuilder(
      builder: (context, c) {
        final mobile = c.maxWidth <= 760,
            padding = mobile
                ? 16.0
                : c.maxWidth < 1200
                ? 24.0
                : 32.0;
        final report = SitesReport(
          trade: sampleVisible
              ? Trade.fromJson({...sample!['trade'], 'id': ''})
              : widget.selected,
          report: showEmpty
              ? null
              : sampleVisible
              ? Map<String, dynamic>.from(sample!['report'])
              : widget.report,
          loading: !sampleVisible && widget.analyzing,
          error: sampleVisible || showEmpty ? null : widget.reviewError,
        );
        return SingleChildScrollView(
          controller: pageScroll,
          child: Column(
            children: [
              Container(
                height: 60,
                padding: EdgeInsets.only(left: padding, right: padding - 8),
                decoration: const BoxDecoration(
                  color: bgCanvas,
                  border: Border(bottom: BorderSide(color: borderHairline)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(rChip),
                      child: Image.asset(
                        'assets/branding/tm-icon.png',
                        width: 24,
                        height: 24,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Trend Lab',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    if (!mobile) ...[
                      const SizedBox(width: 12),
                      const Text(
                        '추세추종 복기',
                        style: TextStyle(fontSize: 12, color: textMuted),
                      ),
                    ],
                    const Spacer(),
                    PopupMenuButton<String>(
                      tooltip: '기록 관리 및 샘플',
                      icon: const Icon(
                        Icons.more_horiz,
                        size: 20,
                        color: textSecondary,
                      ),
                      onSelected: (action) {
                        final selected = widget.trades
                            .where((t) => t.id == record)
                            .firstOrNull;
                        switch (action) {
                          case 'sample':
                            selectSample();
                          case 'new':
                            widget.edit(null);
                          case 'import':
                            widget.importRecords();
                          case 'refresh':
                            widget.refresh();
                          case 'edit':
                            if (selected != null) {
                              widget.edit(selected);
                            }
                          case 'delete':
                            if (selected != null) {
                              widget.remove(selected);
                            }
                        }
                      },
                      itemBuilder: (_) => [
                        if (sample != null)
                          const PopupMenuItem(
                            value: 'sample',
                            child: Text('샘플 보기'),
                          ),
                        const PopupMenuItem(
                          value: 'new',
                          child: Text('공유 거래 추가'),
                        ),
                        const PopupMenuItem(
                          value: 'import',
                          child: Text('기존 기록 가져오기'),
                        ),
                        const PopupMenuItem(
                          value: 'refresh',
                          child: Text('거래 목록 새로고침'),
                        ),
                        if (widget.trades.any((t) => t.id == record)) ...[
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('거래 수정'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('거래 삭제'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 1440 + padding * 2),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      padding,
                      mobile ? 24 : 32,
                      padding,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  eyebrow('날짜별 추세 복기'),
                                  title('차트 복기', size: mobile ? 24 : 28),
                                  const SizedBox(height: 8),
                                  note(
                                    '종목과 두 날짜로 진입부터 청산까지의 가격 흐름을 확인합니다',
                                  ),
                                ],
                              ),
                            ),
                            if (!mobile) note('국내 주식 · 일봉', size: 12),
                          ],
                        ),
                        const SizedBox(height: 32),
                        if (mobile) ...[
                          controls(true),
                          const SizedBox(height: 24),
                          report,
                        ] else
                          StickyReviewPair(
                            scroll: pageScroll,
                            width: c.maxWidth <= 1100 ? 240 : 260,
                            gap: c.maxWidth <= 1100 ? 16 : 24,
                            controls: controls(false),
                            report: report,
                          ),
                        const SizedBox(height: 40),
                        const Divider(color: borderHairline),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: mobile
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    note(
                                      'Trend Lab · Trading Master',
                                      size: 12,
                                    ),
                                    const SizedBox(height: 4),
                                    note('기록을 복기하는 도구입니다.', size: 12),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: note(
                                        'Trend Lab · Trading Master',
                                        size: 12,
                                      ),
                                    ),
                                    note('기록을 복기하는 도구입니다.', size: 12),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class StickyReviewPair extends StatefulWidget {
  final ScrollController scroll;
  final double width, gap;
  final Widget controls, report;
  const StickyReviewPair({
    super.key,
    required this.scroll,
    required this.width,
    required this.gap,
    required this.controls,
    required this.report,
  });
  @override
  State<StickyReviewPair> createState() => _StickyReviewPairState();
}

class _StickyReviewPairState extends State<StickyReviewPair> {
  final rowKey = GlobalKey(), controlKey = GlobalKey();
  double offset = 0;
  bool scheduled = false;
  @override
  void initState() {
    super.initState();
    widget.scroll.addListener(measure);
    measure();
  }

  @override
  void dispose() {
    widget.scroll.removeListener(measure);
    super.dispose();
  }

  void measure() {
    if (scheduled) {
      return;
    }
    scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduled = false;
      if (!mounted) {
        return;
      }
      final row = rowKey.currentContext?.findRenderObject() as RenderBox?;
      final control =
          controlKey.currentContext?.findRenderObject() as RenderBox?;
      final viewport =
          Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?;
      if (row == null || control == null || viewport == null) {
        return;
      }
      final top = viewport.localToGlobal(Offset.zero).dy + 24;
      final next = (top - row.localToGlobal(Offset.zero).dy)
          .clamp(0.0, math.max(0.0, row.size.height - control.size.height))
          .toDouble();
      if ((next - offset).abs() > .5) {
        setState(() => offset = next);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    measure();
    return Row(
      key: rowKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: widget.width,
          child: Transform.translate(
            offset: Offset(0, offset),
            child: Container(key: controlKey, child: widget.controls),
          ),
        ),
        SizedBox(width: widget.gap),
        Expanded(child: widget.report),
      ],
    );
  }
}

class SitesReport extends StatelessWidget {
  final Trade? trade;
  final Map<String, dynamic>? report;
  final bool loading;
  final String? error;
  const SitesReport({
    super.key,
    this.trade,
    this.report,
    required this.loading,
    this.error,
  });
  @override
  Widget build(BuildContext context) {
    final r = report;
    if (r == null) {
      return box(
        SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 80),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: bgRaised,
                    borderRadius: BorderRadius.circular(rCard),
                  ),
                  child: const Icon(
                    Icons.candlestick_chart_outlined,
                    size: 24,
                    color: textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                title(
                  loading
                      ? '거래의 흐름을 연결하고 있어요'
                      : error != null
                      ? '시세를 연결하지 못했어요'
                      : '거래의 흐름을 살펴보세요',
                  size: 18,
                ),
                const SizedBox(height: 8),
                Text(
                  error ??
                      (loading
                          ? '가격과 이동평균선을 준비합니다.'
                          : '왼쪽에서 종목코드와 진입·청산일을 입력해 주세요.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: error != null ? semanticNeg : textSecondary,
                  ),
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    final recorded = trade != null && trade!.id.isNotEmpty;
    final pnl = recorded ? trade!.pnl : null;
    final metrics = [
      (
        '종가 기준 변화',
        percent(r['closeChange'] as num),
        sign(r['closeChange'] as num),
        '실제 체결 수익률 아님',
      ),
      ('보유기간', '${r['holding']}일', textPrimary, '${r['sessions']}개 거래일 포함'),
      (
        '실제 수익금',
        pnl == null ? '—' : money(pnl > 0 ? pnl : 0),
        pnl == null || pnl <= 0 ? textMuted : semanticPos,
        recorded ? '저장된 총 매도금액 − 총 매수금액' : '저장된 거래를 선택하세요',
      ),
      (
        '실제 손실금',
        pnl == null ? '—' : money(pnl < 0 ? -pnl : 0),
        pnl == null || pnl >= 0 ? textMuted : semanticNeg,
        recorded ? '손실 금액의 절댓값' : '저장된 거래를 선택하세요',
      ),
    ];
    final conditions = box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [eyebrow('진입 당시'), title('상승 추세 조건')],
                ),
              ),
              Text(
                '${r['passed']} / ${r['known']}',
                style: numStyle(size: 20, weight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (final criterion in r['criteria'] as List)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Icon(
                    criterion['ok'] == null
                        ? Icons.help_outline
                        : criterion['ok']
                        ? Icons.check_circle_outline
                        : Icons.remove_circle_outline,
                    size: 18,
                    color: criterion['ok'] == null
                        ? textMuted
                        : criterion['ok'] == true
                        ? semanticPos
                        : semanticNeg,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      criterion['label'] as String,
                      style: const TextStyle(fontSize: 13, color: textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  note(
                    criterion['ok'] == null
                        ? '미확인'
                        : criterion['ok']
                        ? '충족'
                        : '미충족',
                    size: 12,
                  ),
                ],
              ),
            ),
          foot('미너비니의 추세 템플릿 중 가격으로 확인 가능한 7개 조건입니다. RS·VCP·돌파 여부는 판정하지 않습니다.'),
        ],
      ),
    );
    final future = box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [eyebrow('청산 이후'), title('시간이 지난 뒤의 흐름')],
                ),
              ),
              const Icon(Icons.schedule, size: 18, color: textMuted),
            ],
          ),
          const SizedBox(height: 12),
          for (final f in r['future'] as List)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: borderHairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${f['days']}거래일 후',
                          style: const TextStyle(
                            fontSize: 13,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          f['date'] as String? ?? '시세 없음',
                          style: const TextStyle(
                            fontSize: 12,
                            color: textMuted,
                            fontFeatures: appTabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    f['change'] == null ? '—' : percent(f['change'] as num),
                    style: numStyle(
                      size: 20,
                      weight: FontWeight.w500,
                      color: f['change'] == null
                          ? textMuted
                          : sign(f['change'] as num),
                    ),
                  ),
                ],
              ),
            ),
          foot('청산일 종가 대비 변화입니다. 이후 상승이 있었다는 이유만으로 당시 청산이 잘못됐다고 판단하지 않습니다.'),
        ],
      ),
    );
    final code = trade?.code ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (code.isNotEmpty) eyebrow(code, tabular: true),
                  title(r['name'] as String? ?? trade?.ticker ?? '', size: 24),
                  const SizedBox(height: 4),
                  Text(
                    '${trade?.entry ?? ''} — ${trade?.exit ?? ''}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: textSecondary,
                      fontFeatures: appTabular,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            pill('시세 연결 완료'),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (_, c) => equalRows([
            for (final m in metrics)
              box(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.$1,
                      style: const TextStyle(
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            m.$2,
                            style: numStyle(
                              size: 24,
                              weight: FontWeight.w500,
                              color: m.$3,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    note(m.$4, size: 12),
                  ],
                ),
                padding: 16,
              ),
          ], c.maxWidth < 850 ? 2 : 4),
        ),
        const SizedBox(height: 20),
        SitesChart(report: r),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (_, c) => c.maxWidth < 850
              ? Column(
                  children: [conditions, const SizedBox(height: 20), future],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: conditions),
                    const SizedBox(width: 20),
                    Expanded(flex: 10, child: future),
                  ],
                ),
        ),
        const SizedBox(height: 20),
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [eyebrow('복기 메모'), title('이번 거래의 복기 질문')],
                    ),
                  ),
                  const SizedBox(width: 12),
                  pill('가격 데이터 기반'),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (_, c) => Wrap(
                  spacing: 24,
                  runSpacing: 20,
                  children: [
                    for (final n in r['observations'] as List)
                      SizedBox(
                        width: c.maxWidth < 700
                            ? c.maxWidth
                            : (c.maxWidth - 24) / 2,
                        child: Container(
                          padding: const EdgeInsets.only(left: 16),
                          decoration: const BoxDecoration(
                            border: Border(
                              left: BorderSide(color: borderStrong, width: 2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title(n['title'] as String, size: 14),
                              const SizedBox(height: 8),
                              note(n['text'] as String),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        box(
          ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 20),
            shape: const Border(),
            collapsedShape: const Border(),
            iconColor: textSecondary,
            collapsedIconColor: textMuted,
            title: const Text(
              '이 분석으로 알 수 있는 것과 없는 것',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              for (final text in [
                '진입·청산일과 일봉으로 당시 가격 추세를 확인합니다. 실제 체결 수익률, 수수료, 분할매매, 거래 중 실제 최대 수익·손실(MFE·MAE)은 계산하지 않습니다.',
                '구간 최고·최저가 변화는 진입일 종가 대비 중간 거래일의 고가·저가입니다. 진입·청산 당일은 제외합니다. 일봉으로는 장중 가격의 이동 순서를 알 수 없습니다.',
                '거래일이 아닌 진입일은 다음 거래일, 청산일은 이전 거래일에 맞춰 표시합니다. 날짜가 조정되면 차트 아래에 안내합니다.',
                '이동평균선과 추세 조건은 해당 날짜까지의 시세로 계산합니다. 청산 후 결과는 복기용이며 진입 당시의 판단에 사용하지 않습니다. 시세 공급자의 과거 가격 조정 방식에 따라 실제 당시 표시 가격과 차이가 있을 수 있습니다.',
                '한 거래의 결과로 적합한 전략을 확정하지 않습니다.',
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: note(text),
                  ),
                ),
            ],
          ),
          padding: 4,
        ),
      ],
    );
  }
}

class SitesChart extends StatefulWidget {
  final Map<String, dynamic> report;
  const SitesChart({super.key, required this.report});
  @override
  State<SitesChart> createState() => _SitesChartState();
}

class _SitesChartState extends State<SitesChart> {
  int window = 40;
  final averages = <int>{20, 50, 150};
  int? hovered;
  final chartFocus = FocusNode();
  @override
  void dispose() {
    chartFocus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SitesChart old) {
    super.didUpdateWidget(old);
    if (old.report != widget.report) {
      hovered = null;
    }
  }

  Widget swatch(Color color) => Container(width: 12, height: 2, color: color);

  @override
  Widget build(BuildContext context) {
    final r = widget.report, bars = r['bars'] as List;
    final start = math.max(0, (r['entryIndex'] as int) - window),
        end = math.min(bars.length - 1, (r['exitIndex'] as int) + window);
    final b = hovered == null ? null : bars[hovered!];
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title('진입에서 청산까지'),
        const SizedBox(height: 4),
        Text(
          '${r['entry']['date']} 진입 · ${r['exit']['date']} 청산',
          style: const TextStyle(
            fontSize: 13,
            color: textSecondary,
            fontFeatures: appTabular,
          ),
        ),
      ],
    );
    final toggle = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bgDeepest,
        border: Border.all(color: borderHairline),
        borderRadius: BorderRadius.circular(rControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final n in [40, 120])
            TextButton(
              onPressed: () => setState(() {
                window = n;
                hovered = null;
              }),
              style: TextButton.styleFrom(
                backgroundColor: window == n ? bgRaised : Colors.transparent,
                foregroundColor: window == n ? textPrimary : textMuted,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(rSm),
                ),
              ),
              child: Text(
                '앞뒤 $n일',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: window == n ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
    return box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (_, c) => c.maxWidth < 520
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [heading, const SizedBox(height: 12), toggle],
                  )
                : Row(
                    children: [
                      Expanded(child: heading),
                      const SizedBox(width: 16),
                      toggle,
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  swatch(accentMint),
                  const SizedBox(width: 6),
                  const Text(
                    '종가',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
              for (final n in averagesColors.keys)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 28,
                      child: Checkbox(
                        key: ValueKey('ma$n'),
                        value: averages.contains(n),
                        onChanged: (_) => setState(() {
                          averages.contains(n)
                              ? averages.remove(n)
                              : averages.add(n);
                        }),
                        activeColor: accentMint,
                        checkColor: const Color(0xff091f17),
                        side: const BorderSide(color: textMuted, width: 1.5),
                      ),
                    ),
                    const SizedBox(width: 4),
                    swatch(averagesColors[n]!),
                    const SizedBox(width: 6),
                    Text(
                      '$n일',
                      style: const TextStyle(
                        fontSize: 12,
                        color: textSecondary,
                        fontFeatures: appTabular,
                      ),
                    ),
                  ],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accentMint.withValues(alpha: .2),
                      border: Border.all(
                        color: accentMint.withValues(alpha: .5),
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    '보유 구간',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (_, c) {
              void point(Offset p) => setState(
                () => hovered =
                    (start +
                            ((p.dx / c.maxWidth * 960 - 15) /
                                    869 *
                                    (end - start))
                                .round())
                        .clamp(start, end),
              );
              return CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                      setState(
                        () => hovered = ((hovered ?? start) - 1).clamp(
                          start,
                          end,
                        ),
                      ),
                  const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                      setState(
                        () => hovered = ((hovered ?? start) + 1).clamp(
                          start,
                          end,
                        ),
                      ),
                },
                child: Focus(
                  focusNode: chartFocus,
                  child: Semantics(
                    label: '차트 날짜 선택, 좌우 화살표로 이동',
                    slider: true,
                    value: b == null
                        ? '날짜를 선택하세요'
                        : '${b['date']} 종가 ${money(b['close'] as num)}',
                    child: MouseRegion(
                      onHover: (e) => point(e.localPosition),
                      onExit: (_) => setState(() => hovered = null),
                      child: GestureDetector(
                        onTapDown: (e) {
                          chartFocus.requestFocus();
                          point(e.localPosition);
                        },
                        onHorizontalDragUpdate: (e) => point(e.localPosition),
                        child: SizedBox(
                          width: double.infinity,
                          height: math.max(
                            255.0,
                            math.min(430.0, c.maxWidth * 430 / 960),
                          ),
                          child: CustomPaint(
                            key: const ValueKey('sites-price-chart'),
                            painter: SitesPricePainter(
                              r,
                              window: window,
                              averages: Set.of(averages),
                              hovered: hovered,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            b == null
                ? '차트 위에서 날짜별 가격을 확인하세요.'
                : '${b['date']} · 종가 ${money(b['close'] as num)} · 고가 ${money(b['high'] as num? ?? b['close'] as num)} · 저가 ${money(b['low'] as num? ?? b['close'] as num)} · 거래량 ${money(b['volume'] as num).replaceAll('원', '')}주',
            style: const TextStyle(
              fontSize: 12,
              color: textSecondary,
              height: 1.5,
              fontFeatures: appTabular,
            ),
          ),
          if (r['aligned'] == true)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '비거래일 조정: 진입 ${r['entry']['date']} · 청산 ${r['exit']['date']}',
                style: const TextStyle(
                  color: semanticWarn,
                  fontSize: 12,
                  fontFeatures: appTabular,
                ),
              ),
            ),
          const Divider(height: 32, color: borderHairline),
          Wrap(
            spacing: 24,
            runSpacing: 4,
            children: [
              note('${r['source']} · 최신 시세 ${bars.last['date']}', size: 12),
              note('종가는 원 단위 · 거래량은 주 단위', size: 12),
            ],
          ),
        ],
      ),
    );
  }
}
