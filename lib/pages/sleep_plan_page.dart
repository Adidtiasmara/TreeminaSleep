import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sleep_schedule_model.dart';
import '../providers/profile_provider.dart';
import '../providers/sleep_provider.dart';
import '../services/alarm_service.dart';
import '../utils/app_colors.dart';
import '../utils/sleep_calculator.dart';
import '../widgets/custom_button.dart';
import '../widgets/sleep_visuals.dart';
import '../widgets/age_dialog.dart';

class SleepPlanPage extends StatefulWidget {
  const SleepPlanPage({super.key});

  @override
  State<SleepPlanPage> createState() => _SleepPlanPageState();
}

class _SleepPlanPageState extends State<SleepPlanPage> {
  TimeOfDay _sleepTime = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _wakeTime = const TimeOfDay(hour: 5, minute: 30);
  bool _saved = false;
  bool _isSaving = false;
  bool _isCreatingAlarm = false;
  int _selectedMenu = 0;

  @override
  void initState() {
    super.initState();
    _loadFromProvider();
  }

  void _loadFromProvider() {
    final provider = context.read<SleepProvider>();
    final parts = provider.schedule.targetSleepTime.split(':');
    final wakeParts = provider.schedule.targetWakeTime.split(':');
    _sleepTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
    _wakeTime = TimeOfDay(
      hour: int.parse(wakeParts[0]),
      minute: int.parse(wakeParts[1]),
    );
  }

