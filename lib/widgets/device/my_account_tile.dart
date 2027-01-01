import 'package:material_ui/material_ui.dart';

/// Settings entry "My account". It keeps resigning and deleting the account
/// one step away, on their own page.
class MyAccountTile extends StatelessWidget {
  final List<Widget> actions;

  const MyAccountTile({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.manage_accounts_outlined),
      title: const Text('My account'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('My account')),
            body: ListView(children: actions),
          ),
        ),
      ),
    );
  }
}
