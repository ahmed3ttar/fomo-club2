import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'release_config.dart';

enum CultureSound {
  boostSent,
  secretDrop,
  chooseForMe,
  rouletteWin,
  baristaRoast,
  latecomerBell,
  pollVote,
}

/// Small, app-wide player for the FOMO Club sonic-logo moment.
///
/// Keeping the player alive outside the login screen lets the unlock sound
/// finish even when Firebase immediately routes the member to a dashboard.
abstract final class ClubAudio {
  static final AudioPlayer _entryPlayer = AudioPlayer();
  static final AudioPlayer _exitPlayer = AudioPlayer();
  static final AudioPlayer _culturePlayer = AudioPlayer();
  static final Random _random = Random();

  static Future<void> playCulture(CultureSound cue) async {
    if (!ReleaseConfigController.instance.config.funnySoundsEnabled) return;
    late String asset;
    late double volume;
    late Future<void> Function() haptic;
    switch (cue) {
      case CultureSound.boostSent:
        asset = 'audio/culture_boost_sent.wav';
        volume = 0.58;
        haptic = HapticFeedback.lightImpact;
        break;
      case CultureSound.secretDrop:
        asset = 'audio/culture_secret_drop.wav';
        volume = 0.48;
        haptic = HapticFeedback.lightImpact;
        break;
      case CultureSound.chooseForMe:
        asset = 'audio/culture_choose_for_me.wav';
        volume = 0.52;
        haptic = HapticFeedback.selectionClick;
        break;
      case CultureSound.rouletteWin:
        asset = 'audio/culture_roulette_win.wav';
        volume = 0.62;
        haptic = HapticFeedback.mediumImpact;
        break;
      case CultureSound.baristaRoast:
        asset = 'audio/culture_barista_roast.wav';
        volume = 0.46;
        haptic = HapticFeedback.selectionClick;
        break;
      case CultureSound.latecomerBell:
        asset = 'audio/culture_latecomer_bell.wav';
        volume = 0.50;
        haptic = HapticFeedback.lightImpact;
        break;
      case CultureSound.pollVote:
        asset = 'audio/culture_poll_vote.wav';
        volume = 0.42;
        haptic = HapticFeedback.selectionClick;
        break;
    }

    try {
      await haptic();
    } catch (_) {
      // Haptics are optional on web and desktop.
    }
    try {
      await _culturePlayer.stop();
      await _culturePlayer.setSource(AssetSource(asset));
      await _culturePlayer.setVolume(
        (volume + (_random.nextDouble() * 0.08) - 0.04)
            .clamp(0.28, 0.68)
            .toDouble(),
      );
      await _culturePlayer.setPlaybackRate(
        0.96 + (_random.nextDouble() * 0.08),
      );
      await _culturePlayer.resume();
    } catch (_) {
      // A sound cue must never block a Culture Lab action.
    }
  }

  static Future<void> playEntry() async {
    try {
      await HapticFeedback.mediumImpact();
    } catch (_) {
      // Haptics are optional and not available on every platform.
    }

    try {
      await _entryPlayer.stop();
      await _entryPlayer.play(
        AssetSource('audio/fomo_entry_sonic_v3.wav'),
        volume: 0.9,
      );
    } catch (_) {
      // Audio should never block a successful sign-in.
    }
  }

  static Future<void> playExit() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // Web and some desktop targets do not expose haptics.
    }

    try {
      await _exitPlayer.stop();
      await _exitPlayer.play(
        AssetSource('audio/fomo_game_over_logout.wav'),
        volume: 0.86,
      );
    } catch (_) {
      // Signing out must still work when audio is muted or unavailable.
    }
  }
}
