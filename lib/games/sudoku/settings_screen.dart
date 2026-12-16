import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_progress.dart';
import 'app_screens.dart';
import 'daily_reminders.dart';
import 'music_service.dart';
import 'policy_links.dart';
import 'sudoku_engine.dart';
import 'sudoku_themes.dart';
import 'theme_selection_screen.dart';

/// Settings. Every change saves straight away and is kept when the app restarts.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings? _s;
  String _themeName = 'Classic';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await AppSettings.load();
    final p = await SharedPreferences.getInstance();
    final id = p.getString('sudoku_theme_id') ?? 'classic';
    if (mounted) {
      setState(() {
        _s = s;
        _themeName = SudokuThemes.byId(id).name;
      });
    }
  }

  void _update(VoidCallback change) {
    setState(change);
    _s?.save();
  }

  Future<void> _pickTheme() async {
    final p = await SharedPreferences.getInstance();
    final id = p.getString('sudoku_theme_id') ?? 'classic';
    if (!mounted) return;
    final chosen = await Navigator.push<SudokuThemeData>(
      context,
      MaterialPageRoute(builder: (_) => ThemeSelectionScreen(selected: SudokuThemes.byId(id))),
    );
    if (chosen != null) {
      await p.setString('sudoku_theme_id', chosen.id);
      if (mounted) setState(() => _themeName = chosen.name);
    }
  }

  /// Turns reminders on (asking for permission) or off.
  Future<void> _setReminders(bool on) async {
    final s = _s!;
    if (!on) {
      _update(() => s.remindersEnabled = false);
      await DailyReminders.disable();
      return;
    }
    final ok = await DailyReminders.enable(s.reminderHour);
    if (!mounted) return;
    if (ok) {
      _update(() => s.remindersEnabled = true);
    } else {
      _update(() => s.remindersEnabled = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Allow notifications in your phone settings to get reminders.'),
      ));
    }
  }

  Future<void> _setReminderHour(int hour) async {
    final s = _s!;
    _update(() => s.reminderHour = hour);
    if (s.remindersEnabled) await DailyReminders.enable(hour);
  }

  String _hourLabel(int h) {
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '$hour12:00 ${h < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
      backgroundColor: const Color(0xFF0B1A3F),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: const Color(0xFF0B1A3F),
        foregroundColor: Colors.white,
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section('Game'),
                NeonCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.palette_rounded, color: Color(0xFF42E5FF)),
                        title: const Text('Theme', style: TextStyle(color: Colors.white)),
                        subtitle: Text(_themeName, style: const TextStyle(color: Colors.white70)),
                        trailing: const Icon(Icons.chevron_right, color: Colors.white70),
                        onTap: _pickTheme,
                      ),
                      const Divider(color: Colors.white12),
                      _label('Default difficulty', Icons.grid_on_rounded),
                      SegmentedButton<SudokuDifficulty>(
                        style: SegmentedButton.styleFrom(
                          foregroundColor: Colors.white,
                          selectedForegroundColor: const Color(0xFF0B1A3F),
                          selectedBackgroundColor: const Color(0xFF42E5FF),
                          side: const BorderSide(color: Colors.white54),
                        ),
                        segments: [
                          for (final d in SudokuDifficulty.values)
                            ButtonSegment(
                              value: d,
                              label: Text(d.name[0].toUpperCase() + d.name.substring(1)),
                            ),
                        ],
                        selected: {s.defaultDifficulty},
                        onSelectionChanged: (v) => _update(() => s.defaultDifficulty = v.first),
                      ),
                      const SizedBox(height: 16),
                      _label('Mistake limit', Icons.favorite_rounded),
                      SegmentedButton<int>(
                        style: SegmentedButton.styleFrom(
                          foregroundColor: Colors.white,
                          selectedForegroundColor: const Color(0xFF0B1A3F),
                          selectedBackgroundColor: const Color(0xFF42E5FF),
                          side: const BorderSide(color: Colors.white54),
                        ),
                        segments: const [
                          ButtonSegment(value: 3, label: Text('3')),
                          ButtonSegment(value: 5, label: Text('5')),
                          ButtonSegment(value: 0, label: Text('Unlimited')),
                        ],
                        selected: {s.mistakeLimit},
                        onSelectionChanged: (v) => _update(() => s.mistakeLimit = v.first),
                      ),
                      const Divider(color: Colors.white12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.edit_note_rounded, color: Color(0xFF42E5FF)),
                        title: const Text('Notes (pencil marks)', style: TextStyle(color: Colors.white)),
                        subtitle: const Text('Show the Notes button in puzzles',
                            style: TextStyle(color: Colors.white70)),
                        value: s.notesEnabled,
                        onChanged: (v) => _update(() => s.notesEnabled = v),
                      ),
                    ],
                  ),
                ),
                _section('Reminders'),
                NeonCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.notifications_rounded, color: Color(0xFF42E5FF)),
                        title: const Text('Daily puzzle reminder', style: TextStyle(color: Colors.white)),
                        subtitle: const Text('A reminder each day to solve today\'s puzzle',
                            style: TextStyle(color: Colors.white70)),
                        value: s.remindersEnabled,
                        onChanged: _setReminders,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        enabled: s.remindersEnabled,
                        leading: const Icon(Icons.schedule_rounded, color: Color(0xFF42E5FF)),
                        title: const Text('Reminder time', style: TextStyle(color: Colors.white)),
                        trailing: DropdownButton<int>(
                          dropdownColor: const Color(0xFF10275D),
                          value: s.reminderHour,
                          disabledHint: Text(_hourLabel(s.reminderHour), style: const TextStyle(color: Colors.white70)),
                          style: const TextStyle(color: Colors.white),
                          items: [
                            for (var h = 6; h <= 22; h++)
                              DropdownMenuItem(value: h, child: Text(_hourLabel(h))),
                          ],
                          onChanged: s.remindersEnabled
                              ? (v) {
                                  if (v != null) _setReminderHour(v);
                                }
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
                _section('Sound and feel'),
                NeonCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.volume_up_rounded, color: Color(0xFF42E5FF)),
                        title: const Text('Sound effects', style: TextStyle(color: Colors.white)),
                        value: s.sound,
                        onChanged: (v) => _update(() => s.sound = v),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: MusicService.instance.enabled,
                        builder: (context, on, _) => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.music_note_rounded, color: Color(0xFF42E5FF)),
                          title: const Text('Background music', style: TextStyle(color: Colors.white)),
                          value: on,
                          onChanged: (v) => MusicService.instance.setEnabled(v),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.vibration_rounded, color: Color(0xFF42E5FF)),
                        title: const Text('Vibration', style: TextStyle(color: Colors.white)),
                        value: s.vibration,
                        onChanged: (v) => _update(() => s.vibration = v),
                      ),
                    ],
                  ),
                ),
                _section('About'),
                NeonCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.privacy_tip_rounded, color: Color(0xFF42E5FF)),
                    title: const Text('Privacy policy', style: TextStyle(color: Colors.white)),
                    trailing: const Icon(Icons.open_in_new_rounded, color: Colors.white70),
                    onTap: () => launchUrl(Uri.parse(privacyPolicyUrl), mode: LaunchMode.externalApplication),
                  ),
                ),
                NeonCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.info_rounded, color: Color(0xFF42E5FF)),
                    title: const Text('About JUA Sudoku', style: TextStyle(color: Colors.white)),
                    subtitle: const Text('Version, privacy and credits',
                        style: TextStyle(color: Colors.white70)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.white70),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AboutScreen()),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                color: Color(0xFF42E5FF), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
      );

  Widget _label(String text, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF42E5FF), size: 20),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(color: Colors.white)),
          ],
        ),
      );
}
