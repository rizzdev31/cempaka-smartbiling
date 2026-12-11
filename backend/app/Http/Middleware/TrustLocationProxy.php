<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

/**
 * Memberi tahu Laravel bahwa ia berada di belakang reverse proxy (DEC-053).
 *
 * Tanpa ini, request yang masuk lewat domain HTTPS tetap dianggap HTTP:
 * `GET https://domain/admin` menjawab `Location: http://domain/login` —
 * turun kelas ke jalur polos, membawa cookie sesi Admin Web bersamanya.
 *
 * ## Kenapa bukan `trustProxies()` di bootstrap/app.php
 *
 * Cara itu membaca `env('TRUSTED_PROXIES')` saat bootstrap. `deploy/install.sh`
 * menjalankan `config:cache`, dan dengan config ter-cache Laravel TIDAK memuat
 * `.env` lagi — `env()` mengembalikan `null`, proxy berhenti dipercaya, dan
 * tidak ada error apa pun yang muncul. Gejalanya hanya "redirect-nya http
 * lagi", berhari-hari setelah penyebabnya.
 *
 * Di sini `config()` dibaca saat REQUEST, jadi config cache justru membantu
 * dan tidak ada yang bisa hilang diam-diam.
 */
class TrustLocationProxy
{
    public function handle(Request $request, Closure $next)
    {
        $trusted = array_values(array_filter(array_map(
            'trim',
            explode(',', (string) config('proxy.trusted', '')),
        )));

        /*
         * Dipanggil SELALU, termasuk saat daftarnya kosong.
         *
         * `setTrustedProxies` menulis ke state static milik Symfony. Kalau
         * hanya dipanggil ketika daftar tidak kosong, nilai dari request
         * sebelumnya tetap menempel — dan di proses yang berumur panjang
         * (Octane, test berurutan) itu berarti proxy masih dipercaya setelah
         * konfigurasinya dicabut. Daftar kosong = tidak ada yang dipercaya.
         */
        Request::setTrustedProxies(
            $trusted,
            Request::HEADER_X_FORWARDED_FOR
                | Request::HEADER_X_FORWARDED_HOST
                | Request::HEADER_X_FORWARDED_PORT
                | Request::HEADER_X_FORWARDED_PROTO,
        );

        return $next($request);
    }
}
