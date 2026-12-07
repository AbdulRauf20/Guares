import 'package:flutter/material.dart';
import 'package:guares/Auth/models/habit_model.dart';
import 'package:guares/services/firestore_service.dart';
import 'package:guares/views/repositories/habit_repository.dart';

class HabitFormView extends StatefulWidget {
  final HabitModel? habit;

  const HabitFormView({super.key, this.habit});

  @override
  State<HabitFormView> createState() => _HabitFormViewState();
}

class _HabitFormViewState extends State<HabitFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _targetController;
  late String _category;
  late String _frequency;
  late DateTime _startDate;
  final Set<int> _weekdays = {};
  bool _saving = false;

  final _categories = const [
    'Health',
    'Fitness',
    'Learning',
    'Mindfulness',
    'Productivity',
    'Social',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _nameController = TextEditingController(text: habit?.name);
    _descriptionController = TextEditingController(text: habit?.description);
    _targetController = TextEditingController(
      text: (habit?.dailyTarget ?? 1).toString(),
    );
    _category = habit?.category ?? 'Health';
    _frequency = habit?.frequency ?? 'daily';
    _startDate = habit?.startDate ?? DateTime.now();
    _weekdays.addAll(habit?.customWeekdays ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_frequency == 'custom' && _weekdays.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select at least one day.')));
      return;
    }

    setState(() => _saving = true);
    final repository = HabitRepository(
      firestoreService: FirestoreService.instance,
    );

    try {
      if (widget.habit == null) {
        await repository.createHabit(
          name: _nameController.text,
          description: _descriptionController.text,
          category: _category,
          frequency: _frequency,
          customWeekdays: _weekdays.toList()..sort(),
          dailyTarget: int.parse(_targetController.text),
          startDate: _startDate,
        );
      } else {
        await repository.updateHabit(
          widget.habit!.copyWith(
            name: _nameController.text,
            description: _descriptionController.text,
            category: _category,
            frequency: _frequency,
            customWeekdays: _weekdays.toList()..sort(),
            dailyTarget: int.parse(_targetController.text),
            startDate: _startDate,
            updatedAt: DateTime.now(),
          ),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text(
          'This permanently removes the habit and its completion history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || widget.habit == null) return;

    setState(() => _saving = true);
    try {
      await HabitRepository(
        firestoreService: FirestoreService.instance,
      ).deleteHabit(widget.habit!.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.habit != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit habit' : 'Create habit'),
        actions: [
          if (isEdit)
            IconButton(
              tooltip: 'Delete habit',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Habit name'),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return 'Enter a habit name.';
                  if (name.length > 60) return 'Use 60 characters or fewer.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _frequency,
                decoration: const InputDecoration(labelText: 'Frequency'),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'weekdays', child: Text('Weekdays')),
                  DropdownMenuItem(value: 'weekends', child: Text('Weekends')),
                  DropdownMenuItem(value: 'custom', child: Text('Custom')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _frequency = value);
                },
              ),
              if (_frequency == 'custom') ...[
                const SizedBox(height: 16),
                const Text(
                  'Scheduled days',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children:
                      const {
                        DateTime.monday: 'Mon',
                        DateTime.tuesday: 'Tue',
                        DateTime.wednesday: 'Wed',
                        DateTime.thursday: 'Thu',
                        DateTime.friday: 'Fri',
                        DateTime.saturday: 'Sat',
                        DateTime.sunday: 'Sun',
                      }.entries.map((entry) {
                        return FilterChip(
                          label: Text(entry.value),
                          selected: _weekdays.contains(entry.key),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _weekdays.add(entry.key);
                              } else {
                                _weekdays.remove(entry.key);
                              }
                            });
                          },
                        );
                      }).toList(),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Daily target'),
                validator: (value) {
                  final target = int.tryParse(value?.trim() ?? '');
                  if (target == null || target < 1) {
                    return 'Enter a target of at least 1.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) setState(() => _startDate = date);
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  'Start: ${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEdit ? 'Save changes' : 'Create habit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
