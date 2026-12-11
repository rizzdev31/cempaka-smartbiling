<?php

/*
 * Reverse proxy di depan server lokasi (DEC-053).
 *
 * Nilainya SENGAJA lewat env, bukan ditulis di sini: alamat proxy adalah
 * detail satu lokasi, dan `.env` tidak pernah di-commit (CLAUDE.md §4).
 * Kosong = tidak ada proxy yang dipercaya, yang merupakan default aman:
 * header X-Forwarded-* dari siapa pun akan diabaikan.
 */
return [

    /*
     * Daftar IP proxy, dipisah koma. Contoh: "192.168.0.110".
     *
     * JANGAN diisi "*" di sini. Server ini juga bisa dihubungi LANGSUNG di
     * LAN pada port 8000, jadi mempercayai semua pengirim berarti tablet mana
     * pun bisa memalsukan X-Forwarded-For — dan IP itu masuk ke audit log
     * pembayaran. Percayai alamat proxy-nya saja.
     */
    'trusted' => env('TRUSTED_PROXIES', ''),

];
