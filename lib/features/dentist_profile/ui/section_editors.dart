// STUB: replaced as each part is built.
import 'package:material_ui/material_ui.dart';

class AboutEditor extends StatelessWidget {
  const AboutEditor({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('AboutEditor')));
}

class LanguagesEditor extends StatelessWidget {
  const LanguagesEditor({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('LanguagesEditor')));
}

class AreasEditor extends StatelessWidget {
  const AreasEditor({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('AreasEditor')));
}

class TreatmentsEditor extends StatelessWidget {
  const TreatmentsEditor({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('TreatmentsEditor')));
}

class RowsEditor extends StatelessWidget {
  const RowsEditor(this.kind, {super.key});
  final String kind;
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('RowsEditor')));
}

