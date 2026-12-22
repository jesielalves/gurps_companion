import 'package:material_ui/material_ui.dart';

class FeatureScreen extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const FeatureScreen({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),

              const SizedBox(height: 20),

              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              Text(
                description,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              const Text(
                'Esta funcionalidade será desenvolvida '
                'nas próximas etapas.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}