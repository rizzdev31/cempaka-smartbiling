import 'package:flutter_test/flutter_test.dart';
import 'package:operator_app/core/config/api_config.dart';

/// Alamat server yang diketik operator — DEC-002.
///
/// Layar Pengaturan ada supaya salah IP tidak berarti rebuild APK di lokasi.
/// Itu hanya berguna kalau apa yang diketik buru-buru tetap menghasilkan
/// alamat yang benar.
void main() {
  group('normalizeBaseUrl', () {
    test('menambahkan skema dan port default', () {
      expect(
        ApiConfig.normalizeBaseUrl('192.168.0.50'),
        'http://192.168.0.50:8000',
      );
    });

    test('membiarkan alamat yang sudah lengkap', () {
      expect(
        ApiConfig.normalizeBaseUrl('http://192.168.0.50:8000'),
        'http://192.168.0.50:8000',
      );
    });

    test('membuang garis miring di ujung', () {
      expect(
        ApiConfig.normalizeBaseUrl('http://192.168.0.50:8000/'),
        'http://192.168.0.50:8000',
      );
    });

    test('port 80 dan 443 tidak digandakan', () {
      /*
       * `Uri.hasPort` bernilai false untuk port default skemanya, jadi
       * pemeriksaan naif mengira alamat ini belum punya port dan
       * menghasilkan `...:80:8000` — alamat yang tidak bisa dihubungi,
       * dengan pesan error yang tidak menjelaskan apa pun.
       */
      expect(
        ApiConfig.normalizeBaseUrl('http://192.168.0.50:80'),
        'http://192.168.0.50:80',
      );
      expect(
        ApiConfig.normalizeBaseUrl('https://billing.example.com:443'),
        'https://billing.example.com:443',
      );
    });

    /*
     * Perilaku ini BERUBAH saat reverse proxy ada (DEC-053). Sebelumnya `:8000`
     * ditambahkan ke apa pun tanpa port, termasuk nama domain — dan proxy
     * melayani 443, bukan 8000, jadi alamatnya tidak bisa dihubungi.
     */
    test('nama domain https TIDAK diberi port: proxy melayani 443', () {
      expect(
        ApiConfig.normalizeBaseUrl('https://billing.example.com'),
        'https://billing.example.com',
      );
    });

    test('nama domain tanpa skema dianggap https lewat proxy', () {
      expect(
        ApiConfig.normalizeBaseUrl('cempaka.example.com'),
        'https://cempaka.example.com',
      );
    });

    test('IP mentah tanpa port tetap http:8000 - itu server di LAN', () {
      expect(
        ApiConfig.normalizeBaseUrl('192.168.0.138'),
        'http://192.168.0.138:8000',
      );
    });

    test('domain yang menyebut port dihormati apa adanya', () {
      // Operator yang mengetik port jelas-jelas memaksudkan jalur langsung,
      // bukan proxy TLS.
      expect(
        ApiConfig.normalizeBaseUrl('cempaka.example.com:8000'),
        'http://cempaka.example.com:8000',
      );
    });
  });

  group('validateBaseUrl', () {
    test('kosong ditolak', () {
      expect(ApiConfig.validateBaseUrl('  '), isNotNull);
    });

    test('alamat wajar diterima', () {
      expect(ApiConfig.validateBaseUrl('192.168.0.50:8000'), isNull);
    });
  });
}
