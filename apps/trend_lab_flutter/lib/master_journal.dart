import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'master_reference.dart';
import 'master_metrics.dart';
import 'trade.dart';
import 'position_risk.dart' show riskValue;
import 'trading_master.dart' show mistakeTags;

class MasterJournalPage extends StatefulWidget {
  final Trade trade;
  final Future<void> Function(Trade) onSave;
  final VoidCallback onBack;
  final ValueChanged<Trade> onEdit;
  final VoidCallback? onPosition;
  const MasterJournalPage({
    super.key,
    required this.trade,
    required this.onSave,
    required this.onBack,
    required this.onEdit,
    this.onPosition,
  });
  @override
  State<MasterJournalPage> createState() => _MasterJournalPageState();
}

class _MasterJournalPageState extends State<MasterJournalPage> {
  late final TextEditingController memo, emotion, discipline;
  late List<String> tags;
  late String baseline;
  bool busy = false, saved = false;
  String? error;
  bool get sample => widget.trade.id.startsWith('DEMO_');
  String get signature => [
    memo.text,
    emotion.text,
    discipline.text,
    tags.join('\u0000'),
  ].join('\u0001');
  @override
  void initState() {
    super.initState();
    final t = widget.trade;
    memo = TextEditingController(text: t.memo);
    emotion = TextEditingController(text: t.extra['emotion'] as String? ?? '');
    discipline = TextEditingController(
      text: t.extra['discipline'] as String? ?? '',
    );
    tags = List<String>.from(t.extra['tags'] as List? ?? []);
    baseline = signature;
    for (final c in [memo, emotion, discipline]) {
      c.addListener(changed);
    }
  }

  void changed() {
    setState(() => saved = false);
  }

  @override
  void dispose() {
    for (final c in [memo, emotion, discipline]) {
      c.removeListener(changed);
      c.dispose();
    }
    super.dispose();
  }

