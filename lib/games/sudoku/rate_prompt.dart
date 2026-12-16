import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_progress.dart';

const _askedKey = 'rate_asked'; // 0 never asked, 1 said "later", 9 finished

/// Opens the Google Play rating sheet (or the store page if it can't).
Future<void> rateApp({bool storePage = false}) async {
  try {
    final review = InAppReview.instance;
    if (!storePage && await review.isAvailable()) {
      await review.requestReview();
    } else {
      await review.openStoreListing();
    }
  } catch (_) {
    // Rating is a nicety; never let it break the game.
  }
}

/// Asks the player to rate the app after their 3rd win, and once more after
/// their 10th if they said "Maybe later". Never asks again after that.
/// Returns true if the question was shown.
Future<bool> maybeAskForRating(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final asked = prefs.getInt(_askedKey) ?? 0;
  final wins = (await AppProgress.load()).wins;
  final due = (asked == 0 && wins >= 3) || (asked == 1 && wins >= 10);
  if (!due || !context.mounted) return false;

  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Enjoying Jua Sudoku?'),
      content: const Text('A quick rating on Google Play helps other players find the game.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Maybe later')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Rate now')),
      ],
    ),
  );
  if (yes == true) {
    await prefs.setInt(_askedKey, 9);
    await rateApp();
  } else {
    await prefs.setInt(_askedKey, asked == 0 ? 1 : 9);
  }
  return true;
}
