package cn.wesurvey.sdk

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import java.io.File

class WeSurveyCoreTest {
    private val fixturesDir: File by lazy {
        val candidates = listOf(
            File("../../protocol/fixtures"),
            File("../protocol/fixtures"),
            File("packages/sdks/protocol/fixtures"),
        )
        candidates.firstOrNull { it.isDirectory }
            ?: error("Could not locate protocol/fixtures from ${File(".").absolutePath}")
    }

    private fun readJson(relativePath: String): JSONObject =
        JSONObject(File(fixturesDir, relativePath).readText(Charsets.UTF_8))

    @Test
    fun clampMatchesSharedFixtures() {
        val fixture = readJson("clamp-cases.json")
        val portrait = fixture.getJSONArray("portrait")
        for (i in 0 until portrait.length()) {
            val item = portrait.getJSONObject(i)
            assertEquals(
                "portrait[$i]",
                item.getDouble("expected"),
                WeSurveyFraction.clampPortrait(item.getDouble("input")),
                0.0,
            )
        }
        val landscape = fixture.getJSONArray("landscape")
        for (i in 0 until landscape.length()) {
            val item = landscape.getJSONObject(i)
            assertEquals(
                "landscape[$i]",
                item.getDouble("expected"),
                WeSurveyFraction.clampLandscape(item.getDouble("input")),
                0.0,
            )
        }
    }

    @Test
    fun urlCasesMatchSharedFixtures() {
        val cases = readJson("url-cases.json").getJSONArray("cases")
        for (i in 0 until cases.length()) {
            val item = cases.getJSONObject(i)
            val name = item.getString("name")
            val input = item.getString("input")
            if (item.has("error") && !item.isNull("error")) {
                try {
                    WeSurveyUrl.appendingSdkQuery(input)
                    fail("$name: expected error ${item.getString("error")}")
                } catch (e: WeSurveyException) {
                    assertEquals(name, item.getString("error"), e.code)
                }
            } else {
                val expected = item.getString("expected")
                assertEquals(name, expected, WeSurveyUrl.appendingSdkQuery(input))
                // 幂等性校验
                assertEquals("$name (idempotent)", expected, WeSurveyUrl.appendingSdkQuery(expected))
            }
        }
    }

    @Test
    fun appendingSdkQueryPreservesPercentEncoding() {
        val url = "https://example.com/s/abc?redirect=https%3A%2F%2Fa.com%3Fx%3D1%26y%3D2#top"
        assertEquals(
            "https://example.com/s/abc?redirect=https%3A%2F%2Fa.com%3Fx%3D1%26y%3D2&wesurvey_sdk=1#top",
            WeSurveyUrl.appendingSdkQuery(url),
        )
    }

    @Test
    fun appendingSdkQueryRejectsMissingHost() {
        for (input in listOf("https:foo", "https:///path")) {
            try {
                WeSurveyUrl.appendingSdkQuery(input)
                fail("$input: expected invalid_url")
            } catch (e: WeSurveyException) {
                assertEquals(input, WeSurveyException.INVALID_URL, e.code)
            }
        }
    }

    @Test
    fun allowlistMatchesSharedFixtures() {
        val fixture = readJson("allowlist-cases.json")
        val surveyUrl = fixture.getString("surveyUrl")
        val extraArray: JSONArray = fixture.getJSONArray("extraAllowedHosts")
        val extra = (0 until extraArray.length()).map { extraArray.getString(it) }
        val allowlist = WeSurveyAllowlist(surveyUrl, extra)
        val cases = fixture.getJSONArray("cases")
        for (i in 0 until cases.length()) {
            val item = cases.getJSONObject(i)
            val name = item.getString("name")
            val actual = allowlist.errorIfBlocked(item.getString("url"))
            if (item.isNull("error")) {
                assertNull(name, actual)
            } else {
                assertNotNull(name, actual)
                assertEquals(name, item.getString("error"), actual?.code)
            }
        }
    }

    @Test
    fun permissionOriginRequiresHttpsAndAllowedHost() {
        val allowlist = WeSurveyAllowlist("https://survey.example.com/s/abc", listOf("static.example.com"))
        assertNull(allowlist.errorIfOriginBlocked("https://survey.example.com"))
        assertNull(allowlist.errorIfOriginBlocked("https://STATIC.EXAMPLE.COM/"))
        assertEquals(WeSurveyException.UNSUPPORTED_SCHEME, allowlist.errorIfOriginBlocked("about:blank")?.code)
        assertEquals(
            WeSurveyException.UNSUPPORTED_SCHEME,
            allowlist.errorIfOriginBlocked("blob:https://survey.example.com/1234")?.code,
        )
        assertEquals(
            WeSurveyException.UNSUPPORTED_SCHEME,
            allowlist.errorIfOriginBlocked("blob:https://evil.example.org/1234")?.code,
        )
        assertEquals(
            WeSurveyException.UNSUPPORTED_SCHEME,
            allowlist.errorIfOriginBlocked("http://survey.example.com")?.code,
        )
        assertEquals(
            WeSurveyException.HOST_NOT_ALLOWED,
            allowlist.errorIfOriginBlocked("https://evil.example.org")?.code,
        )

        val trimmed = WeSurveyAllowlist(
            "https://survey.example.com/s/abc",
            listOf("  Static.Example.COM  ", "", "   "),
        )
        assertNull(trimmed.errorIfBlocked("https://static.example.com/a"))
    }

    @Test
    fun goldenEventsMatchSharedFixtures() {
        val eventNames = listOf("loaded", "submitted", "dismissed", "failed")
        for (name in eventNames) {
            val raw = File(fixturesDir, "events/$name.json").readText(Charsets.UTF_8)
            val event = WeSurveyEvent.parse(raw)
            assertNotNull("events/$name.json", event)
            assertEquals("events/$name.json", name, event?.type)
            if (name == "submitted") {
                assertEquals("ab12", event?.answerHash)
                assertEquals(true, event?.autoClose)
            }
            if (name == "dismissed") {
                assertEquals("user", event?.reason)
            }
            if (name == "failed") {
                assertEquals("load_failed", event?.errorCode)
            }
        }
        assertNull(WeSurveyEvent.parse("""{"source":"other","version":1,"type":"loaded"}"""))
        assertTrue(WeSurveyEvent.parse("""{"source":"wesurvey","version":1,"type":"unknown_future"}""") != null)
    }
}
