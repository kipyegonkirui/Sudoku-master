/// Rewarded-ad seam. Today no ad network is connected, so the "Watch ad" buttons
/// stay hidden. When AdMob approves the account, implement this with
/// google_mobile_ads and assign it to [rewardedAds] in main().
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

RewardedAdService rewardedAds = const _NoRewardedAds();
