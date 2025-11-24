import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/theme_provider.dart';
import '../models/task.dart';
import '../models/routine.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, MMMM d').format(now);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, formattedDate),
              const SizedBox(height: 32),
              _buildSummaryCards(context),
              const SizedBox(height: 16),
              _buildFocusTimerCard(context),
              const SizedBox(height: 32),
              _buildSectionHeader(context, "Today's Schedule"),
              const SizedBox(height: 16),
              _buildScheduleList(context),
              const SizedBox(height: 32),
              _buildSectionHeader(context, "Routine Progress"),
              const SizedBox(height: 16),
              _buildRoutineProgress(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String date) {
    return FutureBuilder<String>(
      future: _loadUserName(),
      builder: (context, snapshot) {
        final userName = snapshot.data ?? 'Karthi';
        final initials = _getInitials(userName);
        
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date.toUpperCase(),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hello, $userName',
                    style: AppTextStyles.heading1.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),
                  ),
                ],
              ),
            ),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'K';
    final parts = name.trim().split(' ');
    if (parts.length == 1) {
      return parts[0][0].toUpperCase();
    }
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  Future<String> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('userName') ?? 'Karthi';
  }

  Widget _buildSummaryCards(BuildContext context) {
    return Consumer2<TaskProvider, RoutineProvider>(
      builder: (context, taskProvider, routineProvider, child) {
        // Filter tasks for today
        final today = DateTime.now();
        final todaysTasks = taskProvider.tasks.where((task) {
          return task.dueDate.year == today.year &&
              task.dueDate.month == today.month &&
              task.dueDate.day == today.day;
        }).toList();
        
        final completedTasksToday = todaysTasks.where((t) => t.isCompleted).length;

        // Filter routines for today
        final todaysRoutines = routineProvider.routines.where((routine) {
          if (routine.recurrenceType == RecurrenceType.daily) return true;
          if (routine.recurrenceType == RecurrenceType.oneTime) {
             return routine.oneTimeDate != null &&
                routine.oneTimeDate!.year == today.year &&
                routine.oneTimeDate!.month == today.month &&
                routine.oneTimeDate!.day == today.day;
          }
          // Weekly/Custom logic
          final weekday = DateFormat('E').format(today);
          return routine.repeatDays.contains(weekday);
        }).toList();

        final completedRoutinesToday = todaysRoutines.where((r) => r.isCompletedToday).length;

        return Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                context,
                'Tasks Done',
                '$completedTasksToday',
                'of ${todaysTasks.length}',
                Icons.check_circle_outline_rounded,
                AppColors.primaryGradient,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                context,
                'Routines',
                '$completedRoutinesToday',
                'of ${todaysRoutines.length}',
                Icons.repeat_rounded,
                AppColors.secondaryGradient,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard(BuildContext context, String title, String count, String subtitle, IconData icon, LinearGradient gradient) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient.colors.first.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            count,
            style: AppTextStyles.heading2.copyWith(fontSize: 32, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTextStyles.bodyMedium.copyWith(color: Colors.white.withOpacity(0.8)),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildFocusTimerCard(BuildContext context) {
    return Consumer<FocusProvider>(
      builder: (context, focusProvider, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: AppDecorations.cardDecoration.copyWith(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: isDark ? [] : null,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Focus Session',
                    style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    focusProvider.formattedTime,
                    style: AppTextStyles.heading2.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => focusProvider.toggleTimer(),
                icon: Icon(focusProvider.isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
                label: Text(focusProvider.isRunning ? 'Stop' : 'Start'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: focusProvider.isRunning ? AppColors.error : AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: AppTextStyles.heading3.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color),
    );
  }

  Widget _buildScheduleList(BuildContext context) {
    return Consumer<TaskProvider>(
      builder: (context, taskProvider, child) {
        // Filter tasks for today
        final today = DateTime.now();
        final todaysTasks = taskProvider.tasks.where((task) {
          return task.dueDate.year == today.year &&
              task.dueDate.month == today.month &&
              task.dueDate.day == today.day;
        }).toList();

        if (todaysTasks.isEmpty) {
          return _buildEmptyState(context, 'No tasks for today');
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: todaysTasks.length,
          itemBuilder: (context, index) {
            final task = todaysTasks[index];
            return _buildTaskItem(context, task, taskProvider);
          },
        );
      },
    );
  }

  Widget _buildTaskItem(BuildContext context, Task task, TaskProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: AppDecorations.cardDecoration.copyWith(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: isDark ? [] : null,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Transform.scale(
          scale: 1.2,
          child: Checkbox(
            value: task.isCompleted,
            activeColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            side: BorderSide(color: AppColors.textSecondary.withValues(alpha: 0.5), width: 2),
            onChanged: (value) {
              provider.toggleTaskStatus(task.id);
            },
          ),
        ),
        title: Text(
          task.title,
          style: AppTextStyles.bodyLarge.copyWith(
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted ? AppColors.textSecondary : Theme.of(context).textTheme.bodyLarge?.color,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          DateFormat('h:mm a').format(task.dueDate),
          style: AppTextStyles.bodyMedium,
        ),
        trailing: PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: AppColors.textSecondary),
          onSelected: (value) {
            if (value == 'delete') {
              _showDeleteConfirmation(context, task, provider);
            } else if (value == 'edit') {
              _showEditTaskSheet(context, task, provider);
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(
              value: 'edit',
              child: Text('Edit'),
            ),
            const PopupMenuItem<String>(
              value: 'delete',
              child: Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoutineProgress(BuildContext context) {
    return Consumer<RoutineProvider>(
      builder: (context, routineProvider, child) {
        // Filter routines for today
        final today = DateTime.now();
        final todaysRoutines = routineProvider.routines.where((routine) {
          if (routine.recurrenceType == RecurrenceType.daily) return true;
          if (routine.recurrenceType == RecurrenceType.oneTime) {
             return routine.oneTimeDate != null &&
                routine.oneTimeDate!.year == today.year &&
                routine.oneTimeDate!.month == today.month &&
                routine.oneTimeDate!.day == today.day;
          }
          // Weekly/Custom logic
          final weekday = DateFormat('E').format(today);
          return routine.repeatDays.contains(weekday);
        }).toList();

        if (todaysRoutines.isEmpty) {
          return _buildEmptyState(context, 'No routines scheduled for today');
        }

        final allCompleted = todaysRoutines.isNotEmpty && todaysRoutines.every((r) => r.isCompletedToday);

        return Column(
          children: [
            if (allCompleted)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.celebration_rounded, color: AppColors.success),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Today's Routine Complete!",
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ...todaysRoutines.map((routine) => _buildRoutineItem(context, routine, routineProvider)),
          ],
        );
      },
    );
  }

  Widget _buildRoutineItem(BuildContext context, Routine routine, RoutineProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: AppDecorations.cardDecoration.copyWith(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: isDark ? [] : null,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: routine.isSkipped 
                ? AppColors.textSecondary.withValues(alpha: 0.1) 
                : AppColors.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.repeat_rounded, 
            color: routine.isSkipped ? AppColors.textSecondary : AppColors.secondary
          ),
        ),
        title: Text(
          routine.title,
          style: AppTextStyles.bodyLarge.copyWith(
            fontWeight: FontWeight.w600, 
            color: routine.isSkipped ? AppColors.textSecondary : Theme.of(context).textTheme.bodyLarge?.color,
            decoration: routine.isSkipped ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          routine.time.format(context),
          style: AppTextStyles.bodyMedium.copyWith(
             color: routine.isSkipped ? AppColors.textSecondary : null,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (routine.isSkipped)
              InkWell(
                onTap: () => _showUnskipConfirmation(context, routine, provider),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    'Skipped',
                    style: AppTextStyles.bodyMedium.copyWith(color: Colors.orange, fontWeight: FontWeight.bold),
                  ),
                ),
              )
            else ...[
              IconButton(
                icon: Icon(Icons.skip_next_rounded, color: AppColors.textSecondary),
                onPressed: () => _showSkipConfirmation(context, routine, provider),
              ),
              Transform.scale(
                scale: 1.2,
                child: Checkbox(
                  value: routine.isCompletedToday,
                  activeColor: AppColors.secondary,
                  shape: CircleBorder(),
                  onChanged: (value) {
                    provider.toggleRoutineCompletion(routine.id);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Text(
        message,
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
      ),
    );
  }

  void _showSkipConfirmation(BuildContext context, Routine routine, RoutineProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Skip Routine'),
        content: const Text('Confirm to skip this routine for today?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.skipRoutine(routine.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Skip', style: TextStyle(color: AppColors.secondary)),
          ),
        ],
      ),
    );
  }

  void _showUnskipConfirmation(BuildContext context, Routine routine, RoutineProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unskip Routine'),
        content: const Text('Are you sure you want to unskip this routine?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.skipRoutine(routine.id); // Toggles back to unskipped
              Navigator.of(ctx).pop();
            },
            child: const Text('Unskip', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Task task, TaskProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteTask(task.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _showEditTaskSheet(BuildContext context, Task task, TaskProvider provider) {
    // Reusing the task sheet logic from TaskManagementScreen would be ideal,
    // but for now we'll implement a simplified version or duplicate the logic to avoid circular dependencies if not refactored.
    // Ideally, _showTaskSheet should be a shared widget or mixin.
    // For this implementation, I will assume we can't easily import TaskManagementScreen's private method.
    // So I will implement a basic edit sheet here.
    
    final titleController = TextEditingController(text: task.title);
    final descriptionController = TextEditingController(text: task.description);
    String priority = task.priority;
    DateTime selectedDate = task.dueDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            top: 24,
            left: 24,
            right: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Edit Task', style: AppTextStyles.heading2),
              const SizedBox(height: 24),
              TextField(
                controller: titleController,
                decoration: InputDecoration(labelText: 'Title', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: InputDecoration(labelText: 'Description', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Priority', style: AppTextStyles.heading3.copyWith(fontSize: 16)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: priority,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: ['High', 'Medium', 'Low']
                              .map((e) => DropdownMenuItem(value: e, child: Text(e, style: AppTextStyles.bodyLarge)))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) setState(() => priority = value);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Due Date', style: AppTextStyles.heading3.copyWith(fontSize: 16)),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null) setState(() => selectedDate = date);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today, size: 16, color: AppColors.textSecondary),
                                const SizedBox(width: 8),
                                Text(DateFormat('MMM d').format(selectedDate), style: AppTextStyles.bodyLarge),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    if (titleController.text.isNotEmpty) {
                      provider.editTask(
                        task.id,
                        titleController.text,
                        descriptionController.text,
                        selectedDate,
                        priority,
                      );
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text('Save Changes', style: AppTextStyles.button.copyWith(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
