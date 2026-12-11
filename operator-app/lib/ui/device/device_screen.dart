import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/time/server_time.dart';
import '../../core/time/ticker.dart';
import '../../core/util/format.dart';
import '../../data/tv/tv_sync_service.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/models.dart';
import '../../domain/models/tv_agent.dart';
import '../dashboard/dashboard_controller.dart';
import '../widgets/confirm_dialog.dart';
import 'tv_pair_sheet.dart';

/// Status TV — PRD §18: "Online/offline/last seen".
///
/// Sejak DEC-015 layar ini bukan hanya pemantauan: di sini operator
/// **memasangkan** TV ke station dan memastikan perintah billing sampai.
///
/// Satu baris per station, bukan per perangkat. Alasannya: pertanyaan operator
/// selalu "TV di ST03 kenapa?", bukan "perangkat dengan uid abc123 kenapa?".
class DeviceScreen extends StatefulWidget {
  const DeviceScreen({super.key, this.embedded = false});

  /// `true` saat dipasang di dalam `AppShell` — shell sudah punya header.
  final bool embedded;

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  Future<void> _refreshAll() async {
    final dash = context.read<DashboardController>();
    final sync = context.read<TvSyncService>();

    if (dash.hasData) {
      await dash.refresh();
    } else {
      await dash.load();
    }
    if (!mounted) return;

    for (final station in dash.stations) {
      if (!sync.isLinked(station.id)) continue;
      await sync.refreshStatus(station.id);
      if (!mounted) return;
    }
  }

  Future<void> _pair(Station station) async {
    final ok = await showTvPairSheet(context, station: station);
    if (ok && mounted) await context.read<DashboardController>().refresh();
  }