  Future<bool> leave() async {
    if (signature == baseline) return true;
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('저장하지 않은 복기 내용'),
            content: const Text('변경 내용을 저장하지 않고 나갈까요?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('계속 작성'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('나가기'),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
      saved = false;
    });
    final t = widget.trade;
    try {
      await widget.onSave(
        Trade(
          id: t.id,
          ticker: t.ticker,
          code: t.code,
          entry: t.entry,
          exit: t.exit,
          buy: t.buy,
          sell: t.sell,
          memo: memo.text,
          extra: {
            ...t.extra,
            'tags': tags,
            'emotion': emotion.text,
            'discipline': discipline.text,
          },
        ),
      );
      if (mounted) {
        setState(() {
          baseline = signature;
          saved = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trade;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      if (await leave()) {
                        widget.onBack();
                      }
                    },
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('대시보드로 돌아가기'),
            ),
            Text(
              sample
                  ? '샘플 거래 · 저장할 수 없습니다'
                  : signature != baseline
                  ? '저장하지 않은 변경사항'
                  : saved
                  ? '복기 저장 완료'
                  : '대시보드 거래에 연결된 일지',
              style: TextStyle(
                fontSize: 12,
                color: !sample && signature != baseline
                    ? semanticWarn
                    : textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (widget.onPosition != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: OutlinedButton.icon(
              onPressed: widget.onPosition,
              icon: const Icon(Icons.history),
              label: const Text('연결된 체결·손절 이력 보기'),
            ),
          ),
        MasterPanel(
          title: '${t.ticker} 매매일지',
          caption:
              '${t.extra['account_name'] == null ? '' : '${t.extra['account_name']} · '}${t.entry.isEmpty ? '진입일 미입력' : t.entry} · ${t.exit} 청산${holding(t) == null ? '' : ' · ${holding(t)}일 보유'}',
          action: sample || t.extra['risk_cycle_id'] != null
              ? null
              : IconButton(
                  tooltip: '거래 정보 수정',
                  onPressed: () async {
                    if (await leave()) {
                      widget.onEdit(t);
                    }
                  },
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: textMuted,
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: cardGrid([
              MasterCard(label: '매수 금액', value: masterWon(t.buy)),
              MasterCard(label: '매도 금액', value: masterWon(t.sell)),
              MasterCard(
                label: '실현 손익',
                value: '${t.pnl > 0 ? '+' : ''}${masterWon(t.pnl)}',
                color: t.pnl == 0 ? null : masterSign(t.pnl),
              ),
              MasterCard(
                label: '수익률',
                value: masterPct(t.roi),
                color: t.roi == 0 ? null : masterSign(t.roi),
              ),
              MasterCard(
                label: '고정 R 기준 성과',
                value: riskValue(t.extra['final_r']),
                caption: t.extra['initial_r'] == null
                    ? '최초 손절가·수량 기준 정보 부족'
                    : '고정 1R ${masterWon(t.extra['initial_r'] as num)}',
              ),
            ]),
          ),
        ),
        MasterPanel(
          title: '매매 복기',
          caption: '잘한 점과 다음 거래에서 개선할 점을 기록하세요.',
          action: const Icon(
            Icons.menu_book_outlined,
            size: 18,
            color: textMuted,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: memo,
                  enabled: !sample && !busy,
                  maxLines: 9,
                  maxLength: 10000,
                  decoration: const InputDecoration(
                    labelText: '메모 및 상세 복기',
                    hintText: '진입 근거, 청산 이유, 원칙을 지킨 부분과 개선할 점',
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '실수 태그',
                  style: TextStyle(fontSize: 13, color: textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in {...mistakeTags, ...tags})
                      FilterChip(
                        label: Text(tag, style: const TextStyle(fontSize: 12)),
                        selected: tags.contains(tag),
                        onSelected: sample || busy
                            ? null
                            : (v) => setState(() {
                                saved = false;
                                if (v) {
                                  tags.add(tag);
                                } else {
                                  tags.remove(tag);
                                }
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: emotion,
                  enabled: !sample && !busy,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: '심리 상태',
                    hintText: '예: 차분함',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: discipline,
                  enabled: !sample && !busy,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: '규율 준수 여부',
                    hintText: '예: 손절 원칙 준수',
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      error!,
                      style: const TextStyle(color: semanticNeg, fontSize: 13),
                    ),
                  ),
                if (saved)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: semanticPos,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '복기 내용을 저장했습니다.',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: sample || busy ? null : save,
                    icon: const Icon(Icons.check, size: 16),
                    label: Text(
                      busy
                          ? '저장 중…'
                          : sample
                          ? '샘플 거래는 저장할 수 없습니다'
                          : '매매일지 저장',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class MasterTradeForm extends StatefulWidget {
  final Trade? trade;
  final Future<void> Function(Trade)? onDelete;
  final Future<void> Function(Trade)? onSave;
  final Widget? registrationHeader;
  final ValueChanged<bool>? onBusyChanged;
  const MasterTradeForm({
    super.key,
    this.trade,
    this.onDelete,
    this.onSave,
    this.registrationHeader,
    this.onBusyChanged,
  });
  @override
  State<MasterTradeForm> createState() => _MasterTradeFormState();
}

class _MasterTradeFormState extends State<MasterTradeForm> {
  final form = GlobalKey<FormState>();
  late final List<TextEditingController> c;
  late List<String> tags;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final t = widget.trade;
    final today = DateTime.now()
        .toUtc()
        .add(const Duration(hours: 9))
        .toIso8601String()
        .substring(0, 10);
    c = [
      t?.ticker ?? '',
      t?.entry ?? today,
      t?.exit ?? today,
      t?.buy.toString() ?? '',
      t?.sell.toString() ?? '',
      t?.memo ?? '',
      t?.code ?? '',
    ].map((s) => TextEditingController(text: s)).toList();
    tags = List<String>.from(t?.extra['tags'] as List? ?? []);
  }

  @override
  void dispose() {
    for (final x in c) {
      x.dispose();
    }
    super.dispose();
  }

  bool date(String s) {
    final d = DateTime.tryParse(s);
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
        d != null &&
        d.toIso8601String().substring(0, 10) == s;
  }

  Widget field(int i, String label) => TextFormField(
    controller: c[i],
    enabled: !busy,
    maxLines: i == 5 ? 3 : 1,
    maxLength: i == 5 ? 10000 : null,
    keyboardType: i == 3 || i == 4
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() {}),
    validator: (s) {
      final v = s?.trim() ?? '';
      if (i == 0 && (v.isEmpty || v.length > 100)) return '종목명을 입력하세요.';
      if (i == 1 && v.isNotEmpty && !date(v) || i == 2 && !date(v)) {
        return '올바른 날짜를 입력하세요.';
      }
      if (i == 2 && c[1].text.isNotEmpty && v.compareTo(c[1].text.trim()) < 0) {
        return '청산일은 진입일 이후여야 합니다.';
      }
      if (i == 3 || i == 4) {
        final n = double.tryParse(v);
        if (n == null ||
            !n.isFinite ||
            n < 0 ||
            n > 1e15 ||
            (i == 3 && n == 0)) {
          return '올바른 금액을 입력하세요.';
        }
      }
      if (i == 6 && v.isNotEmpty && !RegExp(r'^\d{6}$').hasMatch(v)) {
        return '6자리 종목코드를 입력하세요.';
      }
      return null;
    },
  );
  @override
  Widget build(BuildContext context) {
    final buy = double.tryParse(c[3].text) ?? 0,
        sell = double.tryParse(c[4].text) ?? 0,
        pnl = sell - buy;
    return AlertDialog(
      title:
          widget.registrationHeader ??
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '거래 입력',
                style: TextStyle(color: textMuted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(widget.trade == null ? '새 거래 등록' : '거래 수정'),
              const SizedBox(height: 8),
              muted('매매의 결과와 과정을 함께 기록하세요.'),
            ],
          ),
      content: SizedBox(
        width: 570,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                field(0, '종목명'),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: field(1, '매수 진입일 (선택)')),
                    const SizedBox(width: 12),
                    Expanded(child: field(2, '매도 청산일')),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: field(3, '총 매수금액 (원)')),
                    const SizedBox(width: 12),
                    Expanded(child: field(4, '총 매도금액 (원)')),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: bgRaised,
                    border: Border.all(color: borderHairline),
                    borderRadius: BorderRadius.circular(rControl),
                  ),
                  child: Text(
                    '실현 손익 ${masterWon(pnl)} · 수익률 ${masterPct(buy > 0 ? pnl / buy * 100 : 0)}',
                    style: TextStyle(
                      color: pnl == 0 ? textSecondary : masterSign(pnl),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      fontFeatures: appTabular,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  '실수 태그',
                  style: TextStyle(fontSize: 13, color: textSecondary),
                ),
                muted('정상 거래라면 선택하지 마세요.', size: 12),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in {...mistakeTags, ...tags})
                      FilterChip(
                        label: Text(tag, style: const TextStyle(fontSize: 12)),
                        selected: tags.contains(tag),
                        onSelected: (v) => setState(() {
                          if (v) {
                            tags.add(tag);
                          } else {
                            tags.remove(tag);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                field(5, '복기 메모'),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: muted('종목코드 (차트 복기 시 선택 입력)', size: 12),
                  children: [field(6, '6자리 종목코드')],
                ),
                if (error != null)
                  Text(
                    error!,
                    style: const TextStyle(color: semanticNeg, fontSize: 13),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (widget.trade != null && widget.onDelete != null)
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.onDelete!(widget.trade!);
            },
            child: const Text('삭제', style: TextStyle(color: semanticNeg)),
          ),
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () async {
                  if (!form.currentState!.validate()) return;
                  final t = widget.trade;
                  final value = Trade(
                    id: t?.id ?? '',
                    ticker: c[0].text.trim(),
                    code: c[6].text.trim(),
                    entry: c[1].text.trim(),
                    exit: c[2].text.trim(),
                    buy: double.parse(c[3].text),
                    sell: double.parse(c[4].text),
                    memo: c[5].text,
                    extra: {...t?.extra ?? {}, 'tags': tags},
                  );
                  if (widget.onSave == null) {
                    Navigator.pop(context, value);
                    return;
                  }
                  widget.onBusyChanged?.call(true);
                  setState(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    await widget.onSave!(value);
                  } catch (e) {
                    if (mounted) {
                      setState(
                        () => error = e.toString().replaceFirst(
                          'Exception: ',
                          '',
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                    widget.onBusyChanged?.call(false);
                  }
                },
          icon: const Icon(Icons.check, size: 16),
          label: Text(busy ? '저장 중…' : '거래 저장'),
        ),
      ],
    );
  }
}
