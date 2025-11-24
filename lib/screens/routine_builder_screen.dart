import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/routine_provider.dart';
import '../utils/constants.dart';
import '../models/routine.dart';

class RoutineBuilderScreen extends StatelessWidget {
  const RoutineBuilderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('My Routines', style: AppTextStyles.heading2.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
      ),
      body: Consumer<RoutineProvider>(
        builder: (context, routineProvider, child) {
          final routines = routineProvider.routines;
          if (routines.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.schedule_rounded, size: 80, color: AppColors.secondary.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  Text('No routines yet', style: AppTextStyles.heading3.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text('Build a habit stack!', style: AppTextStyles.bodyMedium),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: routines.length,
            itemBuilder: (context, index) {
              final routine = routines[index];
              return _buildRoutineItem(context, routine, routineProvider);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddRoutineSheet(context),
        backgroundColor: AppColors.secondary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('New Routine', style: AppTextStyles.button),
        elevation: 4,
      ),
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
            color: AppColors.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.repeat_rounded, color: AppColors.secondary),
        ),
        title: Text(
          routine.title,
          style: AppTextStyles.bodyLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Icon(Icons.access_time_rounded, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                routine.time.format(context),
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _getRecurrenceText(routine),
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: AppColors.textSecondary),
          onSelected: (value) {
            if (value == 'delete') {
              provider.deleteRoutine(routine.id);
            } else if (value == 'edit') {
              _showEditRoutineSheet(context, routine, provider);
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

  String _getRecurrenceText(Routine routine) {
    switch (routine.recurrenceType) {
      case RecurrenceType.daily:
        return 'Daily';
      case RecurrenceType.weekly:
        return 'Weekly (${routine.repeatDays.join(", ")})';
      case RecurrenceType.oneTime:
        return 'One Time (${routine.oneTimeDate != null ? DateFormat('MMM d').format(routine.oneTimeDate!) : 'Date not set'})';
      case RecurrenceType.custom:
        return 'Custom (${routine.repeatDays.join(", ")})';
    }
  }

  void _showAddRoutineSheet(BuildContext context) {
    _showRoutineSheet(context, null);
  }

  void _showEditRoutineSheet(BuildContext context, Routine routine, RoutineProvider provider) {
    _showRoutineSheet(context, routine);
  }

  void _showRoutineSheet(BuildContext context, Routine? routine) {
    final isEditing = routine != null;
    final titleController = TextEditingController(text: routine?.title ?? '');
    TimeOfDay selectedTime = routine?.time ?? TimeOfDay.now();
    RecurrenceType recurrenceType = routine?.recurrenceType ?? RecurrenceType.daily;
    List<String> selectedDays = routine?.repeatDays.toList() ?? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    DateTime? oneTimeDate = routine?.oneTimeDate ?? DateTime.now();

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
              Text(isEditing ? 'Edit Routine' : 'New Routine', style: AppTextStyles.heading2),
              const SizedBox(height: 24),
              TextField(
                controller: titleController,
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Routine Name',
                  labelStyle: AppTextStyles.bodyMedium,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.textSecondary.withValues(alpha: 0.2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.secondary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Time', style: AppTextStyles.heading3.copyWith(fontSize: 16)),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: selectedTime,
                            );
                            if (time != null) setState(() => selectedTime = time);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.access_time, size: 16, color: AppColors.textSecondary),
                                const SizedBox(width: 8),
                                Text(selectedTime.format(context), style: AppTextStyles.bodyLarge),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Recurrence', style: AppTextStyles.heading3.copyWith(fontSize: 16)),
              const SizedBox(height: 8),
              DropdownButtonFormField<RecurrenceType>(
                value: recurrenceType,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: RecurrenceType.values
                    .map((e) => DropdownMenuItem(value: e, child: Text(e.toString().split('.').last, style: AppTextStyles.bodyLarge)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => recurrenceType = value);
                },
              ),
              if (recurrenceType == RecurrenceType.weekly || recurrenceType == RecurrenceType.custom) ...[
                const SizedBox(height: 16),
                Text('Repeat Days', style: AppTextStyles.heading3.copyWith(fontSize: 16)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((day) {
                    final isSelected = selectedDays.contains(day);
                    return FilterChip(
                      label: Text(day),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            selectedDays.add(day);
                          } else {
                            selectedDays.remove(day);
                          }
                        });
                      },
                      selectedColor: AppColors.secondary.withValues(alpha: 0.2),
                      checkmarkColor: AppColors.secondary,
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.secondary : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
              ],
              if (recurrenceType == RecurrenceType.oneTime) ...[
                const SizedBox(height: 16),
                Text('Date', style: AppTextStyles.heading3.copyWith(fontSize: 16)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: oneTimeDate ?? DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) setState(() => oneTimeDate = date);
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
                        Text(DateFormat('MMM d').format(oneTimeDate!), style: AppTextStyles.bodyLarge),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    if (titleController.text.isNotEmpty) {
                      if (isEditing) {
                        Provider.of<RoutineProvider>(context, listen: false).editRoutine(
                          routine.id,
                          titleController.text,
                          selectedTime,
                          recurrenceType,
                          selectedDays,
                          oneTimeDate,
                        );
                      } else {
                        Provider.of<RoutineProvider>(context, listen: false).addRoutine(
                          titleController.text,
                          selectedTime,
                          recurrenceType,
                          selectedDays,
                          oneTimeDate,
                        );
                      }
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(isEditing ? 'Save Changes' : 'Add Routine', style: AppTextStyles.button.copyWith(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
