package id.cempaka.tvagent

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Penyimpanan state agen.
 *
 * PRD §16 mewajibkan TV menyimpan `end_at` dan state minimum untuk recovery:
 * setelah TV restart, timer harus lanjut dari waktu yang benar **tanpa**
 * menunggu operator atau server. Itu inti dari T12.
 *
 * `SharedPreferences` dipilih, bukan DataStore: yang disimpan hanya segelintir
 * nilai, dan menambah dependensi untuk itu tidak sepadan. Tulisannya
 * `commit()` sinkron pada perubahan penting — kalau TV mati listrik sedetik
 * setelah sesi dimulai, `end_at` harus sudah ada di disk.
 */
class StateStore(private val context: Context) : TokenHolder, AgentStateHolder, ServerAddressStore {

    private val prefs: SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    init {
        if (prefs.contains(KEY_TOKEN) && !prefs.getBoolean(KEY_SERVER_REGISTERED, false)) {
            prefs.edit()
                .remove(KEY_TOKEN)
                .remove(KEY_STATION)
                .remove(KEY_SESSION)
                .remove(KEY_CUSTOMER)
                .remove(KEY_STARTED)
                .remove(KEY_END)
                .remove(KEY_PHASE)
                .putString(KEY_MODE, DisplayMode.PAIRING.name)
                .commit()
        }
    }

    private val _state = MutableStateFlow(load())

    /** State terkini. Satu sumber untuk UI dan server HTTP. */
    val state: StateFlow<AgentState> = _state.asStateFlow()

    // ── Alamat server ─────────────────────────────────────────────────

    /**
     * Alamat Laravel terakhir yang terbukti benar — DEC-041.
     *
     * `commit()` sinkron, bukan `apply()`: TV sering kehilangan listrik tanpa
     * peringatan, dan kalau alamat ini hilang, TV harus memindai ulang
     * jaringan saat boot — justru di saat paling sibuk.
     */
    override val apiBaseUrl: String?
        get() = prefs.getString(KEY_API_BASE, null)

    override fun rememberApiBaseUrl(baseUrl: String) {
        prefs.edit().putString(KEY_API_BASE, baseUrl).commit()
    }

    /**
     * Alamat publik lewat reverse proxy — cadangan saat LAN diam (DEC-053).
     *
     * Dibaca dari BuildConfig, bukan disimpan di prefs: ia TIDAK ditemukan
     * dengan memindai dan tidak pernah berubah sendiri, jadi menyimpannya
     * hanya menambah satu nilai basi yang bisa bertahan setelah build baru.
     *
     * Kosong diubah jadi `null` supaya `ServerConnector` tidak perlu tahu
     * bedanya "tidak dikonfigurasi" dan "string kosong".
     */
    override val fallbackApiBaseUrl: String?
        get() = BuildConfig.FALLBACK_API_BASE_URL.takeIf { it.isNotBlank() }

    /** Kapan alamat publik terakhir terbukti hidup. Lihat [ServerConnector]. */
    override val fallbackProvenAt: Long
        get() = prefs.getLong(KEY_FALLBACK_PROVEN, 0L)

    override fun rememberFallbackProven(atMillis: Long) {
        prefs.edit().putLong(KEY_FALLBACK_PROVEN, atMillis).commit()
    }

    // ── Pairing ───────────────────────────────────────────────────────

    /** Token yang harus dibawa setiap perintah operator. Null = belum pair. */
    override val currentToken: String?
        get() = if (prefs.getBoolean(KEY_SERVER_REGISTERED, false)) {
            prefs.getString(KEY_TOKEN, null)
        } else {
            null
        }

    /** Alias yang lebih deskriptif untuk pemanggil di luar [Pairing]. */
    val deviceToken: String? get() = currentToken

    /**
     * ID device yang stabil antar restart, dipakai operator untuk mengenali
     * TV yang sama walau IP-nya berubah.
     */
    /**
     * Identitas TV, bertahan melewati pemasangan ulang aplikasi.
     *
     * Aturannya ada di [DeviceUid]; di sini hanya pengambilan nilai dan
     * penyimpanannya. Hasilnya SELALU disimpan, termasuk saat diturunkan dari
     * ANDROID_ID, supaya identitas tidak ikut berubah kalau cara
     * penurunannya suatu saat diubah.
     */
    val deviceUid: String
        get() {
            val tersimpan = prefs.getString(KEY_UID, null)
            val uid = DeviceUid.resolve(
                stored = tersimpan,
                androidId = android.provider.Settings.Secure.getString(
                    context.contentResolver,
                    android.provider.Settings.Secure.ANDROID_ID,
                ),
                random = {
                    "tv-" + java.util.UUID.randomUUID()
                        .toString().replace("-", "").take(12)
                },
            )
            if (uid != tersimpan) {
                prefs.edit().putString(KEY_UID, uid).commit()
            }
            return uid
        }

