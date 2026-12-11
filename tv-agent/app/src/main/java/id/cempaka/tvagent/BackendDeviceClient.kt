package id.cempaka.tvagent

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.time.Instant
import java.util.UUID

data class RegisteredDevice(
    val token: String,
    val stationCode: String,
)

data class DeviceSessionState(
    val id: String,
    val status: String,
    val startedAtMillis: Long?,
    val endAtMillis: Long?,
    val customerLabel: String?,
)

data class DeviceServerState(
    val stationCode: String,
    val session: DeviceSessionState?,
    val displayMode: String,
)

data class DeviceHeartbeatResult(
    val stateMatch: Boolean,
    val state: DeviceServerState,
)

data class DeviceApiResponse(
    val statusCode: Int,
    val body: String,
    val serverTime: String?,
)

fun interface DeviceApiTransport {
    fun execute(
        method: String,
        url: String,
        headers: Map<String, String>,
        body: String?,
    ): DeviceApiResponse
}

class DeviceApiException(
    val code: String,
    override val message: String,
    val httpStatus: Int,
    cause: Throwable? = null,
) : Exception(message, cause)

class BackendDeviceClient(
    private val addressStore: ServerAddressStore,
    private val discovery: ServerDiscovery = ServerDiscovery(),
    private val transport: DeviceApiTransport = HttpDeviceApiTransport(),
) {
    suspend fun register(
        enrollmentCode: String,
        expectedStationCode: String,
        deviceUid: String,
        capabilities: DeviceCapabilities,
        idempotencyKey: String,
    ): RegisteredDevice {
        val response = request(
            method = "POST",
            path = "/devices/register",
            body = Json.encode(
                mapOf(
                    "enrollment_code" to enrollmentCode,
                    "station_code" to expectedStationCode,
                    "device_uid" to deviceUid,
                    "model" to "${capabilities.manufacturer} ${capabilities.model}",
                    "os_version" to "Android ${capabilities.androidRelease}",
                    "app_version" to capabilities.appVersion,
                )
            ),
            extraHeaders = mapOf("Idempotency-Key" to idempotencyKey),
        )

        val data = response.child("data")
            ?: invalidResponse("Pendaftaran tidak mengembalikan data device.")
        val token = data.string("device_token")
            ?: invalidResponse("Server tidak mengembalikan token device.")
        val stationCode = data.child("station")?.string("code")
            ?: invalidResponse("Server tidak mengembalikan kode station.")

        return RegisteredDevice(token, stationCode)
    }

    suspend fun state(token: String): DeviceServerState {
        val response = request(
            method = "GET",
            path = "/devices/me/state",
            token = token,
        )
        return parseState(
            response.child("data")
                ?: invalidResponse("State server tidak memiliki data."),
        )
    }

    suspend fun heartbeat(
        token: String,
        state: AgentState,
        appVersion: String,
        uptimeSeconds: Long,
    ): DeviceHeartbeatResult {
        val sessionId = state.sessionId?.takeIf(UUID_PATTERN::matches)
        val response = request(
            method = "POST",
            path = "/devices/heartbeat",
            token = token,
            body = Json.encode(
                mapOf(
                    "app_version" to appVersion,
                    "uptime_seconds" to uptimeSeconds,
                    "known_session_id" to sessionId,
                    "known_end_at" to state.endAtMillis?.let {
                        Instant.ofEpochMilli(it).toString()
                    },
                )
            ),
        )
        val data = response.child("data")
            ?: invalidResponse("Heartbeat tidak mengembalikan data.")
        val remoteState = data.child("state")
            ?: invalidResponse("Heartbeat tidak mengembalikan state server.")

        return DeviceHeartbeatResult(
            stateMatch = data.bool("state_match"),
            state = parseState(remoteState),
        )
    }

    private suspend fun request(
        method: String,
        path: String,
        token: String? = null,
        body: String? = null,
        extraHeaders: Map<String, String> = emptyMap(),
    ): JsonBody {
        val server = ServerConnector(addressStore, discovery).connect().server
            ?: throw DeviceApiException(
                code = "SERVER_NOT_FOUND",
                message = "Server billing tidak ditemukan di jaringan lokal.",
                httpStatus = 503,
            )
        val headers = buildMap {
            put("Accept", "application/json")
            if (body != null) put("Content-Type", "application/json")
            if (token != null) put("X-Device-Token", token)
            putAll(extraHeaders)
        }

        val startedAt = System.currentTimeMillis()
        val result = try {
            withContext(Dispatchers.IO) {
                transport.execute(
                    method,
                    "${server.baseUrl}/api/v1$path",
                    headers,
                    body,
                )
            }
        } catch (e: IOException) {
            throw DeviceApiException(
                code = "SERVER_UNREACHABLE",
                message = "Tidak bisa menghubungi server billing.",
                httpStatus = 503,
                cause = e,
            )
        }
        val roundTripMillis = System.currentTimeMillis() - startedAt

        result.serverTime?.let { time ->
            val serverMillis = try {
                Instant.parse(time).toEpochMilli()
            } catch (e: Exception) {
                throw DeviceApiException(
                    code = "SERVER_TIME_INVALID",
                    message = "Server mengirim waktu yang tidak valid.",
                    httpStatus = 502,
                    cause = e,
                )
            }
            TimeSync.sync(serverMillis, roundTripMillis)
        }

        val envelope = Json.decode(result.body)
        if (result.statusCode !in 200..299) {
            val error = envelope.child("error")
            throw DeviceApiException(
                code = error?.string("code") ?: "SERVER_ERROR",
                message = error?.string("message") ?: "Server billing menolak permintaan.",
                httpStatus = result.statusCode,
            )
        }

        return envelope
    }

    private fun parseState(data: JsonBody): DeviceServerState {
        val stationCode = data.child("station")?.string("code")
            ?: invalidResponse("State server tidak menyertakan station.")
        val sessionBody = data.child("session")
        val session = sessionBody?.let {
            DeviceSessionState(
                id = it.string("id")
                    ?: invalidResponse("State sesi server tidak memiliki ID."),
                status = it.string("status")
                    ?: invalidResponse("State sesi server tidak memiliki status."),
                startedAtMillis = it.string("started_at")?.toEpochMillis(),
                endAtMillis = it.string("end_at")?.toEpochMillis(),
                customerLabel = it.string("customer_label"),
            )
        }
        val displayMode = data.child("display")?.string("mode")
            ?: invalidResponse("State server tidak menyertakan display mode.")

        return DeviceServerState(stationCode, session, displayMode)
    }

    private fun String.toEpochMillis(): Long =
        try {
            Instant.parse(this).toEpochMilli()
        } catch (e: Exception) {
            throw DeviceApiException(
                code = "SERVER_STATE_INVALID",
                message = "Server mengirim waktu sesi yang tidak valid.",
                httpStatus = 502,
                cause = e,
            )
        }

    private fun invalidResponse(message: String): Nothing =
        throw DeviceApiException(
            code = "SERVER_RESPONSE_INVALID",
            message = message,
            httpStatus = 502,
        )

    private companion object {
        val UUID_PATTERN = Regex(
            "^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$"
        )
    }
}

class HttpDeviceApiTransport : DeviceApiTransport {
    override fun execute(
        method: String,
        url: String,
        headers: Map<String, String>,
        body: String?,
    ): DeviceApiResponse {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.requestMethod = method
            connection.connectTimeout = 5_000
            connection.readTimeout = 5_000
            headers.forEach(connection::setRequestProperty)

            if (body != null) {
                connection.doOutput = true
                connection.outputStream.bufferedWriter(Charsets.UTF_8).use { it.write(body) }
            }

            val statusCode = connection.responseCode
            val stream = if (statusCode in 200..299) {
                connection.inputStream
            } else {
                connection.errorStream
            }
            val responseBody = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            return DeviceApiResponse(
                statusCode = statusCode,
                body = responseBody,
                serverTime = connection.getHeaderField("X-Server-Time"),
            )
        } finally {
            connection.disconnect()
        }
    }
}
