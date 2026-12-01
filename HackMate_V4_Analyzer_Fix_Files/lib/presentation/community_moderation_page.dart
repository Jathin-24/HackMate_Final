import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/community_repository.dart';

class CommunityModerationPage extends StatefulWidget {
  const CommunityModerationPage({super.key});
  @override
  State<CommunityModerationPage> createState() => _CommunityModerationPageState();
}

class _CommunityModerationPageState extends State<CommunityModerationPage> {
  late final CommunityRepository repo;
  @override
  void initState() {
    super.initState();
    repo = CommunityRepository(Supabase.instance.client);
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Community moderation')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text('Open reports', style: Theme.of(context).textTheme.titleLarge),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.moderationReports(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('Unable to load reports. ${snapshot.error}');
          if (!snapshot.hasData) return const LinearProgressIndicator();
          if (snapshot.data!.isEmpty) return const ListTile(title: Text('No open reports.'));
          return Column(children: snapshot.data!.map((report) => Card(
            child: ListTile(
              title: Text('${report['target_type']} · ${report['reason']}'),
              subtitle: Text(report['details']?.toString() ?? report['target_id'].toString()),
              trailing: PopupMenuButton<String>(
                onSelected: (action) => run(() => repo.moderate(report['id'].toString(), action)),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'dismiss', child: Text('Dismiss')),
                  PopupMenuItem(value: 'hide', child: Text('Hide content')),
                  PopupMenuItem(value: 'remove', child: Text('Remove content')),
                  PopupMenuItem(value: 'restrict_read_only', child: Text('Restrict account')),
                  PopupMenuItem(value: 'suspend', child: Text('Suspend account')),
                ],
              ),
            ),
          )).toList());
        },
      ),
      const Divider(height: 32),
      Text('Achievement verification', style: Theme.of(context).textTheme.titleLarge),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.pendingAchievements(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text('Unable to load achievements. ${snapshot.error}');
          if (!snapshot.hasData) return const LinearProgressIndicator();
          if (snapshot.data!.isEmpty) return const ListTile(title: Text('No achievements awaiting review.'));
          return Column(children: snapshot.data!.map((achievement) => Card(
            child: ListTile(
              title: Text(achievement['title'].toString()),
              subtitle: Text('${achievement['achievement_type']} · ${achievement['issuer'] ?? 'No issuer'}'),
              trailing: Wrap(children: [
                IconButton(tooltip: 'Verify', onPressed: () => run(() => repo.verifyAchievement(achievement['id'].toString(), true)), icon: const Icon(Icons.verified_outlined, color: Colors.green)),
                IconButton(tooltip: 'Reject', onPressed: () => run(() => repo.verifyAchievement(achievement['id'].toString(), false)), icon: const Icon(Icons.close, color: Colors.red)),
              ]),
            ),
          )).toList());
        },
      ),
    ]),
  );
}
