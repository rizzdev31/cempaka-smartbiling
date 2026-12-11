package id.cempaka.tvagent

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class PairingTest {

    @Test
    fun `token server disimpan dengan kode station normal`() {
        val store = FakeStore()
        val pairing = Pairing(store)

        assertEquals(
            "server-token-1",
            pairing.installServerToken(" server-token-1 ", " st01 "),
        )
        assertEquals("server-token-1", store.currentToken)
        assertEquals("ST01", store.current.stationCode)
        assertTrue(store.current.isPaired)
    }

    @Test
    fun `token atau station kosong tidak dipasang`() {
        val store = FakeStore()
        val pairing = Pairing(store)

        assertNull(pairing.installServerToken(null, "ST01"))
        assertNull(pairing.installServerToken("token", " "))
        assertNull(store.currentToken)
        assertFalse(store.current.isPaired)
    }

    @Test
    fun `token lokal hanya diterima jika sama persis`() {
        val store = FakeStore()
        val pairing = Pairing(store)
        pairing.installServerToken("server-token-1", "ST01")

        assertTrue(pairing.isTokenValid("server-token-1"))
        assertFalse(pairing.isTokenValid(null))
        assertFalse(pairing.isTokenValid(""))
        assertFalse(pairing.isTokenValid("server-token-2"))
    }

    @Test
    fun `token tidak diterima sebelum pendaftaran server`() {
        val pairing = Pairing(FakeStore())

        assertFalse(pairing.isTokenValid("anything"))
    }
}
