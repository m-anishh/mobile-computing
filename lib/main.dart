import 'package:flutter/material.dart';

// =============================================================
//  Attendance History — Flutter UI Assignment (single file)
//
//  Matches the provided design, plus extra features:
//   1. "Log Attendance Today" actually logs today (updates the
//      grid, total days, and attendance %) with an undo option.
//   2. Tap any day cell to see its details in a bottom sheet
//      and change its status (Present / Leave / Off).
//   3. Dark mode toggle (in the top-right menu).
//   4. Current streak counter chip on the summary card.
//   5. Animated count-up for the big total number.
// =============================================================

void main() => runApp(const AttendanceApp());

class AttendanceApp extends StatefulWidget {
  const AttendanceApp({super.key});

  @override
  State<AttendanceApp> createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Attendance History',
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF4F6FB),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF10141C),
      ),
      home: AttendanceHistoryScreen(onToggleTheme: _toggleTheme),
    );
  }
}

/// Status of a single day in the activity grid.
enum DayStatus { present, leave, off }

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  // ---- Design colors ----
  static const Color primaryBlue = Color(0xFF1A5CD6);
  static const Color presentGreen = Color(0xFF2E7D32);
  static const Color leaveBlue = Color(0xFFB9CFF2);

  static const List<String> dayLabels = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
  ];

  // 5 weeks x 7 days (Mon..Sun), matching the mockup.
  final List<List<DayStatus>> weeks = [
    [DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.off, DayStatus.off],
    [DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.off, DayStatus.off],
    [DayStatus.present, DayStatus.present, DayStatus.leave,   DayStatus.present, DayStatus.present, DayStatus.off, DayStatus.off],
    [DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.present, DayStatus.off, DayStatus.off],
    [DayStatus.present, DayStatus.present, DayStatus.off,     DayStatus.off,     DayStatus.off,     DayStatus.off, DayStatus.off],
  ];

  int totalDaysPresent = 142;
  bool loggedToday = false;

  /// Today = week 5, Wednesday (the first empty weekday in the grid).
  static const int todayWeek = 4;
  static const int todayDay = 2;

  int get attendancePercent {
    final workdayCells = <DayStatus>[];
    for (final week in weeks) {
      workdayCells.addAll(week.sublist(0, 5)); // Mon..Fri only
    }
    final present = workdayCells.where((s) => s == DayStatus.present).length;
    return ((present / workdayCells.length) * 100).round();
  }

  /// Consecutive present weekdays counting backwards from the most
  /// recent present day.
  int get currentStreak {
    final flat = <DayStatus>[];
    for (final week in weeks) {
      flat.addAll(week.sublist(0, 5));
    }
    int streak = 0;
    bool started = false;
    for (final s in flat.reversed) {
      if (s == DayStatus.present) {
        streak++;
        started = true;
      } else if (started) {
        break;
      }
    }
    return streak;
  }

  // ---- Extra feature 1: log today's attendance ----
  void _logToday() {
    if (loggedToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You've already logged attendance today.")),
      );
      return;
    }
    setState(() {
      weeks[todayWeek][todayDay] = DayStatus.present;
      totalDaysPresent++;
      loggedToday = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Attendance logged for today ✔'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              weeks[todayWeek][todayDay] = DayStatus.off;
              totalDaysPresent--;
              loggedToday = false;
            });
          },
        ),
      ),
    );
  }

  // ---- Extra feature 2: tap a cell for details / editing ----
  void _showDayDetails(int weekIndex, int dayIndex) {
    final status = weeks[weekIndex][dayIndex];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${dayLabels[dayIndex]}, Week ${weekIndex + 1}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Status: ${_statusLabel(status)}',
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Change status',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: DayStatus.values.map((s) {
                  final selected = s == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(_statusLabel(s)),
                      selected: selected,
                      selectedColor: _statusColor(s).withOpacity(0.25),
                      onSelected: (_) {
                        setState(() => weeks[weekIndex][dayIndex] = s);
                        Navigator.pop(context);
                      },
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  String _statusLabel(DayStatus s) {
    switch (s) {
      case DayStatus.present:
        return 'Present';
      case DayStatus.leave:
        return 'Leave';
      case DayStatus.off:
        return 'Off';
    }
  }

  Color _statusColor(DayStatus s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (s) {
      case DayStatus.present:
        return presentGreen;
      case DayStatus.leave:
        return leaveBlue;
      case DayStatus.off:
        return isDark ? const Color(0xFF232B3B) : const Color(0xFFE7EEFA);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1A2130) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0B1B3F);
    final subtleText =
        isDark ? const Color(0xFF9AA3B5) : const Color(0xFF8A93A6);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(
          children: [
            const Icon(Icons.history, color: primaryBlue, size: 26),
            const SizedBox(width: 10),
            Text(
              'Attendance History',
              style: TextStyle(
                color: textColor,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          // Extra feature 3: dark mode toggle in the kebab menu.
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: primaryBlue),
            onSelected: (value) {
              if (value == 'theme') widget.onToggleTheme();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(isDark ? Icons.light_mode : Icons.dark_mode, size: 20),
                    const SizedBox(width: 10),
                    Text(isDark ? 'Light mode' : 'Dark mode'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCard(),
              const SizedBox(height: 24),
              _buildActivityHeader(textColor, subtleText),
              const SizedBox(height: 12),
              _buildActivityCard(cardColor, subtleText),
              const SizedBox(height: 24),
              Text(
                'ACTIONS',
                style: TextStyle(
                  color: subtleText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              _buildLogButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: primaryBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL DAYS PRESENT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
              // Extra feature 4: streak chip.
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department,
                        color: Color(0xFFFFB74D), size: 15),
                    const SizedBox(width: 4),
                    Text(
                      '$currentStreak day streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              // Extra feature 5: animated count-up on the total.
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: totalDaysPresent),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'days in 2026',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF4CD964),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$attendancePercent% Attendance',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 18),
              const Icon(Icons.trending_up, color: Colors.white, size: 18),
              const SizedBox(width: 5),
              const Text(
                '+2% vs last month',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivityHeader(Color textColor, Color subtleText) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'Activity',
          style: TextStyle(
            color: textColor,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '2026',
          style: TextStyle(
            color: subtleText,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildActivityCard(Color cardColor, Color subtleText) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: dayLabels
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          color: subtleText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          ...List.generate(weeks.length, (w) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: List.generate(7, (d) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _showDayDetails(w, d),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            decoration: BoxDecoration(
                              color: _statusColor(weeks[w][d]),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem(presentGreen, 'Present'),
              const SizedBox(width: 20),
              _legendItem(leaveBlue, 'Leave'),
              const SizedBox(width: 20),
              _legendItem(_statusColor(DayStatus.off), 'Off'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildLogButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: _logToday,
        style: ElevatedButton.styleFrom(
          backgroundColor: loggedToday ? presentGreen : primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(loggedToday ? Icons.check : Icons.check_circle, size: 20),
        label: Text(
          loggedToday ? 'Logged for Today' : 'Log Attendance Today',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
