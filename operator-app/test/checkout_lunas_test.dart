// Checkout sesi yang sudah lunas — kejadian paling biasa di rental.
//
// Customer Prepaid membayar di depan lalu pulang sebelum waktunya habis.
// Tidak ada sisa tagihan: sisa waktunya hangus, bukan ditagih (DEC-024).
//
// Sebelum test ini ada, dialog checkout SELALU mengirim satu baris
// pembayaran berisi `balanceDue`. Saat nilainya nol, server menolaknya
// dengan 422 (`payments.*.amount` minimal 1) dan sesi tidak bisa ditutup
// sama sekali. Yang terlihat operator cuma "Unprocessable Content".

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operator_app/core/time/server_time.dart';
import 'package:operator_app/data/fake/fake_billing_repository.dart';
import 'package:operator_app/domain/models/enums.dart';
import 'package:operator_app/domain/models/models.dart';
import 'package:operator_app/ui/session/session_actions.dart';
import 'package:operator_app/ui/session/session_detail_controller.dart';

/// Mencatat apa yang benar-benar dikirim ke `checkout`.
class _RepoPerekam extends FakeBillingRepository {
  List<({PaymentMethod method, int amount, String? reference})>? terkirim;

  @override
  Future<CheckoutResult> checkout({
    required String sessionId,
    required List<({PaymentMethod method, int amount, String? reference})>
        payments,
    required String idempotencyKey,
  }) {
    terkirim = payments;
    return super.checkout(
      sessionId: sessionId,
      payments: payments,
      idempotencyKey: idempotencyKey,
    );
  }
}

void main() {
  setUp(() {
    ServerTime.instance.resetForTest();
    ServerTime.instance.sync(DateTime.now().toUtc());
  });

  /// Sesi Prepaid yang sudah dibayar penuh, memakai aturan fake repository
  /// itu sendiri — bukan objek yang dirakit tangan, supaya totals-nya
  /// dihitung dengan cara yang sama seperti di aplikasi.
  Future<(Session, _RepoPerekam)> sesiLunas() async {
    final repo = _RepoPerekam();
    final stations = await repo.fetchStations();
    final kosong = stations.firstWhere((s) => s.session == null);
    final paket = (await repo.fetchPackages())
        .firstWhere((p) => p.durationMinutes > 0);

    final dibuat = await repo.createSession(
      stationId: kosong.id,
      packageId: paket.id,
      mode: SessionMode.prepaid,
      idempotencyKey: 'uji-1',
      customerName: 'Walk-in',
    );

    final dibayar = await repo.addPayment(
      sessionId: dibuat.id,
      method: PaymentMethod.cash,
      amount: dibuat.totals.grandTotal,
      idempotencyKey: 'uji-2',
    );

    return (dibayar.session, repo);
  }

  testWidgets('sesi lunas: checkout mengirim daftar pembayaran KOSONG',
      (tester) async {
    /*
     * Dibungkus `runAsync`: `testWidgets` berjalan di zona FakeAsync, dan
     * `FakeBillingRepository` memakai `Future.delayed` untuk meniru latensi
     * jaringan. Tanpa `runAsync`, delay itu tidak pernah selesai dan test
     * menggantung sebelum sempat memompa widget apa pun.
     */
    late final Session session;
    late final _RepoPerekam repo;
    await tester.runAsync(() async {
      final hasil = await sesiLunas();
      session = hasil.$1;
      repo = hasil.$2;
    });
    expect(session.totals.balanceDue, 0,
        reason: 'prasyarat test: sesi harus sudah lunas');

    final ctrl = SessionDetailController(repo, session.id);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () =>
                showCheckoutDialog(context, ctrl: ctrl, session: session),
            child: const Text('buka'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Tidak ada yang perlu dibayar, jadi operator tidak ditanya metodenya.
    expect(find.text('Tidak ada sisa tagihan. Sesi tinggal ditutup.'),
        findsOneWidget);
    expect(find.text('Metode'), findsNothing);

    await tester.tap(find.text('Selesaikan Sesi'));
    /*
     * `pumpAndSettle` TIDAK dipakai: AsyncButton menampilkan
     * CircularProgressIndicator selama request berjalan, dan animasinya
     * tidak pernah berhenti sendiri — pumpAndSettle akan menunggu
     * selamanya. Durasinya ditetapkan supaya test selesai pasti.
     */
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(repo.terkirim, isNotNull, reason: 'checkout tidak pernah dipanggil');
    expect(
      repo.terkirim,
      isEmpty,
      reason: 'mengirim baris pembayaran Rp 0 membuat server menjawab 422 '
          'dan sesi tidak bisa ditutup',
    );
  });

  testWidgets('masih ada tagihan: metode pembayaran tetap ditanyakan',
      (tester) async {
    final repo = _RepoPerekam();
    late final Session session;
    await tester.runAsync(() async {
      final stations = await repo.fetchStations();
      final kosong = stations.firstWhere((s) => s.session == null);
      final paket = (await repo.fetchPackages())
          .firstWhere((p) => p.durationMinutes > 0);

      // Dibuat tapi TIDAK dibayar — masih ada sisa tagihan.
      session = await repo.createSession(
        stationId: kosong.id,
        packageId: paket.id,
        mode: SessionMode.prepaid,
        idempotencyKey: 'uji-3',
        customerName: 'Walk-in',
      );
    });
    expect(session.totals.balanceDue, greaterThan(0));

    final ctrl = SessionDetailController(repo, session.id);

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () =>
                showCheckoutDialog(context, ctrl: ctrl, session: session),
            child: const Text('buka'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Metode'), findsOneWidget);
    expect(find.text('Tidak ada sisa tagihan. Sesi tinggal ditutup.'),
        findsNothing);
  });
}