    override fun onPaired(token: String, stationCode: String) {
        prefs.edit()
            .putString(KEY_TOKEN, token)
            .putBoolean(KEY_SERVER_REGISTERED, true)
            .commit()
        update(
            _state.value.copy(
                mode = DisplayMode.IDLE,
                stationCode = stationCode,
            )
        )
    }

    /**
     * Cabut pairing. Token dan sesi dihapus, state kembali ke PAIRING.
     *
     * Dipanggil operator saat TV dipindah ke station lain atau diganti —
     * PRD §10 mewajibkan token dapat dicabut.
     */
    fun unpair() {
        prefs.edit()
            .remove(KEY_TOKEN)
            .remove(KEY_SERVER_REGISTERED)
            .commit()
        update(AgentState.UNPAIRED)
    }

    // ── Sesi ──────────────────────────────────────────────────────────

    override val current: AgentState get() = _state.value

    override fun replace(next: AgentState) = update(next)

    override fun dropSession() = clearSession()

    fun update(next: AgentState) {
        _state.value = next
        persist(next)
    }

    fun clearSession() {
        update(
            _state.value.copy(
                mode = if (deviceToken == null) DisplayMode.PAIRING else DisplayMode.IDLE,
                sessionId = null,
                customerLabel = null,
                startedAtMillis = null,
                endAtMillis = null,
                phase = StartupPhase.NONE,
            )
        )
    }

    // ── Persistensi ───────────────────────────────────────────────────

    private fun persist(s: AgentState) {
        prefs.edit().apply {
            putString(KEY_MODE, s.mode.name)
            putString(KEY_STATION, s.stationCode)
            putString(KEY_SESSION, s.sessionId)
            putString(KEY_CUSTOMER, s.customerLabel)
            s.startedAtMillis?.let { putLong(KEY_STARTED, it) } ?: remove(KEY_STARTED)
            s.endAtMillis?.let { putLong(KEY_END, it) } ?: remove(KEY_END)
            putString(KEY_PHASE, s.phase.name)
        }.commit()
    }

    private fun load(): AgentState {
        val token = prefs.getString(KEY_TOKEN, null)
        val savedMode = prefs.getString(KEY_MODE, null)
            ?.let { runCatching { DisplayMode.valueOf(it) }.getOrNull() }

        // Belum pernah pair -> apa pun yang tersimpan tidak relevan.
        if (token == null) return AgentState.UNPAIRED

        return AgentState(
            // LOCKED tidak pernah dipulihkan: perilakunya belum diputuskan
            // (OD-001), jadi TV yang restart dalam keadaan itu kembali ke
            // keadaan yang pasti aman.
            mode = when (savedMode) {
                null, DisplayMode.PAIRING, DisplayMode.LOCKED -> DisplayMode.IDLE
                else -> savedMode
            },
            stationCode = prefs.getString(KEY_STATION, null),
            sessionId = prefs.getString(KEY_SESSION, null),
            customerLabel = prefs.getString(KEY_CUSTOMER, null),
            startedAtMillis = prefs.takeIf { it.contains(KEY_STARTED) }
                ?.getLong(KEY_STARTED, 0L),
            endAtMillis = prefs.takeIf { it.contains(KEY_END) }
                ?.getLong(KEY_END, 0L),

            /*
             * Tahap pembukaan TIDAK dipulihkan apa adanya.
             *
             * TV yang restart di tengah sesi tidak boleh memutar ulang video
             * pembuka — customer sudah bermain, dan 10 detik logo di tengah
             * permainan adalah gangguan, bukan sambutan. Yang tersimpan hanya
             * dipakai untuk membedakan "sudah sempat diserahkan" dari
             * "belum", dan keduanya pulih langsung ke HANDED_OVER.
             */
            phase = prefs.getString(KEY_PHASE, null)
                ?.let { runCatching { StartupPhase.valueOf(it) }.getOrNull() }
                ?.let { if (it == StartupPhase.NONE) it else StartupPhase.HANDED_OVER }
                ?: StartupPhase.NONE,
        )
    }

    private companion object {
        const val PREFS = "cempaka_tv_agent"
        const val KEY_API_BASE = "api_base_url"
        const val KEY_TOKEN = "device_token"
        const val KEY_SERVER_REGISTERED = "server_registered"
        const val KEY_FALLBACK_PROVEN = "fallback_proven_at"
        const val KEY_UID = "device_uid"
        const val KEY_MODE = "mode"
        const val KEY_PHASE = "phase"
        const val KEY_STATION = "station_code"
        const val KEY_SESSION = "session_id"
        const val KEY_CUSTOMER = "customer_label"
        const val KEY_STARTED = "started_at"
        const val KEY_END = "end_at"
    }
}
