package id.cempaka.tvagent

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BackendDeviceClientTest {

    @Test
    fun `registration sends enrollment station and idempotency key`() = runBlocking {
        val store = connectedStore()
        val requests = mutableListOf<CapturedRequest>()
        val client = client(store, requests) { method, _, _, _ ->
            assertEquals("POST", method)
            DeviceApiResponse(
                statusCode = 201,
                body = Json.encode(
                    mapOf(
                        "data" to mapOf(
                            "device_token" to "issued-token",
                            "station" to mapOf("code" to "ST01"),
                        ),
                    ),
                ),
                serverTime = null,
            )
        }

        val result = client.register(
            enrollmentCode = "ABC234",
            expectedStationCode = "ST01",
            deviceUid = "tv-0123456789ab",
            capabilities = capabilities(),
            idempotencyKey = "9aebf4d0-6554-4f16-8a50-7fd86fb451c1",
        )

        assertEquals("issued-token", result.token)
        assertEquals("ST01", result.stationCode)
        val request = requests.single()
        assertEquals(
            "9aebf4d0-6554-4f16-8a50-7fd86fb451c1",
            request.headers["Idempotency-Key"],
        )
        val body = Json.decode(request.body)
        assertEquals("ABC234", body.string("enrollment_code"))
        assertEquals("ST01", body.string("station_code"))
        assertEquals("tv-0123456789ab", body.string("device_uid"))
    }

    @Test
    fun `heartbeat reconciles the server session and includes local state`() = runBlocking {
        val store = connectedStore()
        val requests = mutableListOf<CapturedRequest>()
        val state = serverState()
        val client = client(store, requests) { method, _, _, _ ->
            assertEquals("POST", method)
            DeviceApiResponse(
                statusCode = 200,
                body = Json.encode(
                    mapOf(
                        "data" to mapOf(
                            "acknowledged" to true,
                            "state_match" to false,
                            "state" to state,
                        ),
                    ),
                ),
                serverTime = null,
            )
        }

        val result = client.heartbeat(
            token = "issued-token",
            state = AgentState(
                mode = DisplayMode.TIMER,
                stationCode = "ST01",
                sessionId = "00000000-0000-4000-8000-000000000001",
                startedAtMillis = 1_760_000_000_000,
                endAtMillis = 1_760_003_600_000,
            ),
            appVersion = "1.0.0",
            uptimeSeconds = 120,
        )

        assertFalse(result.stateMatch)
        assertEquals("ST01", result.state.stationCode)
        assertEquals("TIMER", result.state.displayMode)
        assertEquals("00000000-0000-4000-8000-000000000001", result.state.session?.id)
        val request = requests.single()
        assertEquals("issued-token", request.headers["X-Device-Token"])
        val body = Json.decode(request.body)
        assertEquals("00000000-0000-4000-8000-000000000001", body.string("known_session_id"))
        assertEquals("1.0.0", body.string("app_version"))
        assertEquals(120L, body.long("uptime_seconds"))
        assertTrue(body.string("known_end_at")!!.startsWith("2025-10-09T"))
    }

    private fun connectedStore() = FakeStore().apply {
        savedBaseUrl = "http://192.168.0.77:8000"
    }

    private fun client(
        store: FakeStore,
        requests: MutableList<CapturedRequest>,
        response: (String, String, Map<String, String>, String?) -> DeviceApiResponse,
    ) = BackendDeviceClient(
        addressStore = store,
        discovery = ServerDiscovery(
            fetcher = HealthFetcher {
                """{"data":{"app":"${ServerDiscovery.APP_ID}"}}"""
            },
        ),
        transport = DeviceApiTransport { method, url, headers, body ->
            requests += CapturedRequest(method, url, headers, body)
            response(method, url, headers, body)
        },
    )

    private fun capabilities() = DeviceCapabilities(
        manufacturer = "Google",
        model = "Pixel Tablet",
        androidRelease = "16",
        sdkInt = 36,
        isTelevision = false,
        hasLeanback = false,
        isDeviceOwner = false,
        isLockTaskPermitted = false,
        kioskTier = KioskTier.SOFT,
        appVersion = "1.0.0",
    )

    private fun serverState() = mapOf(
        "station" to mapOf("code" to "ST01", "name" to "Station 1"),
        "session" to mapOf(
            "id" to "00000000-0000-4000-8000-000000000001",
            "status" to "ACTIVE",
            "started_at" to "2025-10-09T08:00:00Z",
            "end_at" to "2025-10-09T09:00:00Z",
            "customer_label" to "Budi",
        ),
        "display" to mapOf("mode" to "TIMER"),
    )

    private data class CapturedRequest(
        val method: String,
        val url: String,
        val headers: Map<String, String>,
        val body: String?,
    )
}
