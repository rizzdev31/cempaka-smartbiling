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
    private val now: () -> Long = System::currentTimeMillis,
) {

    suspend fun connect(): ConnectResult {
        val remembered = store.apiBaseUrl

        if (remembered != null) {
            val alive = discovery.probe(remembered)
            if (alive != null) {
                return ConnectResult(ConnectOutcome.REMEMBERED, alive)
            }
        }

        /*
         * Sedang bergantung pada alamat publik dan belum waktunya memeriksa
         * LAN lagi: pakai alamat publik langsung, JANGAN memindai.
         *
         * Pemindaian membuka ratusan soket dan memakan detik-detik. Kalau
         * dilakukan sebelum setiap heartbeat, di jaringan yang LAN-nya memang
         * kosong satu siklus menjadi lebih lama daripada selang heartbeat —
         * heartbeat berhenti, server menandai TV OFFLINE, padahal aplikasinya
         * hidup dan jamnya tersinkron. Itu persis gejala yang pernah muncul.
         *
         * LAN tetap menang: setiap RECHECK_MILLIS, pemindaian dijalankan lagi
         * dan TV pindah balik ke LAN begitu LAN sehat.
         */
        val fallback = store.fallbackApiBaseUrl?.takeIf { it.isNotBlank() }
        if (fallback != null && now() - store.fallbackProvenAt < RECHECK_MILLIS) {
            val alive = discovery.probe(fallback)
            if (alive != null) {
                store.rememberFallbackProven(now())
                return ConnectResult(ConnectOutcome.FALLBACK, alive)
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
        if (fallback != null) {
            val alive = discovery.probe(fallback)
            if (alive != null) {
                store.rememberFallbackProven(now())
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

    companion object {
        /**
         * Selang pemeriksaan ulang LAN saat sedang memakai alamat publik.
         *
         * Lima menit: cukup jarang supaya heartbeat tidak pernah kelaparan,
         * cukup sering supaya TV tidak bertahan lama di jalur internet
         * setelah LAN kembali sehat.
         */
        const val RECHECK_MILLIS = 5 * 60 * 1000L
    }
}
