package id.cempaka.tvagent

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Identitas TV yang bertahan melewati pemasangan ulang.
 *
 * Kenapa ini penting: uid lama adalah UUID acak di SharedPreferences dengan
 * `allowBackup="false"`. Sekali data aplikasi hilang, TV yang sama muncul
 * sebagai perangkat BARU — station harus dipasangkan ulang dengan PIN, dan
 * daftar device di server menumpuk baris basi untuk satu TV fisik.
 */
class DeviceUidTest {

    private val acak = { "tv-acak" }

    @Test
    fun `nilai tersimpan selalu menang`() {
        // TV yang sudah terpasang tidak boleh berganti identitas hanya
        // karena aplikasinya diperbarui — itu menciptakan masalah yang
        // justru sedang diperbaiki.
        assertEquals(
            "tv-lama123456",
            DeviceUid.resolve(stored = "tv-lama123456", androidId = "abc123", random = acak),
        )
    }

    @Test
    fun `tanpa nilai tersimpan diturunkan dari ANDROID_ID dan stabil`() {
        val a = DeviceUid.resolve(stored = null, androidId = "a1b2c3d4e5f60718", random = acak)
        val b = DeviceUid.resolve(stored = null, androidId = "a1b2c3d4e5f60718", random = acak)

        assertEquals("pemasangan ulang harus menghasilkan uid yang sama", a, b)
        assertTrue(a.startsWith("tv-"))
        assertEquals(15, a.length)
        assertNotEquals("tv-acak", a)
    }

    @Test
    fun `ANDROID_ID tidak dipakai mentah`() {
        // uid ini dikirim ke server dan masuk ke log; ANDROID_ID adalah
        // pengenal perangkat dan tidak boleh ikut tersebar.
        val id = "a1b2c3d4e5f60718"
        val uid = DeviceUid.resolve(stored = null, androidId = id, random = acak)

        assertTrue("ANDROID_ID bocor ke uid", !uid.contains(id))
    }

    @Test
    fun `perangkat berbeda mendapat uid berbeda`() {
        val a = DeviceUid.resolve(stored = null, androidId = "1111111111111111", random = acak)
        val b = DeviceUid.resolve(stored = null, androidId = "2222222222222222", random = acak)

        assertNotEquals(a, b)
    }

    @Test
    fun `huruf besar dan spasi tidak mengubah identitas`() {
        assertEquals(
            DeviceUid.resolve(stored = null, androidId = "a1b2c3d4e5f60718", random = acak),
            DeviceUid.resolve(stored = null, androidId = "  A1B2C3D4E5F60718 ", random = acak),
        )
    }

    @Test
    fun `ANDROID_ID yang terkenal rusak ditolak`() {
        /*
         * Beberapa image lama mengembalikan nilai yang SAMA untuk semua
         * perangkat. Kalau dipakai, dua TV memakai uid identik dan saling
         * menendang dari station yang sama — kerusakan yang jauh lebih buruk
         * daripada sekadar harus pairing ulang.
         */
        for (rusak in listOf("9774d56d682e549c", "0000000000000000", "null", "", "   ")) {
            assertEquals(
                "ANDROID_ID rusak '$rusak' tidak boleh dipakai",
                "tv-acak",
                DeviceUid.resolve(stored = null, androidId = rusak, random = acak),
            )
        }
    }

    @Test
    fun `tanpa ANDROID_ID jatuh ke acak`() {
        assertEquals("tv-acak", DeviceUid.resolve(stored = null, androidId = null, random = acak))
    }

    @Test
    fun `nilai tersimpan kosong dianggap tidak ada`() {
        assertEquals("tv-acak", DeviceUid.resolve(stored = "  ", androidId = null, random = acak))
    }
}
