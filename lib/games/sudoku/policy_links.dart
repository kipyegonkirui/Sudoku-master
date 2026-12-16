import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'ad_service.dart';
import 'daily_reminders.dart';
import 'rate_prompt.dart';

/// Live privacy policy page.
const privacyPolicyUrl = 'https://jua-sudoku-policies.netlify.app/';

/// Privacy section for the About screen: privacy policy and delete-my-data.
class PolicyLinks extends StatefulWidget {
  const PolicyLinks({super.key});

  @override
  State<PolicyLinks> createState() => _PolicyLinksState();
}

class _PolicyLinksState extends State<PolicyLinks> {
  bool _adChoices = false;

  @override
  void initState() {
    super.initState();
    adPrivacyOptionsRequired().then((v) {
      if (mounted) setState(() => _adChoices = v);
    });
  }

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link.')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all app data?'),
        content: const Text(
          'This removes your progress, statistics, achievements, coins, streaks and settings from this phone. '
          'It cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure != true) return;

    await DailyReminders.disable();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All app data has been deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF10275D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF42E5FF).withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Privacy',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _open(context, privacyPolicyUrl),
              icon: const Icon(Icons.privacy_tip_rounded),
              label: const Text('Privacy policy'),
            ),
          ),
          if (_adChoices) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: showAdPrivacyOptions,
                icon: const Icon(Icons.tune_rounded),
                label: const Text('Ad privacy choices'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmDelete(context),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Delete my data'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
