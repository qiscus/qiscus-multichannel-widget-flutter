import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    hide Provider, ChangeNotifierProvider;
import 'package:flutter_secure_storage/flutter_secure_storage.dart'
    show AndroidOptions;
import 'package:qiscus_chat_sdk/qiscus_chat_sdk.dart' hide QAccount;

import 'config/avatar_config.dart';
import 'config/location_map_config.dart';
import 'config/subtitle_config.dart';
import 'provider.dart';
import 'states/app_theme.dart';

class QMultichannelProvider extends ConsumerStatefulWidget {
  const QMultichannelProvider({
    super.key,
    required this.appId,
    required this.builder,
    this.onURLTapped,
    this.avatar = const QAvatarConfig.enabled(),
    this.rightAvatar = const QAvatarConfig.enabled(),
    this.subtitle = const QSubtitleConfig.enabled(),
    this.title,
    this.channelId,
    this.hideEventUI = false,
    this.baseUrl = 'https://multichannel.qiscus.com',
    this.sdkBaseUrl = 'https://api3.qiscus.com',
    this.shareLocation,
    this.secureStorageAndroidOptions,
    //
    this.theme = const QAppTheme(),
    this.parentProviderContainer,
  });

  final String appId;
  final Widget Function(BuildContext) builder;
  final QAppTheme theme;
  final QAvatarConfig avatar;
  final QAvatarConfig rightAvatar;
  final QSubtitleConfig subtitle;
  final String? title;
  final String? channelId;
  final bool hideEventUI;
  final String baseUrl;
  final String sdkBaseUrl;

  /// Share location (menu "Location" di attachment menu). `null` (default)
  /// = mati. Aktifkan dengan salah satu opsi peta:
  /// - [QLocationMapConfig.openStreetMap] — gratis, tanpa API key.
  /// - [QLocationMapConfig.google] — Google Maps dengan API key milik client.
  ///
  /// Bila aktif, app perlu izin lokasi (Android) dan
  /// `NSLocationWhenInUseUsageDescription` (iOS).
  final QLocationMapConfig? shareLocation;

  /// Android options for the `flutter_secure_storage` calls the widget makes
  /// to keep its chat session. `null` (default) uses the plugin defaults.
  ///
  /// If your app also uses `flutter_secure_storage`, pass the same
  /// [AndroidOptions] your app uses, e.g.
  /// `AndroidOptions(encryptedSharedPreferences: true)`. On
  /// `flutter_secure_storage` 9.x an app call with
  /// `encryptedSharedPreferences: true` moves every default-mode entry into
  /// the encrypted store, so a widget left on the default mode loses its
  /// session and starts a new chat. Do not set a different
  /// `sharedPreferencesName` or `preferencesKeyPrefix` than your app: on 9.x
  /// they are shared by every caller in the app.
  final AndroidOptions? secureStorageAndroidOptions;
  final void Function(String url)? onURLTapped;
  final ProviderContainer? parentProviderContainer;

  @override
  ConsumerState<QMultichannelProvider> createState() =>
      _QMultichannelProviderState();
}

class _QMultichannelProviderState extends ConsumerState<QMultichannelProvider> {
  @override
  void initState() {
    super.initState();

    if (widget.parentProviderContainer != null) {
      Future.microtask(() {
        ref.read(appIdProvider.notifier).state = widget.appId;
        ref.read(appThemeConfigProvider.notifier).state = widget.theme;
        ref.read(baseUrlProvider.notifier).state = widget.baseUrl;
        ref.read(avatarConfigProvider.notifier).state = widget.avatar;
        ref.read(rightAvatarConfigProvider.notifier).state = widget.rightAvatar;
        ref.read(subtitleConfigProvider.notifier).state = widget.subtitle;
        ref.read(titleConfigProvider.notifier).state =
            widget.title ?? 'Customer Service';
        ref.read(channelIdConfigProvider.notifier).state = widget.channelId;
        ref.read(systemEventVisibleConfigProvider.notifier).state =
            !widget.hideEventUI;
        ref.read(baseUrlProvider.notifier).state = widget.baseUrl;
        ref.read(sdkBaseUrlProvider.notifier).state = widget.sdkBaseUrl;
        ref.read(locationMapConfigProvider.notifier).state =
            widget.shareLocation;
        ref.read(secureStorageAndroidOptionsProvider.notifier).state =
            widget.secureStorageAndroidOptions;
        ref.read(onURLTappedProvider.notifier).state = widget.onURLTapped;
      });
    }
  }

  List<Override> get _overrides {
    if (widget.parentProviderContainer != null) {
      // Even with a shared parent container, each channel gets its own SDK
      // instance so two channels in one app don't share MQTT/realtime state.
      return [qiscusSDKProvider.overrideWith((_) => QiscusSDK())];
    }
    return [
      qiscusSDKProvider.overrideWith((_) => QiscusSDK()),
      appIdProvider.overrideWithValue(widget.appId),
      appThemeConfigProvider.overrideWithValue(widget.theme),
      baseUrlProvider.overrideWithValue(widget.baseUrl),
      avatarConfigProvider.overrideWithValue(widget.avatar),
      rightAvatarConfigProvider.overrideWithValue(widget.rightAvatar),
      subtitleConfigProvider.overrideWithValue(widget.subtitle),
      titleConfigProvider.overrideWithValue(widget.title ?? 'Customer Service'),
      channelIdConfigProvider.overrideWithValue(widget.channelId),
      systemEventVisibleConfigProvider.overrideWithValue(!widget.hideEventUI),
      baseUrlProvider.overrideWithValue(widget.baseUrl),
      sdkBaseUrlProvider.overrideWithValue(widget.sdkBaseUrl),
      locationMapConfigProvider.overrideWithValue(widget.shareLocation),
      secureStorageAndroidOptionsProvider
          .overrideWithValue(widget.secureStorageAndroidOptions),
      onURLTappedProvider.overrideWithValue(widget.onURLTapped),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      parent: widget.parentProviderContainer,
      overrides: _overrides,
      child: widget.builder(context),
    );
  }
}

class QMultichannelConsumer extends ConsumerWidget {
  const QMultichannelConsumer({super.key, required this.builder});

  final Widget Function(BuildContext, QMultichannel) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return builder(context, QMultichannel(ref));
  }
}

extension StateProviderExt<T> on StateProvider<T> {
  Override overrideWithValue(T value) {
    return overrideWith((_) {
      return value;
    });
  }
}

class QNavObserver extends NavigatorObserver {
  QNavObserver();

  @override
  void didPop(Route route, Route? previousRoute) {
    var context = navigator?.context;
    if (context != null) {
      var ref = ProviderScope.containerOf(context);
      // _clearUser(ref);
      try {
        ref.read(onBackBtnTappedProvider).call(context);
      } catch (_) {}
    }

    super.didPop(route, previousRoute);
  }
}
