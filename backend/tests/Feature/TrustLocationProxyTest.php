<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Route;
use Tests\TestCase;

/**
 * Reverse proxy di depan server lokasi — DEC-053.
 *
 * Tanpa middleware ini, request yang masuk lewat domain HTTPS tetap dianggap
 * HTTP, dan `/admin` menjawab `Location: http://.../login` — menurunkan
 * kelas koneksi beserta cookie sesi Admin Web yang dibawanya.
 *
 * Test ini SENGAJA tidak memakai database: ia menguji middleware, dan harus
 * tetap bisa dijalankan saat MySQL tidak hidup.
 */
class TrustLocationProxyTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Route::get('/_uji-proxy', fn () => response()->json([
            'secure' => request()->isSecure(),
            'url' => url('/login'),
            'ip' => request()->ip(),
        ]));
    }

    public function test_header_proxy_diabaikan_kalau_tidak_ada_yang_dipercaya(): void
    {
        config()->set('proxy.trusted', '');

        $this->get('/_uji-proxy', [
            'X-Forwarded-Proto' => 'https',
            'X-Forwarded-For' => '203.0.113.9',
        ])->assertJson(['secure' => false, 'ip' => '127.0.0.1']);
    }

    public function test_proxy_yang_dipercaya_membuat_request_dianggap_https(): void
    {
        // 127.0.0.1 = alamat pengirim pada request test.
        config()->set('proxy.trusted', '127.0.0.1');

        $r = $this->get('/_uji-proxy', ['X-Forwarded-Proto' => 'https']);

        $r->assertJson(['secure' => true]);
        $this->assertStringStartsWith('https://', $r->json('url'));
    }

    public function test_ip_asli_klien_dibaca_dari_proxy_yang_dipercaya(): void
    {
        // Penting karena IP ini masuk ke audit log pembayaran.
        config()->set('proxy.trusted', '127.0.0.1');

        $this->get('/_uji-proxy', ['X-Forwarded-For' => '203.0.113.9'])
            ->assertJson(['ip' => '203.0.113.9']);
    }

    public function test_pengirim_lain_tidak_bisa_memalsukan_header(): void
    {
        /*
         * Inilah alasan `proxy.trusted` tidak boleh diisi "*": server ini
         * juga dihubungi LANGSUNG di LAN port 8000, jadi "*" membuat tablet
         * mana pun bisa mengarang IP-nya sendiri di audit log.
         */
        config()->set('proxy.trusted', '192.168.99.99');

        $this->get('/_uji-proxy', [
            'X-Forwarded-Proto' => 'https',
            'X-Forwarded-For' => '203.0.113.9',
        ])->assertJson(['secure' => false, 'ip' => '127.0.0.1']);
    }
}
