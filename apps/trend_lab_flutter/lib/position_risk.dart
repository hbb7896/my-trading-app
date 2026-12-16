import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'app_theme.dart';
import 'master_reference.dart';
import 'capital_accounts.dart';
import 'trade_registration.dart';
import 'trade.dart';

const riskAssumption =
    '계획상 보호 수익은 지정 손절가에 체결된다는 가정에 따른 예상값입니다. 갭하락, 슬리피지, 거래정지 등으로 실제 결과는 달라질 수 있습니다.';
String riskValue(dynamic n, [String unit = 'R']) =>
    n == null ? '기준 정보 부족' : '${(n as num).toStringAsFixed(2)}$unit';

/// Body figure line with tabular digits so R/CR/E values align.
Widget figure(String text, {Color color = textPrimary}) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: Text(
    text,
    style: TextStyle(
      fontSize: 13,
      color: color,
      height: 1.5,
      fontFeatures: appTabular,
    ),
  ),
);

/// Advisory warning; the text itself is rendered verbatim.
Widget warningRow(String text) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 2),
        child: Icon(
          Icons.warning_amber_outlined,
          size: 16,
          color: semanticWarn,
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            color: semanticWarn,
            fontSize: 13,
            height: 1.5,
            fontFeatures: appTabular,
          ),
        ),
      ),
    ],
  ),
);

class PositionRiskWorkspace extends StatefulWidget {
  final TradingApi? api;
  final bool statisticsOnly;
  final int legacyCount;
  final String? initialCycleId;
  final ValueChanged<Trade>? onCompleted;
  const PositionRiskWorkspace({
    super.key,
    this.api,
    this.statisticsOnly = false,
    this.legacyCount = 0,
    this.initialCycleId,
    this.onCompleted,
  });
  @override
  State<PositionRiskWorkspace> createState() => _PositionRiskWorkspaceState();
}

