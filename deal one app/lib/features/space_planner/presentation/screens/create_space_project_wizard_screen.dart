import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/space_planner/data/repositories/space_planner_repository.dart';

class CreateSpaceProjectWizardScreen extends ConsumerStatefulWidget {
  const CreateSpaceProjectWizardScreen({super.key});

  @override
  ConsumerState<CreateSpaceProjectWizardScreen> createState() =>
      _CreateSpaceProjectWizardScreenState();
}

class _CreateSpaceProjectWizardScreenState
    extends ConsumerState<CreateSpaceProjectWizardScreen> {
  int _step = 0;
  bool _submitting = false;

  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _widthCtrl = TextEditingController(text: '4.5');
  final _lengthCtrl = TextEditingController(text: '5.0');
  final _budgetMaxCtrl = TextEditingController(text: '50000');

  String _roomType = 'LIVING_ROOM';
  String _roomShape = 'RECTANGLE';
  String _designStyle = 'MODERN';
  late final String _idempotencyKey =
      'sp_${DateTime.now().microsecondsSinceEpoch}';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _widthCtrl.dispose();
    _lengthCtrl.dispose();
    _budgetMaxCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final name = _nameCtrl.text.trim();
    final widthM = double.tryParse(_widthCtrl.text.trim()) ?? 0;
    final lengthM = double.tryParse(_lengthCtrl.text.trim()) ?? 0;
    if (name.isEmpty || widthM <= 0 || lengthM <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال اسم المشروع وأبعاد صحيحة')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final project =
          await ref.read(spacePlannerRepositoryProvider).createProject({
        'name': name,
        'description': _descCtrl.text.trim(),
        'roomType': _roomType,
        'roomShape': _roomShape,
        'widthCm': widthM * 100,
        'lengthCm': lengthM * 100,
        'displayUnit': 'M',
        'designStyle': _designStyle,
        'budgetMax': double.tryParse(_budgetMaxCtrl.text.trim()),
        'idempotencyKey': _idempotencyKey,
      });
      if (mounted) {
        context.pop(project.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إنشاء المشروع: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء مساحة جديدة')),
      body: Stepper(
        currentStep: _step,
        onStepContinue: () {
          if (_step < 3) {
            setState(() => _step++);
          } else {
            _submit();
          }
        },
        onStepCancel: () {
          if (_step > 0) setState(() => _step--);
        },
        controlsBuilder: (context, details) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            children: [
              FilledButton(
                onPressed: _submitting ? null : details.onStepContinue,
                child: Text(_step == 3
                    ? (_submitting ? 'جاري الإنشاء...' : 'إنشاء المشروع')
                    : 'التالي'),
              ),
              if (_step > 0) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: details.onStepCancel,
                  child: const Text('السابق'),
                ),
              ],
            ],
          ),
        ),
        steps: [
          Step(
            title: const Text('بيانات المشروع والغرفة'),
            isActive: _step >= 0,
            content: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المشروع (مثال: غرفة المعيشة)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _roomType,
                  decoration: const InputDecoration(
                    labelText: 'نوع الغرفة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'LIVING_ROOM', child: Text('غرفة معيشة')),
                    DropdownMenuItem(value: 'BEDROOM', child: Text('غرفة نوم')),
                    DropdownMenuItem(value: 'KIDS_ROOM', child: Text('غرفة أطفال')),
                    DropdownMenuItem(value: 'KITCHEN', child: Text('مطبخ')),
                    DropdownMenuItem(value: 'DINING_ROOM', child: Text('سفرة')),
                    DropdownMenuItem(value: 'OFFICE', child: Text('مكتب')),
                    DropdownMenuItem(value: 'RECEPTION', child: Text('ريسبشن')),
                  ],
                  onChanged: (v) => setState(() => _roomType = v ?? _roomType),
                ),
              ],
            ),
          ),
          Step(
            title: const Text('أبعاد وشكل الغرفة'),
            isActive: _step >= 1,
            content: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _widthCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'العرض (متر)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _lengthCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الطول (متر)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _roomShape,
                  decoration: const InputDecoration(
                    labelText: 'شكل الغرفة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'RECTANGLE', child: Text('مستطيل')),
                    DropdownMenuItem(value: 'SQUARE', child: Text('مربع')),
                    DropdownMenuItem(value: 'L_SHAPED', child: Text('حرف L')),
                    DropdownMenuItem(value: 'CUSTOM_POLYGON', child: Text('مضلع مخصص')),
                  ],
                  onChanged: (v) => setState(() => _roomShape = v ?? _roomShape),
                ),
              ],
            ),
          ),
          Step(
            title: const Text('الأسلوب والميزانية التقديرية'),
            isActive: _step >= 2,
            content: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _designStyle,
                  decoration: const InputDecoration(
                    labelText: 'أسلوب التصميم',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'MODERN', child: Text('مودرن')),
                    DropdownMenuItem(value: 'CLASSIC', child: Text('كلاسيك')),
                    DropdownMenuItem(value: 'MINIMAL', child: Text('مينيمال')),
                    DropdownMenuItem(value: 'LUXURY', child: Text('فاخر')),
                    DropdownMenuItem(value: 'SCANDINAVIAN', child: Text('إسكندنافي')),
                  ],
                  onChanged: (v) => setState(() => _designStyle = v ?? _designStyle),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _budgetMaxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'الميزانية التقديرية القصوى (ج.م)',
                    helperText: 'الميزانية تقديرية فقط ولا تمثل سعر شراء ملزم',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          Step(
            title: const Text('مراجعة وإنشاء'),
            isActive: _step >= 3,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الاسم: ${_nameCtrl.text}'),
                Text('الأبعاد: ${_widthCtrl.text}م × ${_lengthCtrl.text}م ($_roomShape)'),
                Text('الأسلوب: $_designStyle'),
                Text('الميزانية التقديرية: ${_budgetMaxCtrl.text} ج.م'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
