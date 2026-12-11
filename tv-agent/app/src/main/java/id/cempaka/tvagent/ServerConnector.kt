package id.cempaka.tvagent

/** Bagaimana sambungan didapat. */
enum class ConnectOutcome {
    /** Alamat yang diingat masih benar. Tidak ada pemindaian. */
    REMEMBERED,

    /** Alamat lama diam; server ditemukan di alamat baru dan sudah disimpan. */
    REDISCOVERED,

    /**
     * LAN tidak menjawab; tersambung lewat alamat publik (reverse proxy).
     *
     * Dipisahkan dari REMEMBERED supaya UI bisa menunjukkan bahwa TV sedang
     * bergantung pada internet — jalur ini mati kalau ISP mati, dan operator
     * berhak tahu itu SEBELUM customer datang, bukan saat checkout gagal.
     */
    FALLBACK,

    /** Tidak ada server billing, baik di jaringan ini maupun di alamat publik. */
    NOT_FOUND,
}

data class ConnectResult(
    val outcome: ConnectOutcome,
    val server: DiscoveredServer? = null,
) {
    val connected: Boolean get() = outcome != ConnectOutcome.NOT_FOUND

    /**
     * Alamat berganti. Pemanggil harus membangun ulang apa pun yang
     * memegang alamat lama — terutama koneksi WebSocket, yang tidak akan
     * gagal dengan sendirinya; ia hanya diam.
     */
    val addressChanged: Boolean get() = outcome == ConnectOutcome.REDISCOVERED

    /** Sedang lewat internet, bukan LAN. */
    val viaPublicAddress: Boolean get() = outcome == ConnectOutcome.FALLBACK
}

/**
 * Menyambung ke Laravel tanpa ada yang mengetik IP di TV — DEC-041.
 *
 * Urutannya: coba yang diingat dulu, baru memindai.
 *
 * Urutan itu bukan sekadar optimasi. Pemindaian memakan 2–5 detik dan
 * membuka ratusan soket; melakukannya setiap boot akan memperlambat setiap
 * kali TV dinyalakan, demi masalah yang muncul sebulan sekali.
 *
 * Aturannya sengaja sama dengan `ServerConnector` di Flutter.
 */
class ServerConnector(
    private val store: ServerAddressStore,
    private val discovery: ServerDiscovery = ServerDiscovery(),
) {

    suspend fun connect(): ConnectResult {
        val remembered = store.apiBaseUrl

        if (remembered != null) {
            val alive = discovery.probe(remembered)
            if (alive != null) {
                return ConnectResult(ConnectOutcome.REMEMBERED, alive)
            }
        }

        val found = discovery.discover()
        if (found != null) {
            store.rememberApiBaseUrl(found.baseUrl)
            return ConnectResult(ConnectOutcome.REDISCOVERED, found)
        }

        /*
         * LAN diam. Coba alamat publik lewat reverse proxy — DEC-053.
         *
         * Urutannya TIDAK BOLEH dibalik. Kalau alamat publik dicoba lebih
         * dulu, TV akan bergantung pada internet padahal server ada satu
         * meter darinya, dan ISP mati berarti rental berhenti berjualan.
         */
        val fallback = store.fallbackApiBaseUrl?.takeIf { it.isNotBlank() }
        if (fallback != null) {
            val alive = discovery.probe(fallback)
            if (alive != null) {
                /*
                 * SENGAJA tidak disimpan lewat rememberApiBaseUrl.
                 *
                 * Kalau disimpan, boot berikutnya menemukan alamat publik
                 * sebagai "yang diingat", mem-probe-nya lebih dulu, berhasil
                 * — dan TV menetap di jalur internet selamanya meski LAN
                 * sudah sehat. Prioritas LAN akan hilang diam-diam setelah
                 * satu kali gangguan jaringan.
                 */
                return ConnectResult(ConnectOutcome.FALLBACK, alive)
            }
        }

        /*
         * Dua sebab yang tidak bisa dibedakan dari sini: server pindah
         * alamat, atau server memang sedang mati. Alamat lama sengaja
         * DIPERTAHANKAN — kalau dihapus, mematikan laptop sebentar akan
         * membuat setiap TV lupa alamatnya dan memindai ulang dari nol.
         */
        return ConnectResult(ConnectOutcome.NOT_FOUND)
    }
}
