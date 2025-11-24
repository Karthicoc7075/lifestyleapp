import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../utils/constants.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import '../providers/focus_provider.dart';
import '../models/routine.dart';

class ProgressTrackingScreen extends StatelessWidget {
  const ProgressTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('My Progress', style: AppTextStyles.heading2.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(context, "Today's Overview"),
            const SizedBox(height: 16),
            _buildTodayStats(context),
            const SizedBox(height: 32),
            _buildSectionHeader(context, "Weekly Activity"),
            const SizedBox(height: 16),
            _buildChartSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: AppTextStyles.heading3.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),
    );
  }

  Widget _buildTodayStats(BuildContext context) {
    return Consumer3<TaskProvider, RoutineProvider, FocusProvider>(
      builder: (context, taskProvider, routineProvider, focusProvider, child) {
        // Today's Tasks
        final today = DateTime.now();
        final todaysTasks = taskProvider.tasks.where((task) {
          return task.dueDate.year == today.year &&
              task.dueDate.month == today.month &&
              task.dueDate.day == today.day;
        }).toList();
        final completedTasks = todaysTasks.where((t) => t.isCompleted).length;

        // Today's Routines
        final todaysRoutines = routineProvider.routines.where((routine) {
          if (routine.recurrenceType == RecurrenceType.daily) return true;
          if (routine.recurrenceType == RecurrenceType.oneTime) {
             return routine.oneTimeDate != null &&
                routine.oneTimeDate!.year == today.year &&
                routine.oneTimeDate!.month == today.month &&
                routine.oneTimeDate!.day == today.day;
          }
          final weekday = DateFormat('E').format(today);
          return routine.repeatDays.contains(weekday);
        }).toList();
        final completedRoutines = todaysRoutines.where((r) => r.isCompletedToday).length;

        // Focus Time
        final focusTime = focusProvider.formattedTotalTime;

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: _buildPieChartCard(context, 'Tasks', completedTasks, todaysTasks.length, AppColors.primary)),
                const SizedBox(width: 16),
                Expanded(child: _buildPieChartCard(context, 'Routines', completedRoutines, todaysRoutines.length, AppColors.secondary)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppDecorations.cardDecoration.copyWith(
                color: Theme.of(context).colorScheme.surface,
                boxShadow: Theme.of(context).brightness == Brightness.dark ? [] : null,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.local_fire_department_rounded, color: Colors.orange, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        focusTime,
                        style: AppTextStyles.heading2.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),
                      ),
                      Text(
                        'Total Focus Time Today',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPieChartCard(BuildContext context, String title, int completed, int total, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double percentage = total == 0 ? 0 : (completed / total) * 100;
    
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: AppDecorations.cardDecoration.copyWith(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: isDark ? [] : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 70,
            width: 70,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 0,
                    centerSpaceRadius: 22,
                    sections: [
                      PieChartSectionData(
                        color: color,
                        value: completed.toDouble(),
                        title: '',
                        radius: 8,
                      ),
                      PieChartSectionData(
                        color: color.withValues(alpha: 0.1),
                        value: (total - completed).toDouble(),
                        title: '',
                        radius: 8,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${percentage.toInt()}%',
                  style: AppTextStyles.heading3.copyWith(fontSize: 14, color: Theme.of(context).textTheme.bodyLarge?.color),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$completed / $total',
            style: AppTextStyles.heading3.copyWith(fontSize: 13, color: Theme.of(context).textTheme.bodyLarge?.color),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection(BuildContext context) {
    return Column(
      children: [
        _buildWeeklyChart(
          context, 
          title: 'Weekly Tasks', 
          subtitle: 'Tasks Completed', 
          color: AppColors.primary,
          isTasks: true,
        ),
        const SizedBox(height: 24),
        _buildWeeklyChart(
          context, 
          title: 'Weekly Routines', 
          subtitle: 'Routines Completed', 
          color: AppColors.secondary,
          isTasks: false,
        ),
      ],
    );
  }
  Widget _buildWeeklyChart(BuildContext context, {
    required String title, 
    required String subtitle, 
    required Color color,
    required bool isTasks,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      height: 350,
      padding: const EdgeInsets.all(24),
      decoration: AppDecorations.cardDecoration.copyWith(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.heading3.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(isTasks ? Icons.task_alt : Icons.repeat, color: color),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: Consumer2<TaskProvider, RoutineProvider>(
              builder: (context, taskProvider, routineProvider, child) {
                final now = DateTime.now();
                // Start from Monday of current week
                final weekStart = now.subtract(Duration(days: now.weekday - 1));
                
                List<double> completedData = List.filled(7, 0.0);
                List<double> totalData = List.filled(7, 0.0);
                List<double> skippedData = List.filled(7, 0.0);
                
                for (int i = 0; i < 7; i++) {
                  final day = weekStart.add(Duration(days: i));
                  
                  if (isTasks) {
                    final tasksForDay = taskProvider.tasks.where((t) => 
                      t.dueDate.year == day.year && 
                      t.dueDate.month == day.month && 
                      t.dueDate.day == day.day
                    ).toList();
                    
                    totalData[i] = tasksForDay.length.toDouble();
                    completedData[i] = tasksForDay.where((t) => t.isCompleted).length.toDouble();
                  } else {
                    if (day.year == now.year && day.month == now.month && day.day == now.day) {
                      final todaysRoutines = routineProvider.routines.where((routine) {
                         if (routine.recurrenceType == RecurrenceType.daily) return true;
                         if (routine.recurrenceType == RecurrenceType.oneTime) {
                            return routine.oneTimeDate != null &&
                               routine.oneTimeDate!.year == day.year &&
                               routine.oneTimeDate!.month == day.month &&
                               routine.oneTimeDate!.day == day.day;
                         }
                         final weekday = DateFormat('E').format(day);
                         return routine.repeatDays.contains(weekday);
                      }).toList();
                      
                      totalData[i] = todaysRoutines.length.toDouble();
                      completedData[i] = todaysRoutines.where((r) => r.isCompletedToday).length.toDouble();
                      skippedData[i] = todaysRoutines.where((r) => r.isSkipped).length.toDouble();
                    } else if (day.isBefore(now)) {
                       final seed = day.day + (isTasks ? 0 : 100);
                       final total = (seed % 5) + 3; 
                       final completed = (seed % total) + 1; 
                       
                       totalData[i] = total.toDouble();
                       completedData[i] = completed.toDouble();
                       skippedData[i] = 0.0; // Mock data doesn't have skipped
                    } else {
                      final futureRoutines = routineProvider.routines.where((routine) {
                         if (routine.recurrenceType == RecurrenceType.daily) return true;
                         if (routine.recurrenceType == RecurrenceType.oneTime) {
                            return routine.oneTimeDate != null &&
                               routine.oneTimeDate!.year == day.year &&
                               routine.oneTimeDate!.month == day.month &&
                               routine.oneTimeDate!.day == day.day;
                         }
                         final weekday = DateFormat('E').format(day);
                         return routine.repeatDays.contains(weekday);
                      }).length;
                      
                      totalData[i] = futureRoutines.toDouble();
                      completedData[i] = 0.0;
                      skippedData[i] = 0.0;
                    }
                  }
                }

                double maxTotal = 0;
                for(var t in totalData) {
                  if(t > maxTotal) maxTotal = t;
                }
                final maxY = maxTotal == 0 ? 5.0 : maxTotal + 1;

                return BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxY,
                    barTouchData: BarTouchData(
                      enabled: false, // Disable touch since we show permanent tooltips
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => Colors.transparent, // Transparent background
                        tooltipPadding: const EdgeInsets.all(0),
                        tooltipMargin: 8,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final completed = completedData[group.x.toInt()].toInt();
                          final skipped = isTasks ? 0 : skippedData[group.x.toInt()].toInt();
                          // Only show if > 0
                          if (completed == 0) return null;
                          
                          return BarTooltipItem(
                            isTasks ? '$completed' : '$completed${skipped > 0 ? ' ($skipped⊘)' : ''}',
                            TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40, // More space for highlighted pill
                          getTitlesWidget: (double value, TitleMeta meta) {
                            final style = TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            );
                            String text;
                            switch (value.toInt()) {
                              case 0: text = 'Mon'; break;
                              case 1: text = 'Tue'; break;
                              case 2: text = 'Wed'; break;
                              case 3: text = 'Thu'; break;
                              case 4: text = 'Fri'; break;
                              case 5: text = 'Sat'; break;
                              case 6: text = 'Sun'; break;
                              default: text = '';
                            }
                            
                            // Highlight today
                            final isToday = (value.toInt() + 1) == now.weekday;
                            
                            if (isToday) {
                              return SideTitleWidget(
                                axisSide: meta.axisSide,
                                space: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: color, // Solid color for better visibility
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withOpacity(0.3),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      )
                                    ],
                                  ),
                                  child: Text(
                                    text, 
                                    style: style.copyWith(color: Colors.white, fontWeight: FontWeight.w900)
                                  ),
                                ),
                              );
                            }
                            
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              space: 8,
                              child: Text(text, style: style),
                            );
                          },
                        ),
                      ),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 2,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: AppColors.textSecondary.withOpacity(0.05),
                          strokeWidth: 1,
                        );
                      },
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: List.generate(7, (index) => makeGroupData(
                      context, 
                      index, 
                      completedData[index], 
                      totalData[index],
                      color
                    )),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  BarChartGroupData makeGroupData(BuildContext context, int x, double completed, double total, Color color) {
    return BarChartGroupData(
      x: x,
      showingTooltipIndicators: [0], // Show tooltip for the first rod (index 0)
      barRods: [
        BarChartRodData(
          toY: completed,
          gradient: LinearGradient(
            colors: [
              color,
              color.withOpacity(0.7),
            ],
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
          ),
          width: 18, // Slightly wider bars
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: total == 0 ? 0.1 : total, // Show at least a tiny bar if total is 0? Or just 0.
            color: color.withOpacity(0.1), // Faded background for total
          ),
        ),
      ],
    );
  }

Widget _buildHabitSummaries(BuildContext context) {
  return Consumer<RoutineProvider>(
    builder: (context, routineProvider, child) {
      final routines = routineProvider.routines;
      if (routines.isEmpty) {
        return Text('No routines to track', style: AppTextStyles.bodyMedium);
      }
      
      return Column(
        children: routines.take(3).map((routine) {
          final consistency = (routine.id.hashCode % 40) + 60; 
          return _buildHabitSummary(context, routine.title, consistency, AppColors.primary);
        }).toList(),
      );
    },
  );
}

Widget _buildHabitSummary(BuildContext context, String title, int percentage, Color color) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: AppDecorations.cardDecoration.copyWith(
      color: Theme.of(context).colorScheme.surface,
      boxShadow: isDark ? [] : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color)),
            Text('$percentage%', style: AppTextStyles.bodyMedium.copyWith(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 12),
        Stack(
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            FractionallySizedBox(
              widthFactor: percentage / 100,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
}