  Future<void> _unpair(Station station) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Lepas TV dari ${station.code}?',
      message:
          'TV berhenti menerima perintah lokal. Catatan device di '
          'Laravel tetap ada dan perlu diatur ulang oleh Admin sebelum '
          'device lain didaftarkan ke station ini.',
      confirmLabel: 'Lepas TV',
      destructive: true,
    );
    if (!ok || !mounted) return;

    await context.read<TvSyncService>().unpair(station.id);
    if (mounted) showSuccess(context, 'TV dilepas dari ${station.code}.');
  }

  Future<void> _resend(Station station) async {
    await context.read<TvSyncService>().forcePush(station);
    if (!mounted) return;

    final health = context.read<TvSyncService>().statusFor(station.id).health;
    if (health == TvLinkHealth.online) {
      showSuccess(context, '${station.code}: keadaan dikirim ulang ke TV.');
    } else {
      showWarning(context, '${station.code}: TV tidak merespons.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildBody();
    if (widget.embedded) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Status TV')),
      body: SafeArea(child: content),
    );
  }

  Widget _buildBody() {
    final dash = context.watch<DashboardController>();
    final sync = context.watch<TvSyncService>();

    if (dash.loading && !dash.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      backgroundColor: AppColors.surfaceLow,
      color: AppColors.primaryContainer,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.gutterLg),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Summary(dash: dash, sync: sync),
                  if (dash.isSampleData) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const _SampleDataNotice(),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  for (final station in dash.stations)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _StationRow(
                        station: station,
                        status: sync.statusFor(station.id),
                        serverDevice: station.device,
                        serverDeviceUid: dash
                            .serverDeviceFor(station.id)
                            ?.deviceUid,
                        busy: sync.isBusy(station.id),
                        onPair: () => _pair(station),
                        onUnpair: () => _unpair(station),
                        onResend: () => _resend(station),
                        onRefresh: () => context
                            .read<TvSyncService>()
                            .refreshStatus(station.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Penjelasan apa yang nyata dan apa yang contoh.
///
/// Dipasang justru di layar ini karena di sinilah operator menguji sambungan
/// TV. Saat perhatian ada pada TV, angka contoh paling mudah terbaca sebagai
/// angka asli — dan itu kekeliruan yang mahal kalau terbawa ke kesimpulan.
class _SampleDataNotice extends StatelessWidget {
  const _SampleDataNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: AppColors.tertiaryContainer.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.tertiaryContainer.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.science_outlined,
            size: 18,
            color: AppColors.tertiaryContainer,
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sambungan TV nyata, data billing masih contoh',
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.tertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Status "Tersambung", alamat, dan perangkat di bawah ini '
                  'dibaca langsung dari TV. Tapi sesi, nama customer, dan '
                  'nominal berasal dari data contoh — timer yang tampil di TV '
                  'memang benar dikirim, hanya isinya belum dari transaksi '
                  'sungguhan.',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Ringkasan ────────────────────────────────────────────────────────

class _Summary extends StatelessWidget {
  const _Summary({required this.dash, required this.sync});

  final DashboardController dash;
  final TvSyncService sync;

  @override
  Widget build(BuildContext context) {
    final stations = dash.stations;
    final online = stations.where((station) {
      if (sync.isLinked(station.id)) {
        return sync.statusFor(station.id).health == TvLinkHealth.online;
      }
      return station.device?.status == DeviceStatus.online;
    }).length;
    final problems = stations.where((station) {
      if (sync.isLinked(station.id)) {
        final health = sync.statusFor(station.id).health;
        return health == TvLinkHealth.unreachable ||
            health == TvLinkHealth.rejected;
      }
      return station.device != null &&
          station.device!.status != DeviceStatus.online;
    }).length;
    final notRegistered = stations
        .where(
          (station) => !sync.isLinked(station.id) && station.device == null,
        )
        .length;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppDecoration.card(),
      child: Row(
        children: [
          _Count(
            value: online,
            label: 'Tersambung',
            color: AppColors.secondary,
          ),
          const SizedBox(width: AppSpacing.lg),
          _Count(
            value: problems,
            label: 'Bermasalah',
            color: problems > 0
                ? AppColors.statusExpired
                : AppColors.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.lg),
          _Count(
            value: notRegistered,
            label: 'Belum terdaftar',
            color: AppColors.outline,
          ),
          const Spacer(),
          Flexible(
            child: Text(
              'Perintah dikirim langsung ke TV lewat jaringan lokal',
              textAlign: TextAlign.right,
              style: AppTypography.labelSm.copyWith(color: AppColors.outline),
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label, required this.color});

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: AppTypography.moneyLg.copyWith(color: color)),
          Text(
            label,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Baris per station ────────────────────────────────────────────────

class _StationRow extends StatelessWidget {
  const _StationRow({
    required this.station,
    required this.status,
    required this.serverDevice,
    required this.serverDeviceUid,
    required this.busy,
    required this.onPair,
    required this.onUnpair,
    required this.onResend,
    required this.onRefresh,
  });

  final Station station;
  final TvLinkStatus status;
  final DeviceSummary? serverDevice;

  /// `device_uid` yang diakui server untuk station ini (`GET /devices`).
  ///
  /// `GET /stations` hanya membawa status, bukan identitas — jadi tanpa ini
  /// operator hanya tahu "station ini punya TV", bukan TV yang mana.
  final String? serverDeviceUid;

  final bool busy;
  final Future<void> Function() onPair;
  final Future<void> Function() onUnpair;
  final Future<void> Function() onResend;
  final Future<void> Function() onRefresh;

  bool get _serverOnly => status.link == null && serverDevice != null;

  /// Tablet terpasang ke TV yang bukan TV station ini menurut server.
  ///
  /// Dibandingkan lewat `device_uid`, bukan alamat: alamat berubah setiap
  /// DHCP memberi IP baru, identitas tidak.
  bool get _mismatch {
    final local = status.link?.deviceUid;
    final remote = serverDeviceUid;
    return local != null && remote != null && local != remote;
  }

  Color get _color {
    if (_serverOnly) {
      return switch (serverDevice!.status) {
        DeviceStatus.online => AppColors.secondary,
        DeviceStatus.offline => AppColors.statusExpired,
        DeviceStatus.unknown => AppColors.outline,
      };
    }
    return switch (status.health) {
      TvLinkHealth.online => AppColors.secondary,
      TvLinkHealth.unreachable => AppColors.statusExpired,
      TvLinkHealth.rejected => AppColors.statusWarning,
      TvLinkHealth.unlinked => AppColors.outline,
    };
  }

  String get _label {
    if (_serverOnly) {
      return switch (serverDevice!.status) {
        DeviceStatus.online => 'Online di Laravel',
        DeviceStatus.offline => 'Offline di Laravel',
        DeviceStatus.unknown => 'Status Laravel tidak diketahui',
      };
    }
    return switch (status.health) {
      TvLinkHealth.online => 'Tersambung',
      TvLinkHealth.unreachable => 'Tidak merespons',
      TvLinkHealth.rejected => 'Pairing ditolak',
      TvLinkHealth.unlinked => 'Belum dipasang',
    };
  }

  IconData get _icon {
    if (_serverOnly && serverDevice!.status == DeviceStatus.offline) {
      return Icons.tv_off;
    }
    return switch (status.health) {
      TvLinkHealth.online => Icons.tv,
      TvLinkHealth.unreachable => Icons.tv_off,
      TvLinkHealth.rejected => Icons.link_off,
      TvLinkHealth.unlinked => Icons.add_to_queue,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecoration.card(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Container(width: AppSize.statusRail, height: 96, color: _color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md - 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        station.code,
                        style: AppTypography.headlineSm.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                      if (station.consoleType != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          station.consoleType!,
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.outline,
                          ),
                        ),
                      ],
                      const SizedBox(width: AppSpacing.sm),
                      Icon(_icon, size: 15, color: _color),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        _label,
                        style: AppTypography.labelMd.copyWith(color: _color),
                      ),
                      const Spacer(),
                      if (busy)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (_serverOnly)
                        _BackendLastContact(device: serverDevice!)
                      else
                        _LastContact(status: status),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm - 2),
                  _detail(),
                  const SizedBox(height: AppSpacing.sm),
                  _actions(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail() {
    final link = status.link;
    final info = status.info;

    if (link == null) {
      if (serverDevice != null) {
        return Text(
          'Terdaftar di Laravel sebagai '
          '${serverDeviceUid ?? 'perangkat tanpa identitas'} · '
          '${serverDevice!.appVersion ?? 'versi tidak diketahui'}. '
          'Token kontrol lokal tidak tersedia di tablet ini — pasangkan dari '
          'tablet ini untuk bisa mengendalikannya.',
          style: AppTypography.bodySm.copyWith(color: AppColors.outline),
        );
      }
      return Text(
        'Pasangkan TV supaya timer dan sesi tampil di layarnya.',
        style: AppTypography.bodySm.copyWith(color: AppColors.outline),
      );
    }

    final bits = <String>[
      link.baseUrl.replaceFirst(RegExp(r'^https?://'), ''),
      if (info != null) info.hardwareLabel,
      if (info != null) info.osLabel,
      if (info != null) info.kioskTier.label,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          bits.join(' · '),
          style: AppTypography.labelSm.copyWith(color: AppColors.outline),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (serverDevice != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Laravel: ${serverDevice!.status.wire}'
            '${serverDeviceUid == null ? '' : ' · $serverDeviceUid'}'
            '${serverDevice!.lastSeenAt == null ? '' : ' · heartbeat ${formatRelative(serverDevice!.lastSeenAt!, ServerTime.instance.now)}'}',
            style: AppTypography.labelSm.copyWith(color: AppColors.outline),
          ),
        ],
        if (_mismatch) ...[
          const SizedBox(height: AppSpacing.xs),
          /*
           * Tablet memegang TV yang TIDAK diakui server untuk station ini.
           *
           * Dibuat mencolok karena gejalanya tidak ada: perintah tetap
           * terkirim dan tetap dijawab, hanya saja ke layar yang salah.
           * Yang menyadarinya pertama adalah customer, bukan operator.
           */
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 14,
                color: AppColors.statusWarning,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Tablet ini terpasang ke ${link.deviceUid}, tapi server '
                  'mengikat station ini ke ${serverDeviceUid!}. Pasangkan '
                  'ulang supaya perintah tidak ke layar yang salah.',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.statusWarning,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (status.lastError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            status.lastError!,
            style: AppTypography.bodySm.copyWith(color: _color),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        // Apa yang SEHARUSNYA tampil di TV. Ini yang dipakai operator untuk
        // membandingkan dengan layar TV tanpa harus berdiri dan melihat.
        if (status.health == TvLinkHealth.online) ...[
          const SizedBox(height: AppSpacing.xs),
          _ExpectedOnTv(station: station),
        ],
      ],
    );
  }

  Widget _actions(BuildContext context) {
    if (status.link == null) {
      /*
       * Tombol pairing HARUS tetap ada walau server sudah mengenal device di
       * station ini.
       *
       * Versi sebelumnya menggantinya dengan teks "minta Admin mengatur ulang
       * pemetaan device" — tindakan yang tidak ada di sistem mana pun: bukan
       * di API, bukan di Admin Web, bukan artisan (OD-041). Operator dijebak
       * di jalan buntu: disuruh melakukan hal yang mustahil, dan dilarang
       * melakukan satu-satunya hal yang berhasil.
       *
       * Memasangkan dari tablet ini memang berhasil untuk TV yang SAMA —
       * `DeviceService::register` mengizinkannya secara eksplisit ("itu
       * kejadian normal saat APK dipasang ulang"). Yang ditolak 409 hanya
       * kalau station dipegang TV LAIN, dan pesan errornya sudah jelas.
       */
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AsyncButton(
              label: serverDevice == null ? 'Pasang TV' : 'Ambil kendali',
              icon: Icons.add_link,
              onPressed: onPair,
            ),
          ),
          if (serverDevice != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pakai kode pendaftaran station ini. Kalau station ternyata '
              'dipegang TV lain, server menolak dan TV lama harus dilepas '
              'lebih dulu dari TV itu sendiri.',
              style: AppTypography.labelSm.copyWith(color: AppColors.outline),
            ),
          ],
        ],
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        AsyncButton(
          label: 'Periksa',
          icon: Icons.refresh,
          outlined: true,
          onPressed: busy ? null : onRefresh,
        ),
        AsyncButton(
          label: 'Kirim ulang',
          icon: Icons.sync,
          outlined: true,
          onPressed: busy ? null : onResend,
        ),
        AsyncButton(
          label: 'Ganti TV',
          icon: Icons.swap_horiz,
          outlined: true,
          onPressed: onPair,
        ),
        AsyncButton(
          label: 'Lepas',
          icon: Icons.link_off,
          outlined: true,
          destructive: true,
          onPressed: onUnpair,
        ),
      ],
    );
  }
}

/// Apa yang seharusnya tampil di layar TV saat ini.
///
/// Dihitung dari data station yang sama yang dikirim ke TV, memakai
/// server-time offset. Kalau angka di sini dan di layar TV berbeda, berarti
/// perintah terakhir tidak sampai — itu diagnosis yang tidak bisa didapat
/// hanya dari status "tersambung".
class _ExpectedOnTv extends StatelessWidget {
  const _ExpectedOnTv({required this.station});

  final Station station;

  @override
  Widget build(BuildContext context) {
    final session = station.session;

    if (session == null) {
      return Row(
        children: [
          const Icon(
            Icons.desktop_access_disabled_outlined,
            size: 13,
            color: AppColors.outline,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            'Di TV: layar idle',
            style: AppTypography.labelSm.copyWith(color: AppColors.outline),
          ),
        ],
      );
    }

    if (session.status == SessionStatus.pendingPayment) {
      return Row(
        children: [
          const Icon(
            Icons.schedule,
            size: 13,
            color: AppColors.statusPendingPayment,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            'Di TV: menunggu pembayaran',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.statusPendingPayment,
            ),
          ),
        ],
      );
    }

    return Consumer<AppTicker>(
      builder: (context, _, __) {
        final endAt = session.endAt;
        if (endAt == null) return const SizedBox.shrink();

        final remaining = ServerTime.instance.remainingUntil(endAt);
        final text = remaining.isNegative
            ? 'Di TV: habis ${formatDurationLabel(remaining.abs().inMinutes)} lalu'
            : 'Di TV: ${formatCountdown(remaining)}';

        return Row(
          children: [
            const Icon(
              Icons.timer_outlined,
              size: 13,
              color: AppColors.secondary,
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            Text(
              text,
              style: AppTypography.labelSm.copyWith(
                color: remaining.isNegative
                    ? AppColors.statusExpired
                    : AppColors.secondary,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LastContact extends StatelessWidget {
  const _LastContact({required this.status});

  final TvLinkStatus status;

  @override
  Widget build(BuildContext context) {
    final at = status.lastOkAt;
    if (at == null) {
      return Text(
        status.link == null ? '' : 'belum ada kontak',
        style: AppTypography.labelSm.copyWith(color: AppColors.outline),
      );
    }

    return Consumer<AppTicker>(
      builder: (context, _, __) => Text(
        formatRelative(at, ServerTime.instance.now),
        style: AppTypography.labelSm.copyWith(color: AppColors.outline),
      ),
    );
  }
}

class _BackendLastContact extends StatelessWidget {
  const _BackendLastContact({required this.device});

  final DeviceSummary device;

  @override
  Widget build(BuildContext context) {
    final at = device.lastSeenAt;
    if (at == null) {
      return Text(
        'belum ada heartbeat',
        style: AppTypography.labelSm.copyWith(color: AppColors.outline),
      );
    }

    return Consumer<AppTicker>(
      builder: (context, _, __) => Text(
        'heartbeat ${formatRelative(at, ServerTime.instance.now)}',
        style: AppTypography.labelSm.copyWith(color: AppColors.outline),
      ),
    );
  }
}
