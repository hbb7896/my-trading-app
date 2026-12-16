import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'master_metrics.dart';
import 'trade.dart';
import 'trading_master.dart' show masterSections;

const masterMint = accentMint,
    masterRed = semanticNeg,
    masterMuted = textMuted,
    masterBorder = borderHairline,
    masterPanel = bgSurface;
String masterWon(num n) =>
    '${n < 0 ? '−' : ''}${n.abs().round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}원';
String masterPct(num n) => '${n > 0 ? '+' : ''}${n.toStringAsFixed(2)}%';
Color masterSign(num n) => signedColor(n);

/// Quiet supporting text. 13px and above reads as secondary copy,
/// smaller sizes read as captions.
Widget muted(String s, {double size = 13}) => Text(
  s,
  style: TextStyle(
    color: size >= 13 ? textSecondary : textMuted,
    fontSize: size,
    height: 1.5,
  ),
);

class MasterPanel extends StatelessWidget {
  final String title;
  final String? caption;
  final Widget child;
  final Widget? action;
  const MasterPanel({
    super.key,
    required this.title,
    required this.child,
    this.caption,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    decoration: BoxDecoration(
      color: bgSurface,
      border: Border.all(color: borderHairline),
      borderRadius: BorderRadius.circular(rCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    if (caption != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: muted(caption!, size: 12),
                      ),
                  ],
                ),
              ),
              if (action != null) ...[const SizedBox(width: 12), action!],
            ],
          ),
        ),
        Material(color: Colors.transparent, child: child),
      ],
    ),
  );
}

class MasterCard extends StatelessWidget {
  final String label, value, caption;

  /// Kept for compatibility; stat cards do not render decorative icons.
  final IconData? icon;
  final Color? color;
  const MasterCard({
    super.key,
    required this.label,
    required this.value,
    this.caption = '',
    this.icon,
    this.color,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: bgSurface,
      border: Border.all(color: borderHairline),
      borderRadius: BorderRadius.circular(rCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: textSecondary),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: numStyle(
                  size: 26,
                  weight: FontWeight.w500,
                  color: color ?? textPrimary,
                ),
              ),
            ),
          ),
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 12,
              color: textMuted,
              height: 1.5,
              fontFeatures: appTabular,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Lays cards out in rows of equal height.
Widget cardGrid(List<Widget> cards) => LayoutBuilder(
  builder: (context, c) {
    if (cards.isEmpty) return const SizedBox.shrink();
    final count = c.maxWidth < 660 ? 2 : math.min(4, cards.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int start = 0; start < cards.length; start += count) ...[
            if (start > 0) const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < count; i++) ...[
                    if (i > 0) const SizedBox(width: 16),
                    Expanded(
                      child: start + i < cards.length
                          ? cards[start + i]
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  },
);
Widget pair(Widget a, Widget b, {double left = 1.45}) => LayoutBuilder(
  builder: (context, c) => c.maxWidth < 750
      ? Column(children: [a, b])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: (left * 100).round(), child: a),
            const SizedBox(width: 20),
            Expanded(flex: 100, child: b),
          ],
        ),
);

