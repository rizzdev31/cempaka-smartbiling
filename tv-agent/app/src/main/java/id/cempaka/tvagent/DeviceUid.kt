package id.cempaka.tvagent

import java.security.MessageDigest

/**
 * Identitas TV yang bertahan melewati pemasangan ulang aplikasi.
 *
 * ## Masalah yang diperbaiki
 *
 * Sebelumnya uid adalah UUID acak yang hanya tersimpan di SharedPreferences,
 * dan `allowBackup="false"` membuatnya tidak punya jalur pemulihan. Akibatnya
 * setiap kali data aplikasi hilang — pasang ulang dari Android Studio,
 * "clear data", reset pabrik — TV yang SAMA muncul sebagai perangkat BARU di
 * server. Bukan hanya kehilangan token: kehilangan identitas.
 *
 * Yang dilihat operator: station harus dipasangkan ulang dengan PIN, dan
 * daftar device di server menumpuk baris basi untuk satu TV fisik.
 *
 * ## Cara kerjanya
 *
 * `ANDROID_ID` bertahan melewati pemasangan ulang aplikasi (berubah hanya
 * saat reset pabrik), jadi uid diturunkan darinya. Nilainya **di-hash**, tidak
 * dipakai mentah: ANDROID_ID adalah pengenal perangkat, dan uid ini terkirim
 * ke server serta tercatat di log.
 *
 * Nilai yang sudah tersimpan **selalu menang**. TV yang hari ini sudah
 * terpasang tidak boleh berganti identitas hanya karena aplikasinya
 * diperbarui — itu justru akan menciptakan masalah yang sedang diperbaiki.
 */
object DeviceUid {

    /** Panjang bagian unik, mengikuti format lama `tv-xxxxxxxxxxxx`. */
    private const val LENGTH = 12

    /**
     * ANDROID_ID yang terkenal rusak: beberapa image lama mengembalikan nilai
     * yang SAMA untuk semua perangkat. Kalau dipakai, dua TV akan memakai uid
     * identik dan saling menendang dari station yang sama.
     */
    private val TIDAK_SAH = setOf("", "9774d56d682e549c", "0000000000000000", "null")

    fun resolve(
        stored: String?,
        androidId: String?,
        random: () -> String,
    ): String {
        if (!stored.isNullOrBlank()) return stored

        val id = androidId?.trim()?.lowercase()
        if (id != null && id !in TIDAK_SAH) {
            return "tv-" + hash(id).take(LENGTH)
        }

        // Tidak ada identitas stabil yang bisa dipercaya. Acak, dan uid akan
        // berganti kalau data hilang — lebih baik daripada dua TV bertabrakan.
        return random()
    }

    /** `tv-` + 12 heksa pertama dari SHA-256. */
    private fun hash(value: String): String =
        MessageDigest.getInstance("SHA-256")
            .digest(value.toByteArray())
            .joinToString("") { "%02x".format(it) }
}
