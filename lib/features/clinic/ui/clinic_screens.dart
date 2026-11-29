// STUB: replaced as each part is built.
import 'package:material_ui/material_ui.dart';

class ClinicGate extends StatelessWidget {
  const ClinicGate({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ClinicGate')));
}

class ClinicEmailGate extends StatelessWidget {
  const ClinicEmailGate({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ClinicEmailGate')));
}

class RegisterClinicScreen extends StatelessWidget {
  const RegisterClinicScreen({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('RegisterClinicScreen')));
}

class ChooseWorkspaceScreen extends StatelessWidget {
  const ChooseWorkspaceScreen({super.key});
  
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ChooseWorkspaceScreen')));
}

class ClinicHomeScreen extends StatelessWidget {
  const ClinicHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ClinicHomeScreen')));
}

class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('StaffScreen')));
}

class ClinicSettingsScreen extends StatelessWidget {
  const ClinicSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('ClinicSettingsScreen')));
}

class ClinicShell extends StatelessWidget {
  const ClinicShell({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}
