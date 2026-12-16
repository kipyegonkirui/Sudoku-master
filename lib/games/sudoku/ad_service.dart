import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Rewarded-ad seam used by the "watch a video" buttons.
abstract class RewardedAdService {
  /// True only when an ad is loaded and can be shown right now.
  Future<bool> isReady();

  /// Shows the ad. Returns true only if the player earned the reward.
  Future<bool> show();
}

class _NoRewardedAds implements RewardedAdService {
  const _NoRewardedAds();
  @override
  Future<bool> isReady() async => false;
  @override
  Future<bool> show() async => false;
}

/// The "watch a video" buttons talk to this. [initAds] swaps in the real one.
RewardedAdService rewardedAds = const _NoRewardedAds();

// ---------------------------------------------------------------------------
// AdMob settings
// ---------------------------------------------------------------------------

/// Debug builds (flutter run) show Google's test ads, which are safe to tap.
/// Release builds (the Play Store bundle) show the real Jua Sudoku ads.
/// Never tap real ads on your own phone: it can get the AdMob account banned.
/// Note: `flutter run --release` also shows REAL ads.
const bool _useTestAds = kDebugMode;

// Jua Sudoku's own AdMob ad units. (The AdMob app ID is in AndroidManifest.xml.)
const String _realInterstitialId = 'ca-app-pub-9773272020433403/9124603864';
const String _realRewardedId = 'ca-app-pub-9773272020433403/9765612597';

const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
const String _testRewardedId = 'ca-app-pub-3940256099942544/5224354917';

String get _interstitialId =>
    _useTestAds || _realInterstitialId.isEmpty ? _testInterstitialId : _realInterstitialId;
String get _rewardedId =>
    _useTestAds || _realRewardedId.isEmpty ? _testRewardedId : _realRewardedId;

/// A full-screen ad opens after every this-many completed puzzles...
const int _winsPerInterstitial = 2;

/// ...but never more often than this, so players are not flooded.
const Duration _minGapBetweenInterstitials = Duration(minutes: 2);

// ---------------------------------------------------------------------------
// Starting the SDK
// ---------------------------------------------------------------------------

bool _adsStarted = false;

/// Asks for ad consent where the law requires it (Europe, UK), then starts
/// AdMob and begins loading the first ads. Never throws: if ads fail the game
/// simply carries on without them.
Future<void> initAds() async {
  try {
    await _gatherConsent();
    if (await ConsentInformation.instance.canRequestAds()) await _startAds();
  } catch (e) {
    debugPrint('Ads unavailable: $e');
  }
}

Future<void> _startAds() async {
  if (_adsStarted) return;
  _adsStarted = true;
  await MobileAds.instance.initialize();
  rewardedAds = _AdMobRewarded.instance;
  _AdMobRewarded.instance.load();
  _Interstitials.instance.load();
}

/// Google's consent message (UMP). Shows only where required and only if a
/// message is published in AdMob > Privacy & messaging.
Future<void> _gatherConsent() {
  final done = Completer<void>();
  ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
    () {
      ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
        if (error != null) debugPrint('Consent form: ${error.message}');
        if (!done.isCompleted) done.complete();
      });
    },
    (FormError error) {
      debugPrint('Consent info: ${error.message}');
      if (!done.isCompleted) done.complete();
    },
  );
  return done.future;
}

/// Whether the player must be able to change their ad choice (Europe, UK).
/// Used to show the "Ad privacy choices" button.
Future<bool> adPrivacyOptionsRequired() async {
  try {
    return await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  } catch (_) {
    return false;
  }
}

/// Opens the form where the player can change their ad choice.
Future<void> showAdPrivacyOptions() async {
  final done = Completer<void>();
  ConsentForm.showPrivacyOptionsForm((FormError? error) {
    if (error != null) debugPrint('Privacy options: ${error.message}');
    if (!done.isCompleted) done.complete();
  });
  await done.future;
  try {
    if (await ConsentInformation.instance.canRequestAds()) await _startAds();
  } catch (_) {}
}

// ---------------------------------------------------------------------------
// Rewarded video
// ---------------------------------------------------------------------------

class _AdMobRewarded implements RewardedAdService {
  _AdMobRewarded._();
  static final instance = _AdMobRewarded._();

  RewardedAd? _ad;
  bool _loading = false;

  void load() {
    if (_ad != null || _loading) return;
    _loading = true;
    RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _ad = ad;
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('Rewarded ad failed to load: $error');
        },
      ),
    );
  }

  @override
  Future<bool> isReady() async {
    if (_ad == null) load();
    return _ad != null;
  }

  @override
  Future<bool> show() async {
    final ad = _ad;
    if (ad == null) {
      load();
      return false;
    }
    _ad = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        load();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        load();
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return done.future;
  }
}

// ---------------------------------------------------------------------------
// Full-screen ad after a finished puzzle
// ---------------------------------------------------------------------------

class _Interstitials {
  _Interstitials._();
  static final instance = _Interstitials._();

  InterstitialAd? _ad;
  bool _loading = false;
  int _wins = 0;
  DateTime? _lastShown;

  void load() {
    if (_ad != null || _loading) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: _interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _ad = ad;
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('Interstitial failed to load: $error');
        },
      ),
    );
  }

  Future<void> afterWin() async {
    _wins++;
    final last = _lastShown;
    final tooSoon = last != null && DateTime.now().difference(last) < _minGapBetweenInterstitials;
    if (_wins < _winsPerInterstitial || tooSoon) return;
    final ad = _ad;
    if (ad == null) {
      load(); // not ready yet: skip this time, try again after the next win
      return;
    }
    _ad = null;
    _wins = 0;
    _lastShown = DateTime.now();
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        load();
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        load();
        if (!done.isCompleted) done.complete();
      },
    );
    await ad.show();
    return done.future;
  }
}

/// Call when the player leaves a puzzle they just solved. Opens a full-screen
/// ad only every few puzzles and only if one is loaded; otherwise it returns
/// straight away. Completes when the ad is closed.
Future<void> showAdAfterPuzzle() async {
  try {
    await _Interstitials.instance.afterWin();
  } catch (e) {
    debugPrint('Interstitial error: $e');
  }
}
