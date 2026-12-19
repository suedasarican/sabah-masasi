import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../models/daily_plan.dart';
import '../../../state/routine_provider.dart';
import '../session_screen.dart';

/// Odaklanma: günün sorusuna kısa bir cevap ve günün en önemli 3 işi.
class FocusStage extends StatefulWidget {
  const FocusStage({super.key, required this.hooks});

  final StageHooks hooks;

  @override
  State<FocusStage> createState() => _FocusStageState();
}

class _FocusStageState extends State<FocusStage> {
  late final TextEditingController _answer;
  late final List<TextEditingController> _tasks;

  @override
  void initState() {
    super.initState();
    final plan = context.read<RoutineProvider>().todayPlan;
    _answer = TextEditingController(text: plan.answer);
    _tasks = List.generate(
      DailyPlan.maxTasks,
      (i) => TextEditingController(
        text: i < plan.tasks.length ? plan.tasks[i].title : '',
      ),
    );
    widget.hooks.onLeave = _save;
  }

  Future<void> _save() => context.read<RoutineProvider>().savePlan(
    answer: _answer.text,
    taskTitles: _tasks.map((c) => c.text).toList(),
  );

  @override
  void dispose() {
    _answer.dispose();
    for (final c in _tasks) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final question = context.read<RoutineProvider>().todayPlan.question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.foam),
          ),
          child: Text(
            question,
            style: const TextStyle(
              fontFamily: AppFonts.serif,
              fontStyle: FontStyle.italic,
              fontSize: 20,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('focus-answer'),
          controller: _answer,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Kısa bir cevap yeter…'),
        ),
        const SizedBox(height: 24),
        Text('Günün 3 işi', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text(
          'Bugün yalnızca bunları yapsan bile gün iyi geçmiş sayılır.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _tasks.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              key: Key('focus-task-$i'),
              controller: _tasks[i],
              textCapitalization: TextCapitalization.sentences,
              textInputAction: i == _tasks.length - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
              maxLength: 60,
              decoration: InputDecoration(
                counterText: '',
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    '${i + 1}.',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.coffee,
                    ),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 40),
                hintText: const ['En önemli iş', 'İkinci iş', 'Üçüncü iş'][i],
              ),
            ),
          ),
      ],
    );
  }
}