class _PositionRiskWorkspaceState extends State<PositionRiskWorkspace>
    with WidgetsBindingObserver {
  Map<String, dynamic>? data;
  String? selected, error, selectedAccount;
  bool busy = false;
  Timer? refreshTimer;
  @override
  void initState() {
    super.initState();
    selected = widget.initialCycleId;
    widget.api?.addListener(changed);
    WidgetsBinding.instance.addObserver(this);
    refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => load());
    load();
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.api?.removeListener(changed);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      load();
    }
  }

  void changed() {
    load();
  }

  Future<void> load() async {
    if (widget.api == null) return;
    try {
      final result = Map<String, dynamic>.from(
        await widget.api!.request('/api/positions'),
      );
      if (mounted) {
        setState(() {
          data = result;
          final requested = (result['cycles'] as List)
              .cast<Map<String, dynamic>>()
              .where((c) => c['id'] == widget.initialCycleId)
              .firstOrNull;
          selectedAccount ??= requested != null
              ? requested['accountId'] as String? ?? 'legacy'
              : (result['accounts'] as List? ?? []).isEmpty
              ? 'legacy'
              : 'isa';
          error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> input(
    String title,
    Map<String, String> fields,
    Future<void> Function(Map<String, String>) submit,
  ) async {
    final controllers = fields.map(
      (k, v) => MapEntry(k, TextEditingController(text: v)),
    );
    bool saving = false;
    String? problem;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in controllers.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        controller: entry.value,
                        enabled: !saving,
                        decoration: InputDecoration(labelText: entry.key),
                        keyboardType:
                            entry.key.contains('수량') ||
                                entry.key.contains('가격') ||
                                entry.key.contains('손절') ||
                                entry.key.contains('수수료')
                            ? const TextInputType.numberWithOptions(
                                decimal: true,
                              )
                            : TextInputType.text,
                      ),
                    ),
                  if (problem != null)
                    Text(
                      problem!,
                      style: const TextStyle(color: semanticNeg, fontSize: 13),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialog(() => saving = true);
                      try {
                        await submit(
                          controllers.map((k, v) => MapEntry(k, v.text.trim())),
                        );
                        if (context.mounted) Navigator.pop(context);
                      } catch (e) {
                        if (context.mounted) {
                          setDialog(() {
                            problem = e.toString().replaceFirst(
                              'Exception: ',
                              '',
                            );
                            saving = false;
                          });
                        }
                      }
                    },
              child: Text(saving ? '저장 중…' : '저장'),
            ),
          ],
        ),
      ),
    );
    // Controllers are disposed after the dialog route has finished its exit animation.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final c in controllers.values) {
      c.dispose();
    }
  }

  Future<void> action(
    Map<String, dynamic>? cycle,
    String type,
    Map<String, dynamic> values,
  ) async {
    final actionId =
        values['actionId'] ?? 'A_${DateTime.now().microsecondsSinceEpoch}';
    final id = cycle?['id'] ?? 'C_$actionId';
    setState(() => busy = true);
    try {
      await widget.api!.request(
        '/api/positions/$id/action',
        method: 'POST',
        body: {
          'type': type,
          'actionId': actionId,
          'version': cycle?['version'] ?? 0,
          'at': DateTime.now().toUtc().toIso8601String(),
          ...values,
        },
      );
      selected = id;
      await load();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> buy(Map<String, dynamic>? cycle) async {
    if (cycle == null) {
      final result = await showDialog<TradeRegistrationResult>(
        context: context,
        barrierDismissible: false,
        builder: (_) => TradeRegistrationDialog(
          api: widget.api!,
          initialAccountId: selectedAccount == 'legacy'
              ? null
              : selectedAccount,
        ),
      );
      if (!mounted || result == null) return;
      if (result.cycleId != null) {
        setState(() {
          selected = result.cycleId;
          selectedAccount = result.accountId;
        });
      }
      if (result.completed != null) widget.onCompleted?.call(result.completed!);
      await load();
      return;
    }
    final accountId = cycle['accountId'] ?? selectedAccount;
    final account = (data?['accounts'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['id'] == accountId)
        .firstOrNull;
    if (account != null) {
      if (account['plan'] == null && cycle['capitalPlan'] == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('먼저 계좌 기준 자금을 설정하세요.')));
        return;
      }
      showDialog<void>(
        context: context,
        builder: (_) => CapitalBuyDialog(
          api: widget.api!,
          account: account,
          cycle: cycle,
          onSave: (values) => action(cycle, 'buy', values),
        ),
      );
      return;
    }
    input(
      '추가 매수 체결',
      {
        '주문 ID (중복 방지)': 'A_${DateTime.now().microsecondsSinceEpoch}',
        '매수 가격': '',
        '매수 수량': '',
        '손절가 (없으면 기준 정보 부족)': '',
        '수수료': '0',
        '체결 일시 (시간대 포함)': DateTime.now().toUtc().toIso8601String(),
        '매수 사유': '',
      },
      (v) => action(cycle, 'buy', {
        'actionId': v['주문 ID (중복 방지)'],
        'price': v['매수 가격'],
        'quantity': v['매수 수량'],
        'stop': v['손절가 (없으면 기준 정보 부족)'],
        'fee': v['수수료'],
        'at': v['체결 일시 (시간대 포함)'],
        'memo': v['매수 사유'],
      }),
    );
  }

  void sell(Map<String, dynamic> c) {
    final lots = (c['lots'] as List)
        .where((l) => (l['remaining'] as num) > 0)
        .toList();
    input(
      '차수별 매도 배분',
      {
        '주문 ID (중복 방지)': 'A_${DateTime.now().microsecondsSinceEpoch}',
        '매도 가격': '',
        '수수료': '0',
        '체결 일시 (시간대 포함)': DateTime.now().toUtc().toIso8601String(),
        for (int i = 0; i < lots.length; i++)
          '${i + 1}차 매도 수량 (보유 ${lots[i]['remaining']})': '0',
      },
      (v) => action(c, 'sell', {
        'actionId': v['주문 ID (중복 방지)'],
        'price': v['매도 가격'],
        'fee': v['수수료'],
        'at': v['체결 일시 (시간대 포함)'],
        'allocations': [
          for (int i = 0; i < lots.length; i++)
            if (num.tryParse(
                  v['${i + 1}차 매도 수량 (보유 ${lots[i]['remaining']})'] ?? '',
                ) !=
                0)
              {
                'lotId': lots[i]['id'],
                'quantity': v['${i + 1}차 매도 수량 (보유 ${lots[i]['remaining']})'],
              },
        ],
      }),
    );
  }

  void settings() {
    final r = Map<String, dynamic>.from(data!['rules']);
    if (selectedAccount != 'legacy') {
      input(
        '수익보호 경고 · E/CR 기준은 계좌 자금에서 자동 계산',
        {
          '보호 조건 시작 R': '${r['protectAtR']}',
          '최소 보호 수익 R': '${r['minProtectedR']}',
        },
        (v) async {
          await widget.api!.request(
            '/api/positions/rules',
            method: 'PUT',
            body: {
              ...r,
              'protectAtR': v['보호 조건 시작 R'],
              'minProtectedR': v['최소 보호 수익 R'],
            },
          );
          await load();
        },
      );
      return;
    }
    input(
      '실험용 위험 규칙 · 책의 공식 기준이 아닙니다',
      {
        '최대 E': '${r['maxE']}',
        '최대 CR': '${r['maxCR']}',
        '보호 조건 시작 R': '${r['protectAtR']}',
        '최소 보호 수익 R': '${r['minProtectedR']}',
        '초기 위험 한도 (%)': '${r['initialRiskPercent']}',
        '계좌 평가액 (선택)': '${r['accountValue']}',
      },
      (v) async {
        await widget.api!.request(
          '/api/positions/rules',
          method: 'PUT',
          body: {
            ...r,
            'maxE': v['최대 E'],
            'maxCR': v['최대 CR'],
            'protectAtR': v['보호 조건 시작 R'],
            'minProtectedR': v['최소 보호 수익 R'],
            'initialRiskPercent': v['초기 위험 한도 (%)'],
            'accountValue': v['계좌 평가액 (선택)'],
          },
        );
        await load();
      },
    );
  }

  Widget panel(String title, Widget body, {String? caption}) => MasterPanel(
    title: title,
    caption: caption,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: body,
    ),
  );
  Widget stats() {
    final account = (data!['accounts'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['id'] == selectedAccount)
        .firstOrNull;
    final s = Map<String, dynamic>.from(
      account?['statistics'] ?? data!['statistics'],
    );
    Widget comparison(String title, Map v) => panel(
      title,
      figure(
        '${v['count']}건 · 평균 ${riskValue(v['averageR'])} · 누적 ${riskValue(v['totalR'])}',
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel(
          account == null ? '기존 R 기준 성과' : '${account['name']} · R 성과',
          muted(
            '전량 청산되고 R 기준이 확정된 사이클만 집계합니다. 손익 0인 거래는 전체 건수에 포함하며 승리·패배에는 포함하지 않습니다. 기대값은 승률 × 평균 수익 R − 패배율 × 평균 손실 R 절댓값입니다. ${account == null ? '기존 최초 진입 기준 기록' : '${account['name']} 계좌 기록'}만 집계합니다. 미분류 과거 거래 ${widget.legacyCount}건은 계좌별 통계에 임의로 배정하지 않습니다.',
          ),
        ),
        cardGrid([
          MasterCard(label: '종료 거래', value: '${s['count']}건'),
          MasterCard(label: '총 누적 R', value: riskValue(s['totalR'])),
          MasterCard(label: '평균 거래 R', value: riskValue(s['averageR'])),
          MasterCard(label: '기대값', value: riskValue(s['expectancy'])),
          MasterCard(label: '평균 수익 R', value: riskValue(s['averageWinR'])),
          MasterCard(label: '평균 손실 R', value: riskValue(s['averageLossR'])),
          MasterCard(label: '승률', value: riskValue(s['winRate'], '%')),
          MasterCard(label: '손익 0', value: '${s['breakeven']}건'),
        ]),
        comparison('피라미딩 거래', s['pyramiding'] as Map),
        comparison('단일 진입 거래', s['single'] as Map),
        panel(
          '거래별 확정 R',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in s['rows'] as List)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: borderHairline)),
                  ),
                  child: Text(
                    '${row['ticker']} · ${riskValue(row['realizedR'])} · ${row['pyramiding'] == true ? '피라미딩' : '단일 진입'}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontFeatures: appTabular,
                    ),
                  ),
                ),
              if ((s['rows'] as List).isEmpty)
                muted('아직 R 기준이 있는 종료 거래가 없습니다.'),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.api == null) {
      return panel(
        'R·CR·E 포지션 관리',
        muted(
          '본인 계정으로 로그인하면 실제 체결을 기록할 수 있습니다. 기존 거래는 최초 손절가·수량이 없어 기준 정보 부족으로 표시합니다.',
        ),
      );
    }
    if (data == null) {
      return panel(
        '포지션 저장소',
        Column(
          children: [
            if (error == null)
              const LinearProgressIndicator()
            else
              Text(
                error!,
                style: const TextStyle(color: semanticNeg, fontSize: 13),
              ),
            TextButton(onPressed: load, child: const Text('다시 불러오기')),
          ],
        ),
      );
    }
    final allAccounts = (data!['accounts'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final cycles = (data!['cycles'] as List)
        .cast<Map<String, dynamic>>()
        .where(
          (c) => selectedAccount == 'legacy'
              ? c['accountId'] == null
              : c['accountId'] == selectedAccount,
        )
        .toList();
    final c =
        cycles.where((c) => c['id'] == selected).firstOrNull ??
        cycles.where((c) => c['closed'] == false).firstOrNull ??
        cycles.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (allAccounts.isNotEmpty) ...[
          MasterPanel(
            title: '계좌 자금 · 자동 계산',
            caption: '계좌마다 금액만 설정하고 같은 25%·5%·4유닛 규칙을 사용합니다.',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in allAccounts)
                        ChoiceChip(
                          label: Text(a['name'] as String),
                          selected: selectedAccount == a['id'],
                          onSelected: (_) => setState(() {
                            selectedAccount = a['id'] as String;
                            selected = null;
                          }),
                        ),
                      if ((data!['unassignedCycles'] as num? ?? 0) > 0)
                        ChoiceChip(
                          label: const Text('기존 미분류'),
                          selected: selectedAccount == 'legacy',
                          onSelected: (_) => setState(() {
                            selectedAccount = 'legacy';
                            selected = null;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final a in allAccounts.where(
                    (a) => a['id'] == selectedAccount,
                  ))
                    if (a['plan'] != null) ...[
                      figure(
                        '${a['name']} · 기준 자금 ${planWon(a['plan']['capital'] as num)}',
                      ),
                      figure(
                        '1E ${planWon(a['plan']['oneE'] as num)} · 1R ${planWon(a['plan']['oneR'] as num)}',
                      ),
                      figure(
                        '1유닛 ${planWon(a['plan']['unitBudget'] as num)} · 유닛 위험 ${planWon(a['plan']['unitRisk'] as num)}',
                      ),
                      muted('최초 1유닛=0.25E · 기본 위험 0.25R · 종목당 최대 4유닛=1E'),
                    ],
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('계좌별 금액 설정'),
                    initiallyExpanded: allAccounts.every(
                      (a) => a['plan'] == null,
                    ),
                    children: [
                      CapitalAccountsPanel(
                        key: ValueKey(
                          allAccounts.map((a) => a['capital']).join('|'),
                        ),
                        api: widget.api!,
                        accounts: allAccounts,
                        onSaved: load,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          panel(
            '전체 계좌 위험 · 기록된 포지션 기준',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                figure('전체 기준 자금 ${planWon(data!['totalCapital'] as num)}'),
                figure(
                  '현재 손절 위험 ${data!['totalRiskAmount'] == null ? '기준 정보 부족' : planWon(data!['totalRiskAmount'] as num)}',
                ),
                figure(
                  '예상 수익 반납 ${data!['totalGivebackAmount'] == null ? '기준 정보 부족' : planWon(data!['totalGivebackAmount'] as num)}',
                ),
                muted(
                  '계좌별 R은 서로 금액이 다르므로 합산하지 않습니다. 계좌 미분류 사이클 ${data!['unassignedCycles']}건은 전체 합산에서 제외합니다.',
                ),
              ],
            ),
          ),
        ],
        if (widget.statisticsOnly)
          stats()
        else ...[
          panel(
            '포지션 · R / CR / E',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                muted(
                  '계좌 자금 기준 1R·1E는 매매 시작 시 고정됩니다. E는 잔여 매입금액 기준이며 현재가는 직접 입력한 관측값입니다. 기존 미분류 매매는 종전 기준을 유지합니다.',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: busy ? null : () => buy(null),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('거래 등록'),
                    ),
                    OutlinedButton(
                      onPressed: settings,
                      child: Text(
                        selectedAccount == 'legacy' ? '위험 규칙' : '수익보호 경고',
                      ),
                    ),
                    TextButton(onPressed: load, child: const Text('새로고침')),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('위험 경고 사용 (주문을 막지 않습니다)'),
                  value: data!['rules']['enabled'] == true,
                  onChanged: (value) async {
                    try {
                      await widget.api!.request(
                        '/api/positions/rules',
                        method: 'PUT',
                        body: {
                          ...Map<String, dynamic>.from(data!['rules']),
                          'enabled': value,
                        },
                      );
                      await load();
                    } catch (e) {
                      if (mounted) setState(() => error = e.toString());
                    }
                  },
                ),
                if (error != null)
                  Text(
                    error!,
                    style: const TextStyle(color: semanticNeg, fontSize: 13),
                  ),
                for (final row in cycles)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(rControl),
                    ),
                    selected: row['id'] == c?['id'],
                    selectedColor: textPrimary,
                    selectedTileColor: bgRaised,
                    title: Text(
                      '${row['ticker']} · ${row['closed'] == true ? '청산 완료' : '보유 중'}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      '${row['events'][0]['at']} · ${row['quantity']}주 · ${riskValue(row['totalR'])}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: textMuted,
                        fontFeatures: appTabular,
                      ),
                    ),
                    onTap: () => setState(() => selected = row['id'] as String),
                  ),
                if (cycles.isEmpty)
                  muted('기존 청산 거래는 임의 변환하지 않습니다. 새 매매의 최초 체결부터 기록하세요.'),
              ],
            ),
          ),
          if (c != null) ...[
            if (c['capitalPlan'] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: muted(
                  '${c['accountName']} · 이 매매의 고정 기준 자금 ${planWon(c['capitalPlan']['capital'] as num)} · 1E ${planWon(c['capitalPlan']['oneE'] as num)}',
                ),
              ),
            cardGrid([
              for (final entry in <String, dynamic>{
                '고정 1R 기준': c['initialR'] == null
                    ? '기준 정보 부족'
                    : masterWon(c['initialR'] as num),
                '현재 CR': riskValue(c['cr'], ' CR'),
                '현재 E': riskValue(c['e'], ' E'),
                '실현손익': riskValue(c['realizedR']),
                '미실현손익': riskValue(c['unrealizedR']),
                '총손익': riskValue(c['totalR']),
                '계획상 보호 수익': riskValue(c['protectedR']),
                '예상 반납': riskValue(c['givebackR']),
              }.entries)
                MasterCard(label: entry.key, value: entry.value as String),
            ]),
            panel(
              '수익 보호 · 현재 ${masterWon(c['mark'] as num)}',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  figure(
                    '현재 총손익 ${masterWon(c['total'] as num)} · 손절 시 예상 최종 손익 ${c['protected'] == null ? '기준 정보 부족' : masterWon(c['protected'] as num)}',
                  ),
                  figure(
                    '예상 반납액 ${c['giveback'] == null ? '기준 정보 부족' : masterWon(c['giveback'] as num)} · 반납률 ${riskValue(c['givebackPercent'], '%')}',
                  ),
                  figure(
                    '관측 최고 총손익 ${masterWon(c['peak'] as num)} · 최근 추가 매수 이후 최고 ${c['pyramidPeak'] == null ? '없음' : masterWon(c['pyramidPeak'] as num)}',
                  ),
                  figure(
                    '최고 총손익 대비 현재 반납률 ${riskValue(c['peakGivebackPercent'], '%')}',
                  ),
                  const SizedBox(height: 8),
                  muted(
                    '최고 손익은 입력·저장된 주가 관측값에 한정됩니다. CR=0이어도 평가수익 반납 위험은 남습니다.',
                  ),
                  muted(riskAssumption),
                  for (final warning in c['warnings'] as List)
                    warningRow('$warning'),
                  if (c['closed'] == false) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => input(
                                  '현재가 관측 기록',
                                  {'현재 가격': '${c['mark']}'},
                                  (v) =>
                                      action(c, 'mark', {'price': v['현재 가격']}),
                                ),
                          child: const Text('현재가 갱신'),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : () => buy(c),
                          child: const Text('추가 매수 체결'),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : () => sell(c),
                          child: const Text('차수별 매도'),
                        ),
                      ],
                    ),
                  ],
                  if (c['closed'] == true)
                    muted(
                      '최종 청산 기록이 거래 목록과 매매일지에 자동 연결됐습니다. 재진입은 새 매매 사이클로 등록하세요.',
                    ),
                ],
              ),
            ),
            panel(
              '매수 차수별 관리',
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final l in c['lots'] as List)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${(c['lots'] as List).indexOf(l) + 1}차 · ${l['at']}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              fontFeatures: appTabular,
                            ),
                          ),
                          const SizedBox(height: 4),
                          figure(
                            '매수가 ${masterWon(l['price'] as num)} · 최초 ${l['initialQuantity']}주 / 잔여 ${l['remaining']}주',
                          ),
                          figure(
                            '손절 ${l['stop'] == null ? '미입력' : masterWon(l['stop'] as num)} · ${riskValue(l['cr'], ' CR')}',
                          ),
                          figure(
                            '실현 ${masterWon(l['realized'] as num)} · 미실현 ${masterWon(l['unrealized'] as num)} (차수 손익은 수수료 전)',
                          ),
                          if ('${l['memo']}'.isNotEmpty) muted('${l['memo']}'),
                          for (final h in l['history'] as List)
                            muted(
                              '${h['at']} · 손절 ${h['from'] ?? '미입력'} → ${h['to']}',
                            ),
                          if ((l['remaining'] as num) > 0)
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => input(
                                      '차수 손절가 변경',
                                      {'새 손절가': '${l['stop'] ?? ''}'},
                                      (v) => action(c, 'stop', {
                                        'lotId': l['id'],
                                        'stop': v['새 손절가'],
                                      }),
                                    ),
                              child: const Text('손절가 변경'),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (c['closed'] == false)
              PyramidSimulator(
                key: ValueKey('${c['id']}_${c['version']}'),
                api: widget.api!,
                cycle: c,
              ),
            panel(
              '체결·변경 이력',
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final e in c['events'] as List)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: borderHairline),
                        ),
                      ),
                      child: Text(
                        '${e['at']} · ${{'buy': '매수', 'sell': '매도', 'stop': '손절 변경', 'mark': '현재가 관측'}[e['type']]}${e['price'] == null ? '' : ' · ${e['price']}원'}${e['quantity'] == null ? '' : ' · ${e['quantity']}주'}${e['allocations'] == null ? '' : ' · 차수별 배분 ${e['allocations']}'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFeatures: appTabular,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          stats(),
        ],
      ],
    );
  }
}

