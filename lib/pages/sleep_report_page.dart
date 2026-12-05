import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/sleep_record_model.dart';
import '../providers/sleep_provider.dart';
import '../utils/app_colors.dart';
import '../utils/sleep_calculator.dart';
import '../widgets/sleep_chart.dart';
import '../widgets/sleep_record_item.dart';
import '../widgets/sleep_visuals.dart';

class SleepReportPage extends StatefulWidget {
  const SleepReportPage({super.key});

  @override
  State<SleepReportPage> createState() => _SleepReportPageState();
}

class _SleepReportPageState extends State<SleepReportPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SleepProvider>().refreshRecords();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final primaryColor =
        isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final reportColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final reportText = isDark ? AppColors.textDark : AppColors.textLight;
    final reportMuted =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Consumer<SleepProvider>(
      builder: (context, provider, _) {
        final days = _tabController.index == 0 ? 7 : 30;
        final periodRecords = _periodRecords(provider.records, _selectedDate, days);
        final chartPoints = _dailyChartPoints(
          provider.records,
          _selectedDate,
          days,
        );
        final summary = _summary(chartPoints);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            elevation: 0,
            title: Text(
              'Sleep Report',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Pilih tanggal akhir',
                icon: Icon(Icons.calendar_today_outlined, color: textColor),
                onPressed: _pickReportDate,
              ),
            ],
          ),
          body: PageBackdrop(
            isDark: isDark,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                    decoration: BoxDecoration(
                      color: reportColor,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(isDark ? .28 : .18),
                          blurRadius: 22,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Your sleep at a glance',
                                style: TextStyle(
                                  color: reportText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              _periodLabel(days),
                              style: TextStyle(
                                color: reportMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 42,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withOpacity(.08)
                                : Colors.black.withOpacity(.04),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TabBar(
                            controller: _tabController,
                            indicator: BoxDecoration(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            labelColor: AppColors.inkLight,
                            unselectedLabelColor: reportMuted,
                            labelStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                            tabs: const [
                              Tab(text: '7 Hari'),
                              Tab(text: '30 Hari'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryMetric(
                                label: 'Average Duration',
                                value: summary.averageMinutes == 0
                                    ? '--'
                                    : SleepCalculator.formatDuration(
                                        summary.averageMinutes,
                                      ),
                                caption: summary.recordedDays == 0
                                    ? 'Belum ada data'
                                    : '${summary.recordedDays} malam tercatat',
                                color: primaryColor,
                                mutedColor: reportMuted,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 54,
                              color: Colors.white.withOpacity(.12),
                            ),
                            Expanded(
                              child: _SummaryMetric(
                                label: 'On Target',
                                value: summary.recordedDays == 0
                                    ? '--'
                                    : '${summary.onTargetPercent}%',
                                caption: 'Target 7–8 jam',
                                color: const Color(0xFF8BE4C4),
                                mutedColor: reportMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Text(
                              'Sleep Duration',
                              style: TextStyle(
                                color: Colors.white.withOpacity(.92),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _rangeLabel(_selectedDate, days),
                              style: TextStyle(
                                color: reportMuted,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (chartPoints.every((point) => point.durationMinutes == 0))
                          _ReportEmptyState(
                            textColor: reportText,
                            secondaryColor: reportMuted,
                          )
                        else
                          SizedBox(
                            height: 176,
                            child: SleepChart(
                              points: chartPoints,
                              isDark: isDark,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Riwayat tidur',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${periodRecords.length} sesi',
                        style: TextStyle(
                          color: secondaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (periodRecords.isEmpty)
                    _EmptyHistoryCard(
                      textColor: textColor,
                      secondaryColor: secondaryColor,
                    )
                  else
                    ...periodRecords.reversed.take(10).map(
                          (record) => SleepRecordItem(
                            record: record,
                            isDark: isDark,
                          ),
                        ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickReportDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  List<SleepRecord> _periodRecords(
    List<SleepRecord> records,
    DateTime endDate,
    int days,
  ) {
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final start = end.subtract(Duration(days: days - 1));
    return records.where((record) {
      final date = DateTime(record.date.year, record.date.month, record.date.day);
      return !date.isBefore(start) && !date.isAfter(end);
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<SleepChartPoint> _dailyChartPoints(
    List<SleepRecord> records,
    DateTime endDate,
    int days,
  ) {
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final start = end.subtract(Duration(days: days - 1));
    return List.generate(days, (index) {
      final day = start.add(Duration(days: index));
      final dayRecords = records
          .where((record) => _isSameDay(record.date, day))
          .toList()
        ..sort((a, b) => a.sleepStart.compareTo(b.sleepStart));
      return SleepChartPoint(
        label: days == 7
            ? DateFormat('E', 'id_ID').format(day)
            : DateFormat('d', 'id_ID').format(day),
        durationMinutes: dayRecords.fold<int>(
          0,
          (sum, record) => sum + record.durationMinutes,
        ),
        detail: dayRecords.isEmpty ? null : _sleepWindowLabel(dayRecords),
      );
    });
  }

  String _sleepWindowLabel(List<SleepRecord> records) {
    final first = records.first.sleepStart;
    final last = records
        .map((record) => record.wakeUp)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final range =
        '${DateFormat('HH:mm').format(first)} – ${DateFormat('HH:mm').format(last)}';
    return records.length == 1 ? range : '${records.length} sesi · $range';
  }

  _ReportSummary _summary(List<SleepChartPoint> points) {
    final recorded = points
        .where((point) => point.durationMinutes > 0)
        .map((point) => point.durationMinutes)
        .toList();
    if (recorded.isEmpty) return const _ReportSummary.empty();
    final average =
        (recorded.reduce((a, b) => a + b) / recorded.length).round();
    final onTarget = recorded.where((minutes) => minutes >= 420 && minutes <= 480).length;
    return _ReportSummary(
      averageMinutes: average,
      recordedDays: recorded.length,
      onTargetPercent: ((onTarget / recorded.length) * 100).round(),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _periodLabel(int days) => days == 7 ? 'LAST 7 DAYS' : 'LAST 30 DAYS';

  String _rangeLabel(DateTime end, int days) {
    final start = DateTime(end.year, end.month, end.day)
        .subtract(Duration(days: days - 1));
    return '${DateFormat('d MMM', 'id_ID').format(start)} – ${DateFormat('d MMM', 'id_ID').format(end)}';
  }
}

class _ReportSummary {
  final int averageMinutes;
  final int recordedDays;
  final int onTargetPercent;

  const _ReportSummary({
    required this.averageMinutes,
    required this.recordedDays,
    required this.onTargetPercent,
  });

  const _ReportSummary.empty()
      : averageMinutes = 0,
        recordedDays = 0,
        onTargetPercent = 0;
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final Color color;
  final Color mutedColor;

  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: mutedColor, fontSize: 10.5)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(caption, style: TextStyle(color: mutedColor, fontSize: 10)),
        ],
      ),
    );
  }
}

class _ReportEmptyState extends StatelessWidget {
  final Color textColor;
  final Color secondaryColor;

  const _ReportEmptyState({
    required this.textColor,
    required this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 176,
      child: Center(
        child: Text(
          'Belum ada data tidur pada periode ini',
          style: TextStyle(color: secondaryColor, fontSize: 12),
        ),
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  final Color textColor;
  final Color secondaryColor;

  const _EmptyHistoryCard({
    required this.textColor,
    required this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            'Belum ada riwayat tidur',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Mulai sesi tidur untuk melihat laporanmu.',
            textAlign: TextAlign.center,
            style: TextStyle(color: secondaryColor, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
