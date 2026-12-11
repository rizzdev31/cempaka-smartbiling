package id.cempaka.tvagent

/**
 * Installs the token issued by Laravel during station enrollment and validates
 * it for local operator commands.
 */
class Pairing(private val store: TokenHolder) {

    val isLocked: Boolean = false

    fun installServerToken(token: String?, stationCode: String?): String? {
        val normalizedToken = token?.trim().orEmpty()
        val normalizedStation = stationCode?.trim()?.uppercase().orEmpty()
        if (normalizedToken.isEmpty() || normalizedStation.isEmpty()) return null

        store.onPaired(normalizedToken, normalizedStation)
        return normalizedToken
    }

    fun isTokenValid(token: String?): Boolean {
        val expected = store.currentToken ?: return false
        val given = token.orEmpty()
        return given.length == expected.length && constantTimeEquals(given, expected)
    }

    private fun constantTimeEquals(a: String, b: String): Boolean {
        if (a.length != b.length) return false
        var diff = 0
        for (i in a.indices) diff = diff or (a[i].code xor b[i].code)
        return diff == 0
    }
}