class PyramidSimulator extends StatefulWidget {
  final TradingApi api;
  final Map<String, dynamic> cycle;
  const PyramidSimulator({super.key, required this.api, required this.cycle});
  @override
  State<PyramidSimulator> createState() => _PyramidSimulatorState();
}

class _PyramidSimulatorState extends State<PyramidSimulator> {
  final price = TextEditingController(),
      quantity = TextEditingController(),
      stop = TextEditingController();
  final Map<String, TextEditingController> stops = {};
  Timer? timer;
  int requestId = 0;
  Map<String, dynamic>? result;
  String? error;
  @override
  void initState() {
    super.initState();
    for (final l in widget.cycle['lots'] as List) {
      if ((l['remaining'] as num) > 0) {
        stops[l['id'] as String] = TextEditingController(
          text: '${l['stop'] ?? ''}',
        );
      }
    }
    for (final c in [price, quantity, stop, ...stops.values]) {
      c.addListener(update);
    }
  }

  void update() {
    timer?.cancel();
    requestId++;
    setState(() => result = null);
    timer = Timer(const Duration(milliseconds: 300), calculate);
  }

  Future<void> calculate() async {
    if ([price, quantity, stop].any((c) => c.text.isEmpty)) return;
    final id = ++requestId;
    try {
      final value = await widget.api.request(
        '/api/positions/${widget.cycle['id']}/simulate',
        method: 'POST',
        body: {
          'price': price.text,
          'quantity': quantity.text,
          'stop': stop.text,
          'stops': [
            for (final s in stops.entries)
              if (s.value.text.isNotEmpty)
                {'lotId': s.key, 'stop': s.value.text},
          ],
        },
      );
      if (mounted && id == requestId) {
        setState(() {
          result = Map<String, dynamic>.from(value);
          error = null;
        });
      }
    } catch (e) {
      if (mounted && id == requestId) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final c in [price, quantity, stop, ...stops.values]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MasterPanel(
    title: '추가 매수 전 위험 시뮬레이터',
    caption: '가상 계산만 수행하며 체결과 손절가는 저장하지 않습니다. 추가 매수가를 시나리오 현재가로 가정합니다.',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final e in {
            '예상 추가 매수가': price,
            '추가 수량': quantity,
            '추가 물량 손절가': stop,
            ...{
              for (final s in stops.entries)
                '기존 ${(widget.cycle['lots'] as List).indexWhere((l) => l['id'] == s.key) + 1}차 손절 변경안':
                    s.value,
            },
          }.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: e.value,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: e.key),
              ),
            ),
          if (error != null)
            Text(
              error!,
              style: const TextStyle(color: semanticNeg, fontSize: 13),
            ),
          if (result != null) ...[
            for (final label in ['after', 'reduced'])
              if (result![label] != null)
                Builder(
                  builder: (context) {
                    final a = result![label] as Map,
                        b = result!['before'] as Map;
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: bgRaised,
                        border: Border.all(color: borderHairline),
                        borderRadius: BorderRadius.circular(rControl),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label == 'after' ? '입력 수량 추가 시' : '추가 수량 절반으로 줄이면',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          figure(
                            'E ${riskValue(b['e'], '')} → ${riskValue(a['e'], '')} · CR ${riskValue(b['cr'], '')} → ${riskValue(a['cr'], '')}',
                          ),
                          figure(
                            '현재 총손익 ${riskValue(b['totalR'])} → 추가 후 ${riskValue(a['totalR'])}',
                          ),
                          figure(
                            '손절 시 최종 ${riskValue(a['protectedR'])} · 예상 반납 ${a['giveback'] == null ? '정보 부족' : masterWon(a['giveback'] as num)} (${riskValue(a['givebackPercent'], '%')})',
                          ),
                          figure(
                            '전체 매수 누계 ${masterWon(a['totalInvested'] as num)} · 평가금액 ${masterWon(a['marketValue'] as num)} · 계좌 비중 ${riskValue(a['accountPercent'], '%')}',
                          ),
                          for (final w in a['warnings'] as List)
                            warningRow('$w'),
                        ],
                      ),
                    );
                  },
                ),
            muted('경고는 의사결정 참고용이며 실제 매수를 금지하지 않습니다.'),
          ],
          muted(riskAssumption),
        ],
      ),
    ),
  );
}