  String _formatTime(TimeOfDay t) {
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _editAge() async {
    final profileProvider = context.read<ProfileProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final age = await showDialog<int>(
      context: context,
      builder: (_) => AgeDialog(
        initialAge: profileProvider.age,
        isDark: isDark,
      ),
    );

    if (!mounted || age == null) return;
    await profileProvider.updateAge(age);
  }

  Future<void> _saveSchedule() async {
    if (_isSaving) return;
    final provider = context.read<SleepProvider>();
    final schedule = SleepSchedule(
      name: 'Tidur ${_formatTime(_sleepTime)}',
      targetSleepTime: _formatTime(_sleepTime),
      targetWakeTime: _formatTime(_wakeTime),
    );
    setState(() => _isSaving = true);
    try {
      await provider.updateSchedule(schedule);
      await provider.saveScheduleToList(schedule);
      if (!mounted) return;
      setState(() => _saved = true);
      _showSnack('Jadwal berhasil disimpan dan menjadi jadwal aktif.');
    } catch (error) {
      if (!mounted) return;
      _showSnack('Jadwal gagal disimpan. $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _useSavedSchedule(SleepSchedule schedule) async {
    await context.read<SleepProvider>().useSavedSchedule(schedule);
    final sleepParts = schedule.targetSleepTime.split(':');
    final wakeParts = schedule.targetWakeTime.split(':');
    setState(() {
      _sleepTime = TimeOfDay(
        hour: int.parse(sleepParts[0]),
        minute: int.parse(sleepParts[1]),
      );
      _wakeTime = TimeOfDay(
        hour: int.parse(wakeParts[0]),
        minute: int.parse(wakeParts[1]),
      );
      _saved = false;
    });
    if (!mounted) return;
    _showSnack('${schedule.name} dipakai sebagai jadwal aktif.');
  }

  Future<void> _deleteSavedSchedule(SleepSchedule schedule) async {
    final provider = context.read<SleepProvider>();
    final confirmed = await _confirmDeleteSchedule(schedule);
    if (confirmed != true) return;
    await provider.deleteSavedSchedule(schedule);
    if (!mounted) return;
    _showSnack('${schedule.name} dihapus dari jadwal tersimpan.');
  }

  Future<void> _createWakeAlarm() async {
    if (_isCreatingAlarm) return;
    setState(() => _isCreatingAlarm = true);
    try {
      await AlarmService.setWakeAlarm(
        hour: _wakeTime.hour,
        minute: _wakeTime.minute,
      );
      if (!mounted) return;
      _showSnack('Alarm bangun ${_formatTime(_wakeTime)} berhasil dibuat.');
    } catch (error) {
      if (!mounted) return;
      _showSnack('Alarm gagal dibuat. $error');
    } finally {
      if (mounted) setState(() => _isCreatingAlarm = false);
    }
  }

  Future<bool?> _confirmDeleteSchedule(SleepSchedule schedule) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Hapus Jadwal?',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w800),
        ),
        content: Text(
          '${schedule.name}\nTidur ${schedule.targetSleepTime} • Bangun ${schedule.targetWakeTime}',
          style: TextStyle(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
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
    final age = context.watch<ProfileProvider>().age;
    final sleepProvider = context.watch<SleepProvider>();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: textColor, size: 20),
          onPressed: () {},
        ),
        title: Text(
          'Atur Jadwal Tidur',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: PageBackdrop(
        isDark: isDark,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Atur jam target tidur dan bangun sesuai kebutuhan tubuhmu.',
                style: TextStyle(
                  color: secondaryColor,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              _PlanMenuTabs(
                selectedIndex: _selectedMenu,
                isDark: isDark,
                primaryColor: primaryColor,
                textColor: textColor,
                secondaryColor: secondaryColor,
                onChanged: (index) => setState(() => _selectedMenu = index),
              ),
              const SizedBox(height: 20),
              _AgeRecommendationCard(
                age: age,
                isDark: isDark,
                primaryColor: primaryColor,
                textColor: textColor,
                secondaryColor: secondaryColor,
                onSetAge: _editAge,
              ),
              const SizedBox(height: 18),
              if (_selectedMenu == 0) ...[
                _WheelTimeCard(
                  icon: Icons.nightlight_round,
                  iconColor: const Color(0xFF7986CB),
                  label: 'Jam Target Tidur',
                  time: _sleepTime,
                  isDark: isDark,
                  onChanged: (time) => setState(() {
                    _sleepTime = time;
                    _saved = false;
                  }),
                  primaryColor: primaryColor,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                ),
                const SizedBox(height: 16),
                _WheelTimeCard(
                  icon: Icons.wb_sunny_outlined,
                  iconColor: const Color(0xFFFFB74D),
                  label: 'Jam Target Bangun',
                  time: _wakeTime,
                  isDark: isDark,
                  onChanged: (time) => setState(() {
                    _wakeTime = time;
                    _saved = false;
                  }),
                  primaryColor: primaryColor,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _isCreatingAlarm ? null : _createWakeAlarm,
                  icon: _isCreatingAlarm
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: primaryColor,
                          ),
                        )
                      : Icon(Icons.alarm_add_rounded, color: primaryColor),
                  label: Text(
                    _isCreatingAlarm
                        ? 'Membuat Alarm...'
                        : 'Buat Alarm Bangun ${_formatTime(_wakeTime)}',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: BorderSide(color: primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                CustomButton(
                  label: _isSaving ? 'Menyimpan...' : 'Simpan Jadwal',
                  onPressed: _saveSchedule,
                  icon: _saved ? Icons.check_rounded : Icons.save_outlined,
                  isLoading: _isSaving,
                ),
                const SizedBox(height: 20),
                if (_saved)
                  _SavedInfoBox(
                    sleepTime: _formatTime(_sleepTime),
                    wakeTime: _formatTime(_wakeTime),
                    primaryColor: primaryColor,
                  ),
              ] else
                _SavedScheduleList(
                  activeSchedule: sleepProvider.schedule,
                  schedules: sleepProvider.savedSchedules,
                  isDark: isDark,
                  primaryColor: primaryColor,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                  onUse: _useSavedSchedule,
                  onDelete: _deleteSavedSchedule,
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanMenuTabs extends StatelessWidget {
  final int selectedIndex;
  final bool isDark;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;
  final ValueChanged<int> onChanged;

  const _PlanMenuTabs({
    required this.selectedIndex,
    required this.isDark,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Row(
        children: [
          _PlanMenuButton(
            label: 'Set Jadwal',
            icon: Icons.edit_calendar_outlined,
            selected: selectedIndex == 0,
            primaryColor: primaryColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: () => onChanged(0),
          ),
          _PlanMenuButton(
            label: 'Tersimpan',
            icon: Icons.bookmark_border_rounded,
            selected: selectedIndex == 1,
            primaryColor: primaryColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _PlanMenuButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;
  final VoidCallback onTap;

  const _PlanMenuButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 46,
          decoration: BoxDecoration(
            color: selected ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : secondaryColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : secondaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedInfoBox extends StatelessWidget {
  final String sleepTime;
  final String wakeTime;
  final Color primaryColor;

  const _SavedInfoBox({
    required this.sleepTime,
    required this.wakeTime,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primaryColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: primaryColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Jadwal tidur disimpan:\nTidur $sleepTime • Bangun $wakeTime',
              style: TextStyle(color: primaryColor, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedScheduleList extends StatelessWidget {
  final SleepSchedule activeSchedule;
  final List<SleepSchedule> schedules;
  final bool isDark;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;
  final ValueChanged<SleepSchedule> onUse;
  final ValueChanged<SleepSchedule> onDelete;

  const _SavedScheduleList({
    required this.activeSchedule,
    required this.schedules,
    required this.isDark,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onUse,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.bookmark_add_outlined, color: primaryColor, size: 34),
            const SizedBox(height: 10),
            Text(
              'Belum ada jadwal tersimpan',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Buat jadwal dari menu Set Jadwal, lalu simpan agar muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: secondaryColor,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: schedules.map((schedule) {
        final active =
            schedule.targetSleepTime == activeSchedule.targetSleepTime &&
                schedule.targetWakeTime == activeSchedule.targetWakeTime;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _SavedScheduleCard(
            schedule: schedule,
            active: active,
            isDark: isDark,
            primaryColor: primaryColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onUse: () => onUse(schedule),
            onDelete: () => onDelete(schedule),
          ),
        );
      }).toList(),
    );
  }
}

class _SavedScheduleCard extends StatelessWidget {
  final SleepSchedule schedule;
  final bool active;
  final bool isDark;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;
  final VoidCallback onUse;
  final VoidCallback onDelete;

  const _SavedScheduleCard({
    required this.schedule,
    required this.active,
    required this.isDark,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onUse,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active
              ? primaryColor.withOpacity(.65)
              : (isDark ? AppColors.dividerDark : AppColors.dividerLight),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(.13),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.bedtime_rounded, color: primaryColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.name,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tidur ${schedule.targetSleepTime} • Bangun ${schedule.targetWakeTime}',
                      style: TextStyle(
                        color: secondaryColor,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color:
                      isDark ? AppColors.badSleepDark : AppColors.badSleepLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: active ? null : onUse,
              icon: Icon(active
                  ? Icons.check_rounded
                  : Icons.playlist_add_check_rounded),
              label: Text(active ? 'Sedang Dipakai' : 'Pakai Jadwal Ini'),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: BorderSide(color: primaryColor.withOpacity(.4)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelTimeCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final TimeOfDay time;
  final bool isDark;
  final ValueChanged<TimeOfDay> onChanged;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;

  const _WheelTimeCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.time,
    required this.isDark,
    required this.onChanged,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final hour = time.hour;
    final minute = time.minute;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: cardColor.withOpacity(isDark ? .9 : 1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 116,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(.03)
                  : AppColors.surfaceLight.withOpacity(.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _NumberWheel(
                  value: hour,
                  min: 0,
                  max: 23,
                  primaryColor: primaryColor,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                  onChanged: (value) => onChanged(
                    TimeOfDay(hour: value, minute: minute),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    ':',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _NumberWheel(
                  value: minute,
                  min: 0,
                  max: 59,
                  primaryColor: primaryColor,
                  textColor: textColor,
                  secondaryColor: secondaryColor,
                  onChanged: (value) => onChanged(
                    TimeOfDay(hour: hour, minute: value),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AgeRecommendationCard extends StatelessWidget {
  final int? age;
  final bool isDark;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;
  final VoidCallback onSetAge;

  const _AgeRecommendationCard({
    required this.age,
    required this.isDark,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onSetAge,
  });

  @override
  Widget build(BuildContext context) {
    final recommendation =
        age == null ? null : SleepCalculator.getRecommendationForAge(age!);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: age == null
            ? (isDark
                ? AppColors.surfaceDark
                : AppColors.overSleepLight.withOpacity(.16))
            : primaryColor.withOpacity(isDark ? .16 : .10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: age == null
              ? (isDark ? AppColors.dividerDark : const Color(0xFFF2D28B))
              : primaryColor.withOpacity(.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: age == null
                  ? AppColors.overSleepLight.withOpacity(.18)
                  : primaryColor.withOpacity(.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              age == null
                  ? Icons.person_add_alt_1_rounded
                  : Icons.bedtime_rounded,
              color: age == null ? AppColors.overSleepLight : primaryColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  age == null
                      ? 'Isi usia terlebih dahulu'
                      : 'Rekomendasi ${recommendation!.rangeText}',
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  age == null
                      ? 'Kebutuhan tidur berbeda untuk tiap usia.'
                      : '${recommendation!.label}, usia $age tahun.',
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onSetAge,
            child: Text(age == null ? 'Isi' : 'Ubah'),
          ),
        ],
      ),
    );
  }
}

class _NumberWheel extends StatefulWidget {
  final int value;
  final int min;
  final int max;
  final Color primaryColor;
  final Color textColor;
  final Color secondaryColor;
  final ValueChanged<int> onChanged;

  const _NumberWheel({
    required this.value,
    required this.min,
    required this.max,
    required this.primaryColor,
    required this.textColor,
    required this.secondaryColor,
    required this.onChanged,
  });

  @override
  State<_NumberWheel> createState() => _NumberWheelState();
}

class _NumberWheelState extends State<_NumberWheel> {
  late final FixedExtentScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FixedExtentScrollController(
      initialItem: widget.value - widget.min,
    );
  }

  @override
  void didUpdateWidget(covariant _NumberWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.hasClients) {
      _controller.animateToItem(
        widget.value - widget.min,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _format(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final count = widget.max - widget.min + 1;
    return SizedBox(
      width: 78,
      height: 112,
      child: ListWheelScrollView.useDelegate(
        controller: _controller,
        itemExtent: 34,
        diameterRatio: 1.35,
        perspective: .002,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (index) =>
            widget.onChanged(widget.min + index),
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          builder: (context, index) {
            final value = widget.min + index;
            final selected = value == widget.value;
            return Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 120),
                style: TextStyle(
                  color: selected
                      ? widget.textColor
                      : widget.secondaryColor.withOpacity(.55),
                  fontSize: selected ? 24 : 16,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
                child: Text(_format(value)),
              ),
            );
          },
        ),
      ),
    );
  }
}