class ReferenceMaster extends StatelessWidget {
  final List<Trade> trades;
  final int section, days;
  final bool demo, loading, connected;
  final String? error;
  final String query;
  final ValueChanged<int> onSection, onDays;
  final ValueChanged<String> onSearch;
  final VoidCallback onNew, onImport, onExport, onRefresh, onSettings, onReal;
  final ValueChanged<Trade> onJournal, onEdit;
  final Widget? journal, positionView, openPositions;
  const ReferenceMaster({
    super.key,
    required this.trades,
    required this.section,
    required this.days,
    required this.demo,
    required this.loading,
    required this.connected,
    this.error,
    required this.query,
    required this.onSection,
    required this.onDays,
    required this.onSearch,
    required this.onNew,
    required this.onImport,
    required this.onExport,
    required this.onRefresh,
    required this.onSettings,
    required this.onReal,
    required this.onJournal,
    required this.onEdit,
    this.journal,
    this.positionView,
    this.openPositions,
  });
  static const icons = [
    Icons.dashboard_outlined,
    Icons.calendar_month_outlined,
    Icons.date_range_outlined,
    Icons.assignment_outlined,
    Icons.balance_outlined,
    Icons.track_changes_outlined,
    Icons.bar_chart_outlined,
    Icons.shield_outlined,
  ];
  Widget toolbar(bool mobile) {
    final period = Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bgSurface,
        border: Border.all(color: borderHairline),
        borderRadius: BorderRadius.circular(rControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_month_outlined, size: 16, color: textMuted),
          const SizedBox(width: 8),
          DropdownButton<int>(
            value: days,
            isDense: true,
            underline: const SizedBox(),
            dropdownColor: bgRaised,
            borderRadius: BorderRadius.circular(rControl),
            iconEnabledColor: textMuted,
            style: const TextStyle(
              fontSize: 13,
              color: textPrimary,
              fontFamily: appFontFamily,
              fontFamilyFallback: appFontFallback,
            ),
            items: const [
              DropdownMenuItem(value: 0, child: Text('전체 기간')),
              DropdownMenuItem(value: 30, child: Text('최근 1개월')),
              DropdownMenuItem(value: 90, child: Text('최근 3개월')),
              DropdownMenuItem(value: 180, child: Text('최근 6개월')),
              DropdownMenuItem(value: 365, child: Text('최근 1년')),
            ],
            onChanged: (v) => onDays(v!),
          ),
        ],
      ),
    );
    final count = Text(
      '${trades.length}건의 거래',
      style: const TextStyle(
        fontSize: 12,
        color: textMuted,
        fontFeatures: appTabular,
      ),
    );
    final actions = [
      OutlinedButton.icon(
        onPressed: onImport,
        icon: const Icon(Icons.add, size: 16),
        label: const Text('엑셀 가져오기'),
      ),
      count,
      OutlinedButton.icon(
        onPressed: onExport,
        icon: const Icon(Icons.download_outlined, size: 16),
        label: const Text('내보내기'),
      ),
    ];
    final range = trades.isEmpty
        ? '거래 기록 없음'
        : '${MasterMetrics(trades).ordered.first.exit} — ${MasterMetrics(trades).ordered.last.exit}';
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth < 800
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [period, const Spacer(), count]),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [actions[0], actions[2]],
                ),
              ],
            )
          : Row(
              children: [
                period,
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    range,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: textMuted,
                      fontFeatures: appTabular,
                    ),
                  ),
                ),
                for (int i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  actions[i],
                ],
              ],
            ),
    );
  }

  Widget navRow({
    Key? key,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Material(
      color: active ? bgRaised : Colors.transparent,
      borderRadius: BorderRadius.circular(rControl),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(rControl),
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Row(
            children: [
              Container(
                width: 2,
                height: 16,
                decoration: BoxDecoration(
                  color: active ? accentMint : Colors.transparent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 20,
                child: Icon(
                  icon,
                  size: 18,
                  color: active ? textPrimary : textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: active ? textPrimary : textSecondary,
                    fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8, left: 12),
    child: Text(text, style: const TextStyle(fontSize: 12, color: textMuted)),
  );

  Widget sidebar(BuildContext context, {bool drawer = false}) => Container(
    width: drawer ? 248 : 240,
    decoration: const BoxDecoration(
      color: bgDeepest,
      border: Border(right: BorderSide(color: borderHairline)),
    ),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(rChip),
                  child: Image.asset(
                    'assets/branding/tm-icon.png',
                    width: 28,
                    height: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trading Master',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '개인 매매일지',
                        style: TextStyle(fontSize: 12, color: textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          sectionLabel('워크스페이스'),
          for (int i = 0; i < masterSections.length; i++) ...[
            if (i == 4) sectionLabel('분석 도구'),
            navRow(
              key: ValueKey('master-nav-$i'),
              icon: icons[i],
              label: masterSections[i],
              active: section == i,
              onTap: () {
                if (drawer) Navigator.pop(context);
                onSection(i);
              },
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 8),
          navRow(
            icon: Icons.settings_outlined,
            label: '설정',
            active: false,
            onTap: () {
              if (drawer) Navigator.pop(context);
              onSettings();
            },
          ),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final mobile = c.maxWidth < 760;
      final edge = mobile
          ? 16.0
          : c.maxWidth < 1200
          ? 24.0
          : 32.0;
      final contentWidth = c.maxWidth - (mobile ? 0 : 240);
      final side = math.max(edge, (contentWidth - 1440) / 2);
      final hasToolbar = ![5, 7].contains(section);
      return Scaffold(
        backgroundColor: bgCanvas,
        drawer: mobile
            ? Drawer(width: 248, child: sidebar(context, drawer: true))
            : null,
        body: Row(
          children: [
            if (!mobile) sidebar(context),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 56,
                    decoration: const BoxDecoration(
                      color: bgCanvas,
                      border: Border(
                        bottom: BorderSide(color: borderHairline),
                      ),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: mobile ? 8 : edge,
                    ),
                    child: Row(
                      children: [
                        if (mobile)
                          Builder(
                            builder: (c) => IconButton(
                              tooltip: '메뉴 열기',
                              onPressed: () => Scaffold.of(c).openDrawer(),
                              icon: const Icon(
                                Icons.menu,
                                size: 20,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        if (!mobile) ...[
                          const Text(
                            '워크스페이스',
                            style: TextStyle(fontSize: 13, color: textMuted),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: textMuted,
                            ),
                          ),
                        ],
                        Expanded(
                          child: Text(
                            journal == null ? masterSections[section] : '매매일지',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '설정',
                          onPressed: onSettings,
                          icon: const Icon(
                            Icons.settings_outlined,
                            size: 18,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => onRefresh(),
                      child: ListView(
                        key: ValueKey(
                          'master-body-$section-${journal != null}',
                        ),
                        padding: EdgeInsets.fromLTRB(side, 24, side, 32),
                        children: [
                          if (journal != null)
                            journal!
                          else ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        section == 0
                                            ? '대시보드'
                                            : masterSections[section],
                                        style: TextStyle(
                                          fontSize: mobile ? 24 : 28,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0,
                                          color: textPrimary,
                                          height: 1.25,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        section == 0
                                            ? '선택 기간의 실현 손익과 승률'
                                            : section == 7
                                            ? '최초 위험은 고정하고, 차수별 CR과 E로 수익 반납 위험을 확인하세요'
                                            : section == 5
                                            ? '계좌별 고정 R 기준으로 청산 거래의 성과를 확인하세요'
                                            : '매매 기록을 바탕으로 거래 성과를 살펴보세요',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: textSecondary,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (hasToolbar)
                                  SizedBox(
                                    height: 40,
                                    child: FilledButton.icon(
                                      onPressed: onNew,
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('거래 등록'),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            if (hasToolbar) ...[
                              toolbar(mobile),
                              const SizedBox(height: 20),
                            ],
                            if (demo && hasToolbar)
                              Container(
                                margin: const EdgeInsets.only(bottom: 20),
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  4,
                                  4,
                                  4,
                                ),
                                decoration: BoxDecoration(
                                  color: bgSurface,
                                  border: Border.all(color: borderStrong),
                                  borderRadius: BorderRadius.circular(
                                    rControl,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 2,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: accentMint,
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Wrap(
                                        spacing: 12,
                                        runSpacing: 2,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          const Text(
                                            '샘플 데이터 미리보기',
                                            style: TextStyle(
                                              color: textPrimary,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (!mobile)
                                            muted(
                                              '실제 매매 성과가 아닙니다',
                                              size: 12,
                                            ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: onReal,
                                      child: const Text('내 기록으로 전환 ›'),
                                    ),
                                  ],
                                ),
                              ),
                            if (error != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  8,
                                  8,
                                ),
                                decoration: BoxDecoration(
                                  color: semanticNeg.withValues(alpha: .1),
                                  border: Border.all(
                                    color: semanticNeg.withValues(alpha: .3),
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    rControl,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        error!,
                                        style: const TextStyle(
                                          color: semanticNeg,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: onRefresh,
                                      child: const Text('다시 시도'),
                                    ),
                                  ],
                                ),
                              ),
                            if (loading && !demo)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 16),
                                child: LinearProgressIndicator(),
                              ),
                            if (section == 3 && openPositions != null)
                              openPositions!,
                            if ([5, 7].contains(section) &&
                                positionView != null)
                              positionView!
                            else if (trades.isEmpty && !loading)
                              MasterPanel(
                                title: section == 3
                                    ? '청산 완료 기록이 없습니다'
                                    : '아직 거래 기록이 없습니다',
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    32,
                                    16,
                                    32,
                                    32,
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: bgRaised,
                                          borderRadius: BorderRadius.circular(
                                            rCard,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.assignment_outlined,
                                          size: 24,
                                          color: textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      muted('첫 거래를 등록하면 성과 지표가 집계됩니다.'),
                                      const SizedBox(height: 16),
                                      FilledButton.icon(
                                        onPressed: onNew,
                                        icon: const Icon(Icons.add, size: 16),
                                        label: const Text('첫 거래 등록'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              MasterAnalysis(
                                key: ValueKey(section),
                                trades: trades,
                                section: section,
                                query: query,
                                onSearch: onSearch,
                                onSection: onSection,
                                onJournal: onJournal,
                                onEdit: onEdit,
                                demo: demo,
                              ),
                          ],
                          const SizedBox(height: 32),
                          const Divider(height: 1),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(rSm),
                                child: Image.asset(
                                  'assets/branding/tm-icon.png',
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Trading Master',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textSecondary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Text(
                                  '개인 매매 기록·복기 저널',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Small status label. Neutral by default; tinted when a color is passed.
Widget badge(String text, {Color color = masterMuted}) {
  final neutral = color == masterMuted;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: neutral ? bgRaised : color.withValues(alpha: .12),
      border: neutral ? Border.all(color: borderHairline) : null,
      borderRadius: BorderRadius.circular(rSm),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: neutral ? textSecondary : color,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}

/// Keeps table dividers on the hairline regardless of the host theme.
Widget _hairlineTable(BuildContext context, Widget child) => Theme(
  data: Theme.of(context).copyWith(
    dividerColor: borderHairline,
    dividerTheme: const DividerThemeData(color: borderHairline),
  ),
  child: child,
);

/// Stretches a table edge-to-edge on wide panels and scrolls on phones.
Widget _fullWidth(Widget table) => LayoutBuilder(
  builder: (context, c) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: ConstrainedBox(
      constraints: BoxConstraints(minWidth: c.maxWidth),
      child: _hairlineTable(context, table),
    ),
  ),
);

const _headingStyle = TextStyle(
  color: textMuted,
  fontSize: 12,
  fontWeight: FontWeight.w500,
  fontFamily: appFontFamily,
  fontFamilyFallback: appFontFallback,
);
const _cellStyle = TextStyle(
  color: textPrimary,
  fontSize: 13,
  fontFamily: appFontFamily,
  fontFamilyFallback: appFontFallback,
  fontFeatures: appTabular,
);
final _rowHover = WidgetStateProperty.resolveWith<Color?>(
  (states) => states.contains(WidgetState.hovered)
      ? textPrimary.withValues(alpha: .03)
      : null,
);

class MasterTradeTable extends StatelessWidget {
  final List<Trade> trades;
  final bool compact;
  final ValueChanged<Trade> onJournal, onEdit;
  const MasterTradeTable({
    super.key,
    required this.trades,
    required this.onJournal,
    required this.onEdit,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) => _fullWidth(
    DataTable(
      columnSpacing: 24,
      horizontalMargin: 20,
      dataRowMinHeight: 56,
      dataRowMaxHeight: 60,
      headingRowHeight: 40,
      headingTextStyle: _headingStyle,
      dataTextStyle: _cellStyle,
      dividerThickness: 1,
      dataRowColor: _rowHover,
      columns: [
        const DataColumn(label: Text('종목 / 청산일')),
        if (!compact) ...const [
          DataColumn(label: Text('진입일')),
          DataColumn(label: Text('보유기간'), numeric: true),
          DataColumn(label: Text('매수금액'), numeric: true),
        ],
        ...const [
          DataColumn(label: Text('실현 손익'), numeric: true),
          DataColumn(label: Text('수익률'), numeric: true),
          DataColumn(label: Text('거래 구분')),
          DataColumn(label: Text('매매일지')),
          DataColumn(label: Text('')),
        ],
      ],
      rows: [
        for (final t in trades)
          DataRow(
            onSelectChanged: (_) => onJournal(t),
            cells: [
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bgRaised,
                        border: Border.all(color: borderHairline),
                        borderRadius: BorderRadius.circular(rControl),
                      ),
                      child: Text(
                        t.ticker.isEmpty ? '?' : t.ticker.substring(0, 1),
                        style: const TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.ticker,
                          style: const TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.exit,
                          style: const TextStyle(
                            color: textMuted,
                            fontSize: 12,
                            fontFeatures: appTabular,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!compact) ...[
                DataCell(
                  Text(
                    t.entry.isEmpty ? '—' : t.entry,
                    style: const TextStyle(color: textSecondary),
                  ),
                ),
                DataCell(Text('${holding(t) ?? '—'}일')),
                DataCell(Text(masterWon(t.buy))),
              ],
              DataCell(
                Text(
                  '${t.pnl > 0 ? '+' : ''}${masterWon(t.pnl)}',
                  style: TextStyle(
                    color: masterSign(t.pnl),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              DataCell(
                Text(
                  masterPct(t.roi),
                  style: TextStyle(color: masterSign(t.roi)),
                ),
              ),
              DataCell(
                (t.extra['tags'] as List? ?? []).isEmpty
                    ? badge('정상 거래')
                    : badge('실수 기록', color: semanticWarn),
              ),
              DataCell(
                TextButton(
                  onPressed: () => onJournal(t),
                  style: TextButton.styleFrom(
                    foregroundColor: textSecondary,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(t.memo.trim().isEmpty ? '복기 작성' : '복기 보기'),
                ),
              ),
              DataCell(
                IconButton(
                  tooltip: '${t.ticker} 거래 수정',
                  onPressed: () => onEdit(t),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: textMuted,
                  ),
                ),
              ),
            ],
          ),
      ],
      showCheckboxColumn: false,
    ),
  );
}

class MasterAnalysis extends StatefulWidget {
  final List<Trade> trades;
  final int section;
  final String query;
  final bool demo;
  final ValueChanged<String> onSearch;
  final ValueChanged<int> onSection;
  final ValueChanged<Trade> onJournal, onEdit;
  const MasterAnalysis({
    super.key,
    required this.trades,
    required this.section,
    required this.query,
    required this.demo,
    required this.onSearch,
    required this.onSection,
    required this.onJournal,
    required this.onEdit,
  });
  @override
  State<MasterAnalysis> createState() => _MasterAnalysisState();
}

class _MasterAnalysisState extends State<MasterAnalysis> {
  String? year;
  final checked = <int>{};
  MasterMetrics get m => MasterMetrics(widget.trades);
  Widget table(List<Trade> rows, {bool compact = false}) => MasterTradeTable(
    trades: rows,
    onJournal: widget.onJournal,
    onEdit: widget.onEdit,
    compact: compact,
  );
  List<ChartPoint> groupedPoints(int length) {
    final values = <String, double>{};
    for (final t in m.ordered) {
      final key = t.exit.substring(0, length);
      values[key] = (values[key] ?? 0) + t.pnl;
    }
    return values.entries.map((e) => ChartPoint(e.key, e.value)).toList();
  }

  List<ChartPoint> get curve {
    double sum = 0;
    return groupedPoints(10)
        .map((p) => ChartPoint(p.label, sum += p.value))
        .toList();
  }

  Widget overview() => Column(
    children: [
      cardGrid([
        MasterCard(
          label: '누적 실현 손익',
          value: '${m.net > 0 ? '+' : ''}${masterWon(m.net)}',
          caption:
              '총 매수금액 ${masterWon(widget.trades.fold<double>(0, (a, t) => a + t.buy))}',
          color: m.net == 0 ? null : masterSign(m.net),
        ),
        MasterCard(
          label: '전체 승률',
          value: '${m.winRate.toStringAsFixed(1)}%',
          caption:
              '${m.wins.length}회 수익 · ${m.losses.length}회 손실 · ${m.n - m.wins.length - m.losses.length}회 본전',
        ),
        MasterCard(
          label: 'Profit Factor',
          value: ratio(m.profitFactor),
          caption: '총 수익금 ÷ 총 손실금',
        ),
        MasterCard(
          label: '거래당 기대수익률',
          value: masterPct(m.expectancy),
          caption: '평균 손익 ${masterWon(m.n == 0 ? 0 : m.net / m.n)}',
          color: m.expectancy == 0 ? null : masterSign(m.expectancy),
        ),
      ]),
      pair(
        MasterPanel(
          title: '누적 손익',
          caption: '청산일 기준 실현 손익 · 전체 ${m.n}건',
          action: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: accentMint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                '누적 손익',
                style: TextStyle(fontSize: 12, color: textMuted),
              ),
            ],
          ),
          child: MasterChart(points: curve),
        ),
        MasterPanel(
          title: '월별 손익',
          caption: '월별 수익과 손실 비교',
          action: const Text(
            '원',
            style: TextStyle(fontSize: 12, color: textMuted),
          ),
          child: MasterChart(points: groupedPoints(7), bars: true),
        ),
        left: 1.85,
      ),
      MasterPanel(
        title: '최근 거래',
        caption: '거래를 클릭하면 해당 매매일지가 열립니다',
        action: TextButton(
          onPressed: () => widget.onSection(3),
          style: TextButton.styleFrom(
            foregroundColor: textSecondary,
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Text('전체 보기 ›'),
        ),
        child: table(m.ordered.reversed.take(5).toList(), compact: true),
      ),
      cardGrid([
        MasterCard(
          label: '평균 수익률',
          value: '+${m.averageWin.toStringAsFixed(2)}%',
          color: semanticPos,
        ),
        MasterCard(
          label: '평균 손실률',
          value: '−${m.averageLoss.toStringAsFixed(2)}%',
          color: semanticNeg,
        ),
        MasterCard(
          label: '평균 수익금',
          value: masterWon(m.wins.isEmpty ? 0 : m.grossProfit / m.wins.length),
        ),
        MasterCard(
          label: '평균 손실금',
          value: masterWon(
            m.losses.isEmpty ? 0 : m.grossLoss / m.losses.length,
          ),
        ),
      ]),
    ],
  );
  Widget periods(int length) {
    final groups = <String, List<Trade>>{};
    for (final t in m.ordered) {
      groups.putIfAbsent(t.exit.substring(0, length), () => []).add(t);
    }
    final names = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      children: [
        MasterPanel(
          title: length == 7 ? '월별 손익 흐름' : '연도별 손익 흐름',
          child: MasterChart(points: groupedPoints(length), bars: true),
        ),
        MasterPanel(
          title: '기간별 상세 성적표',
          child: horizontalTable(
            ['기간', '총 손익', '거래수', '승률', '손익비', 'PF', '기대수익률', '매수총액'],
            [
              for (final name in [...names, '전체 합계 / 지표'])
                ...() {
                  final x = MasterMetrics(groups[name] ?? widget.trades);
                  return [
                    [
                      name,
                      masterWon(x.net),
                      '${x.n}건',
                      '${x.winRate.toStringAsFixed(1)}%',
                      ratio(x.rewardRisk),
                      ratio(x.profitFactor),
                      masterPct(x.expectancy),
                      masterWon(x.trades.fold<double>(0, (a, t) => a + t.buy)),
                    ],
                  ];
                }(),
            ],
            footer: '요약 지표는 전체 거래를 합쳐 계산합니다. 기간별 평균과 전체 거래의 지표는 계산 기준이 다릅니다.',
          ),
        ),
      ],
    );
  }

  Widget distribution({bool compact = false}) {
    const bounds = [
      -double.infinity,
      -10.0,
      -5.0,
      0.0,
      5.0,
      10.0,
      20.0,
      double.infinity,
    ];
    const labels = [
      '−10% 미만',
      '−10 ~ −5%',
      '−5 ~ 0%',
      '0 ~ +5%',
      '+5 ~ +10%',
      '+10 ~ +20%',
      '+20% 이상',
    ];
    final bins = List.generate(
      7,
      (i) => MasterMetrics(
        widget.trades.where((t) => t.roi >= bounds[i] && t.roi < bounds[i + 1]),
      ),
    );
    final variance = widget.trades.fold<double>(
      0,
      (a, t) => a + math.pow(t.roi - m.expectancy, 2),
    );
    final sd = m.n > 1 ? math.sqrt(variance / (m.n - 1)) : 0;
    final skew = m.n >= 3 && sd > 0
        ? m.n /
              ((m.n - 1) * (m.n - 2)) *
              widget.trades.fold<double>(
                0,
                (a, t) => a + math.pow((t.roi - m.expectancy) / sd, 3),
              )
        : null;
    return MasterPanel(
      title: '수익률 구간별 성과',
      caption: '구간은 하한 포함, 상한 미포함입니다',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!compact)
            MasterChart(
              points: List.generate(
                7,
                (i) => ChartPoint(labels[i], bins[i].n.toDouble()),
              ),
              bars: true,
              count: true,
            ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Text(
                '수익률 왜도 (Skewness): ${ratio(skew)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: textSecondary,
                  fontFeatures: appTabular,
                ),
              ),
            ),
          horizontalTable(
            ['수익률 구간', '거래수', '총 손익', '평균 수익률'],
            [
              for (int i = 0; i < 7; i++)
                [
                  labels[i],
                  '${bins[i].n}건',
                  masterWon(bins[i].net),
                  bins[i].n == 0 ? '—' : masterPct(bins[i].expectancy),
                ],
            ],
          ),
        ],
      ),
    );
  }

  Widget victor() => Column(
    children: [
      cardGrid([
        MasterCard(
          label: '수익률 손익비',
          value: '${ratio(m.rewardRisk)} : 1',
          caption: '평균 수익률 ÷ 평균 손실률',
        ),
        MasterCard(label: '거래당 기대수익률', value: masterPct(m.expectancy)),
        const MasterCard(
          label: '비교 기준',
          value: '3.0 : 1',
          caption: 'Victor Sperandeo 기준',
        ),
      ]),
      MasterPanel(
        title: '거래별 수익률',
        caption:
            '평균 손실률의 3배: +${(m.averageLoss > 0 ? m.averageLoss * 3 : 10).toStringAsFixed(2)}%',
        child: MasterChart(
          points: m.ordered
              .map((t) => ChartPoint('${t.ticker} · ${t.exit}', t.roi))
              .toList(),
          scatter: true,
          percent: true,
          height: 380,
          reference: m.averageLoss > 0 ? m.averageLoss * 3 : 10,
        ),
      ),
    ],
  );
  Widget rView() => MasterPanel(
    title: '최초 위험 기준 R 분석',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: muted('기준 정보 부족 · 최초 매수가, 손절가, 수량이 있는 포지션 사이클만 R을 계산합니다.'),
    ),
  );

  @override
  Widget build(BuildContext context) => switch (widget.section) {
    0 => overview(),
    1 => periods(7),
    2 => periods(4),
    3 => MasterPanel(
      title: '청산 완료 거래',
      caption: '보유 거래는 위에서 관리하고, 청산 거래를 클릭해 복기하세요. 종목·계좌·태그·메모로 검색할 수 있습니다.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: TextFormField(
              initialValue: widget.query,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 16),
                hintText: '종목·계좌·메모 검색',
              ),
              onChanged: widget.onSearch,
            ),
          ),
          table(
            m.ordered.reversed
                .where(
                  (t) =>
                      '${t.ticker} ${t.extra['account_name'] ?? ''} ${t.memo} ${(t.extra['tags'] as List? ?? []).join(' ')}'
                          .toLowerCase()
                          .contains(widget.query.toLowerCase()),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          for (final t in m.ordered.reversed.take(5))
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20),
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                '${t.ticker} · ${t.exit} 복기 메모',
                style: const TextStyle(fontSize: 13, color: textPrimary),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: muted(t.memo.isEmpty ? '메모 없음' : t.memo),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => widget.onJournal(t),
                      child: const Text('매매일지 열기'),
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
    4 => victor(),
    5 => rView(),
    6 => distribution(),
    _ => const SizedBox.shrink(),
  };
}

const _signedHeadings = {'총 손익', '기대수익률', '평균 수익률', '손익'};
const _summaryRow = '전체 합계 / 지표';

Widget horizontalTable(
  List<String> headings,
  List<List<String>> rows, {
  String? footer,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    _fullWidth(
      DataTable(
        columnSpacing: 24,
        horizontalMargin: 20,
        headingRowHeight: 40,
        dataRowMinHeight: 44,
        dataRowMaxHeight: 52,
        dividerThickness: 1,
        headingTextStyle: _headingStyle,
        dataTextStyle: _cellStyle,
        columns: [
          for (int i = 0; i < headings.length; i++)
            DataColumn(label: Text(headings[i]), numeric: i > 0),
        ],
        rows: [
          for (final row in rows)
            () {
              final summary = row.isNotEmpty && row.first == _summaryRow;
              return DataRow(
                color: summary
                    ? const WidgetStatePropertyAll<Color?>(bgRaised)
                    : _rowHover,
                cells: [
                  for (int i = 0; i < row.length; i++)
                    DataCell(
                      Text(
                        row[i],
                        style: TextStyle(
                          fontWeight: summary
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color:
                              i > 0 &&
                                  i < headings.length &&
                                  _signedHeadings.contains(headings[i])
                              ? row[i].startsWith('+')
                                    ? semanticPos
                                    : row[i].startsWith('−') ||
                                          row[i].startsWith('-')
                                    ? semanticNeg
                                    : textPrimary
                              : i == 0 && !summary
                              ? textSecondary
                              : textPrimary,
                        ),
                      ),
                    ),
                ],
              );
            }(),
        ],
      ),
    ),
    if (footer != null)
      Padding(
        padding: const EdgeInsets.all(20),
        child: muted(footer, size: 12),
      ),
  ],
);

class ChartPoint {
  final String label;
  final double value;
  const ChartPoint(this.label, this.value);
}

class MasterChart extends StatefulWidget {
  final List<ChartPoint> points;
  final bool bars, scatter, percent, count;
  final double height;
  final double? reference;
  const MasterChart({
    super.key,
    required this.points,
    this.bars = false,
    this.scatter = false,
    this.percent = false,
    this.count = false,
    this.height = 280,
    this.reference,
  });
  @override
  State<MasterChart> createState() => _MasterChartState();
}

class _MasterChartState extends State<MasterChart> {
  static const _padLeft = 8.0, _padRight = 16.0;
  int? selected;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      void point(double x) {
        final n = widget.points.length;
        if (n == 0) return;
        final plot = math.max(
          1.0,
          c.maxWidth -
              _padLeft -
              _padRight -
              MasterChartPainter.left -
              MasterChartPainter.right,
        );
        final t = (x - MasterChartPainter.left) / plot;
        setState(
          () => selected =
              (widget.bars ? (t * n).floor() : (t * (n - 1)).round()).clamp(
                0,
                n - 1,
              ),
        );
      }

      final p = selected != null && selected! < widget.points.length
          ? widget.points[selected!]
          : null;
      return Padding(
        padding: const EdgeInsets.only(
          left: _padLeft,
          right: _padRight,
          bottom: 8,
        ),
        child: Column(
          children: [
            MouseRegion(
              onHover: (e) => point(e.localPosition.dx),
              onExit: (_) => setState(() => selected = null),
              child: GestureDetector(
                onTapDown: (e) => point(e.localPosition.dx),
                child: SizedBox(
                  height: widget.height,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: MasterChartPainter(
                      points: widget.points,
                      bars: widget.bars,
                      scatter: widget.scatter,
                      percent: widget.percent,
                      count: widget.count,
                      reference: widget.reference,
                      selected: selected,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 24,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: MasterChartPainter.left,
                  ),
                  child: p == null
                      ? const SizedBox()
                      : Text(
                          '${p.label}: ${widget.percent
                              ? masterPct(p.value)
                              : widget.count
                              ? p.value.round().toString()
                              : widget.reference != null
                              ? ratio(p.value)
                              : masterWon(p.value)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: textPrimary,
                            fontFeatures: appTabular,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class MasterChartPainter extends CustomPainter {
  static const left = 56.0, right = 8.0, top = 16.0, bottomAxis = 36.0;
  final List<ChartPoint> points;
  final bool bars, scatter, percent, count;
  final double? reference;
  final int? selected;
  MasterChartPainter({
    required this.points,
    required this.bars,
    required this.scatter,
    required this.percent,
    required this.count,
    this.reference,
    this.selected,
  });

  TextPainter _label(String s) => TextPainter(
    text: TextSpan(
      text: s,
      style: const TextStyle(
        fontSize: 11,
        color: textMuted,
        fontFamily: appFontFamily,
        fontFamilyFallback: appFontFallback,
        fontFeatures: appTabular,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: 120);

  /// 1, 2, 2.5 or 5 × 10^n so axis labels stay round.
  static double niceStep(double range, {int target = 4}) {
    if (!(range > 0) || !range.isFinite) return 1;
    final raw = range / target;
    final magnitude = math
        .pow(10, (math.log(raw) / math.ln10).floor())
        .toDouble();
    final norm = raw / magnitude;
    final step = norm <= 1
        ? 1.0
        : norm <= 2
        ? 2.0
        : norm <= 2.5
        ? 2.5
        : norm <= 5
        ? 5.0
        : 10.0;
    return step * magnitude;
  }

  String _trim(double v, int digits) {
    final s = v.toStringAsFixed(digits);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  String _group(double v) => v
      .round()
      .toString()
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');

  String axis(double v) {
    if (v.abs() < 1e-9) return percent ? '0%' : '0';
    final sign = v < 0 ? '−' : '';
    final a = v.abs();
    if (percent) return '$sign${_trim(a, 1)}%';
    if (count) return '$sign${a.round()}';
    if (a >= 10000) return '$sign${_trim(a / 10000, 1)}만';
    return '$sign${_group(a)}';
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final width = math.max(1.0, size.width - left - right),
        height = math.max(1.0, size.height - top - bottomAxis);
    double low = math.min(0, points.map((p) => p.value).reduce(math.min)),
        high = math.max(0, points.map((p) => p.value).reduce(math.max));
    if (reference != null) high = math.max(high, reference!);
    if (high == low) high = low + 1;
    // Headroom so bars and markers never touch the panel edge.
    final pad = (high - low) * .08;
    if (high > 0) high += pad;
    if (low < 0) low -= pad;
    var step = niceStep(high - low);
    if (count) step = math.max(1.0, step.ceilToDouble());
    high = (high / step).ceil() * step;
    low = (low / step).floor() * step;
    if (high == low) high = low + step;
    double y(double value) => top + (high - value) / (high - low) * height;
    double x(int i) =>
        left +
        (bars
                ? (i + .5) / points.length
                : (points.length == 1 ? 0.5 : i / (points.length - 1))) *
            width;
    final grid = Paint()
      ..color = borderHairline
      ..strokeWidth = 1;
    final ticks = ((high - low) / step).round();
    for (int i = 0; i <= ticks; i++) {
      final v = low + i * step;
      final yy = y(v).roundToDouble() + .5;
      if (v.abs() > step * 1e-6) {
        canvas.drawLine(Offset(left, yy), Offset(left + width, yy), grid);
      }
      final t = _label(axis(v));
      t.paint(canvas, Offset(left - 8 - t.width, yy - t.height / 2));
    }
    final zero = y(0).roundToDouble() + .5;
    canvas.drawLine(
      Offset(left, zero),
      Offset(left + width, zero),
      Paint()
        ..color = borderStrong
        ..strokeWidth = 1,
    );
    if (reference != null) {
      final yy = y(reference!);
      final dash = Paint()
        ..color = semanticWarn.withValues(alpha: .8)
        ..strokeWidth = 1;
      for (double xx = left; xx < left + width; xx += 8) {
        canvas.drawLine(
          Offset(xx, yy),
          Offset(math.min(xx + 4, left + width), yy),
          dash,
        );
      }
    }
    if (bars) {
      final w = math.min(32.0, width / points.length * .6);
      int tallest = 0;
      for (int i = 1; i < points.length; i++) {
        if (points[i].value > points[tallest].value) tallest = i;
      }
      const r = Radius.circular(2);
      for (int i = 0; i < points.length; i++) {
        final v = points[i].value;
        if (v == 0) continue;
        final rect = Rect.fromLTRB(
          x(i) - w / 2,
          math.min(y(0), y(v)),
          x(i) + w / 2,
          math.max(y(0), y(v)),
        );
        final up = v > 0;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: up ? r : Radius.zero,
            topRight: up ? r : Radius.zero,
            bottomLeft: up ? Radius.zero : r,
            bottomRight: up ? Radius.zero : r,
          ),
          Paint()
            ..color = count
                ? (i == tallest || i == selected
                      ? accentMint.withValues(alpha: .85)
                      : textMuted.withValues(alpha: .42))
                : up
                ? semanticPos
                : semanticNeg,
        );
      }
    } else if (scatter) {
      for (int i = 0; i < points.length; i++) {
        canvas.drawCircle(
          Offset(x(i), y(points[i].value)),
          3.5,
          Paint()
            ..color = points[i].value >= (reference ?? double.infinity)
                ? semanticPos
                : points[i].value > 0
                ? semanticWarn
                : semanticNeg,
        );
      }
    } else {
      final path = Path();
      for (int i = 0; i < points.length; i++) {
        if (i == 0) {
          path.moveTo(x(i), y(points[i].value));
        } else {
          path.lineTo(x(i), y(points[i].value));
        }
      }
      final fill = Path.from(path)
        ..lineTo(x(points.length - 1), top + height)
        ..lineTo(x(0), top + height)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentMint.withValues(alpha: .14),
              accentMint.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(left, top, width, height)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = accentMint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    final labels = bars && points.length <= 7
        ? List.generate(points.length, (i) => i)
        : <int>{0, (points.length / 2).floor(), points.length - 1}.toList();
    for (final i in labels) {
      final label = points[i].label.length > 13
          ? points[i].label.substring(points[i].label.length - 10)
          : points[i].label;
      final t = _label(label);
      t.paint(
        canvas,
        Offset(
          (x(i) - t.width / 2).clamp(left, math.max(left, size.width - t.width)),
          top + height + 12,
        ),
      );
    }
    if (selected != null && selected! < points.length) {
      final xx = x(selected!);
      canvas.drawLine(
        Offset(xx, top),
        Offset(xx, top + height),
        Paint()
          ..color = borderStrong
          ..strokeWidth = 1,
      );
      if (!bars) {
        final c = Offset(xx, y(points[selected!].value));
        canvas.drawCircle(c, 4, Paint()..color = textPrimary);
        canvas.drawCircle(
          c,
          4,
          Paint()
            ..color = bgSurface
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant MasterChartPainter old) => true;
}
