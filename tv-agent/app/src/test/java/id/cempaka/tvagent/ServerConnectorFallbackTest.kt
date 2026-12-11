package id.cempaka.tvagent

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Cadangan alamat publik — DEC-053.
 *
 * Yang dijaga di sini bukan "bisa tersambung", tapi URUTANNYA: LAN selalu
 * dicoba lebih dulu, dan alamat publik tidak boleh menetap. Kalau dua aturan
 * itu longgar, TV bergantung pada internet tanpa ada yang sadar — sampai ISP
 * mati di tengah jam sibuk dan rental tidak bisa menerima pembayaran.
 */
class ServerConnectorFallbackTest {

    private val publik = "https://publik.example.com"

    private fun healthBody() = """
        {"data":{"app":"${ServerDiscovery.APP_ID}","instance":"Cempaka",
        "status":"ok","version":"v1","database":"ok","broadcast":"reverb"},
        "meta":{"server_time":"2026-12-11T03:00:00Z"}}
    """.trimIndent()

    /** Hanya [hidupDi] yang menjawab; sisanya mati, seperti port tertutup. */
    private inner class FakeNetwork(private val hidupDi: Set<String>) : HealthFetcher {
        val diminta = CopyOnWriteArrayList<String>()

        override fun get(url: String): String? {
            diminta += url
            val base = url.removeSuffix("/api/v1/health")
            return if (base in hidupDi) healthBody() else null
        }
    }

    private fun discovery(net: FakeNetwork) =
        ServerDiscovery(fetcher = net, localAddresses = { listOf("10.0.2.16") })

    @Test
    fun `LAN dipakai dan alamat publik tidak disentuh saat LAN hidup`() {
        val lan = "http://192.168.0.138:8000"
        val net = FakeNetwork(setOf(lan, publik))
        val store = FakeAddressStore(remembered = lan, fallback = publik)

        val r = runBlocking { ServerConnector(store, discovery(net)).connect() }

        assertEquals(ConnectOutcome.REMEMBERED, r.outcome)
        assertEquals(lan, r.server?.baseUrl)
        assertTrue(
            "alamat publik tidak boleh dihubungi saat LAN hidup",
            net.diminta.none { it.startsWith(publik) },
        )
    }

    @Test
    fun `alamat publik dipakai hanya setelah LAN dan pemindaian gagal`() {
        val net = FakeNetwork(setOf(publik))
        val store = FakeAddressStore(remembered = null, fallback = publik)

        val r = runBlocking { ServerConnector(store, discovery(net)).connect() }

        assertTrue(
            "LAN harus dipindai lebih dulu",
            net.diminta.any { it.startsWith("http://10.0.2.") },
        )
        assertEquals(ConnectOutcome.FALLBACK, r.outcome)
        assertTrue(r.viaPublicAddress)
        assertEquals(publik, r.server?.baseUrl)
    }

    @Test
    fun `alamat publik TIDAK disimpan sebagai alamat yang diingat`() {
        /*
         * Inti DEC-053. Kalau disimpan, boot berikutnya mem-probe alamat
         * publik lebih dulu, berhasil, dan TV menetap di jalur internet
         * selamanya — prioritas LAN hilang diam-diam setelah satu gangguan.
         */
        val store = FakeAddressStore(remembered = null, fallback = publik)

        runBlocking { ServerConnector(store, discovery(FakeNetwork(setOf(publik)))).connect() }

        assertNull("alamat publik tidak boleh menetap", store.apiBaseUrl)
    }

    @Test
    fun `tanpa alamat publik hasilnya tetap NOT_FOUND`() {
        val store = FakeAddressStore(remembered = null, fallback = null)

        val r = runBlocking {
            ServerConnector(store, discovery(FakeNetwork(emptySet()))).connect()
        }

        assertEquals(ConnectOutcome.NOT_FOUND, r.outcome)
    }

    private class FakeAddressStore(
        remembered: String?,
        private val fallback: String?,
    ) : ServerAddressStore {
        private var tersimpan: String? = remembered
        override val apiBaseUrl: String? get() = tersimpan
        override fun rememberApiBaseUrl(baseUrl: String) { tersimpan = baseUrl }
        override val fallbackApiBaseUrl: String? get() = fallback
    }
}
