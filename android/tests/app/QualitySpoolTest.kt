package com.follow.clash

import com.google.gson.JsonObject
import com.google.gson.JsonParser
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

class QualitySpoolTest {
    @get:Rule val temp = TemporaryFolder()

    private val on = """{"enabled":true,"key":"${"a".repeat(64)}"}"""
    private val off = """{"enabled":false}"""

    private class Source : QualitySource {
        var enabled = false
        var settings: JsonObject? = null
        var pending = 10L
        var failAck = false
        var takes = 0

        override fun configure(params: JsonObject) {
            enabled = params.get("enabled").asBoolean
            settings = params
        }

        override fun take(): JsonObject = JsonObject().apply {
            takes++
            addProperty("enabled", enabled)
            addProperty("id", pending)
            addProperty("more", false)
            addProperty("epoch", "one")
            addProperty("networkChanged", false)
            addProperty("dropped", 0)
            add("entries", com.google.gson.JsonArray())
        }

        override fun ack(id: Long) {
            check(id == pending)
            check(!failAck)
            pending = 0
        }
    }

    @Test
    fun recordingIsOptInAndSurvivesAnEngineRestart() {
        val dir = temp.newFolder()
        val source = Source()
        val first = QualitySpool(dir, source)
        first.collect()
        assertEquals(0, source.takes)
        first.configure(on)
        source.enabled = false
        val next = QualitySpool(dir, source)
        next.collect()
        assertTrue(source.enabled)
        assertEquals(0L, source.pending)
        val value = JsonParser.parseString(next.read()!!).asJsonObject
        assertEquals(10L, value.get("id").asLong)
        next.acknowledge(10)
        next.configure(off)
        assertNull(next.read())
        assertFalse(source.enabled)
        assertTrue(dir.listFiles()!!.isEmpty())
    }

    @Test
    fun legacyFiltersAreDroppedBeforeTheFirstBackgroundReadAndOnReconfigure() {
        val dir = temp.newFolder()
        val source = Source()
        val expected = JsonParser.parseString(on).asJsonObject.apply { addProperty("scope", "9") }
        val legacy = expected.deepCopy().apply {
            addProperty("app", "browser")
            addProperty("service", "example.test")
        }.toString()
        val file = File(dir, "options")
        file.writeText(legacy)
        val spool = QualitySpool(dir, source)
        spool.collect()
        assertEquals(expected, source.settings)
        assertEquals(expected, JsonParser.parseString(file.readText()))
        spool.configure(legacy)
        assertEquals(expected, source.settings)
        assertEquals(expected, JsonParser.parseString(file.readText()))
        assertTrue(File(dir, "10.json").exists())
    }

    @Test
    fun failedAckHasOneDurableCopyAndClearTurnsOffTheRecorder() {
        val dir = temp.newFolder()
        val source = Source()
        val spool = QualitySpool(dir, source)
        spool.configure(on)
        source.failAck = true
        assertThrows(IllegalStateException::class.java) { spool.collect() }
        assertTrue(File(dir, "10.json").isFile)
        source.failAck = false
        spool.collect()
        assertEquals(1, dir.listFiles()!!.count { it.extension == "json" })
        spool.clear()
        assertFalse(source.enabled)
        assertTrue(dir.listFiles()!!.isEmpty())
    }

    @Test
    fun backgroundCanKeepAnInFlightForegroundBatchWithoutASecondAck() {
        val dir = temp.newFolder()
        val source = Source()
        val spool = QualitySpool(dir, source)
        spool.configure(on)
        val live = spool.read()
        spool.collect(ending = true)
        assertEquals(live, spool.read())
        spool.acknowledge(10)
        assertFalse(File(dir, "10.json").exists())
        assertEquals(0L, source.pending)
    }

    @Test
    fun drainAfterDisconnectSkipsCoreAndSurfacesDamagedFiles() {
        val dir = temp.newFolder()
        val source = Source()
        val spool = QualitySpool(dir, source)
        spool.configure(on)
        File(dir, "17.json").writeText("{")
        val gap = JsonParser.parseString(spool.read(storedOnly = true)!!).asJsonObject
        assertEquals(17L, gap.get("id").asLong)
        assertEquals(1, gap.get("dropped").asInt)
        assertTrue(File(dir, "17.json").exists())
        spool.acknowledge(17)
        assertNull(spool.read(storedOnly = true))
        assertEquals(0, source.takes)
        spool.collect(ending = true)
        assertEquals(10L, JsonParser.parseString(spool.read(storedOnly = true)!!).asJsonObject.get("id").asLong)
        spool.clear()
        assertFalse(File(dir, "10.json").exists())
        assertNull(spool.read())
    }

    @Test
    fun stoppingBehindABacklogKeepsTheLatestBatchButClearingDiscardsIt() {
        val dir = temp.newFolder()
        val source = Source()
        val spool = QualitySpool(dir, source)
        spool.configure(on)
        repeat(16) { File(dir, "${100 + it}.json").writeText("{}") }
        spool.configure(off)
        assertFalse(source.enabled)
        assertEquals(0L, source.pending)
        assertTrue(File(dir, "10.json").isFile)
        assertFalse(File(dir, "options").exists())
        spool.configure(on)
        source.pending = 22
        val takes = source.takes
        spool.clear()
        assertEquals(takes, source.takes)
        assertNull(spool.read(storedOnly = true))
        assertTrue(dir.listFiles()!!.isEmpty())
    }

    @Test
    fun aDiskFailureDoesNotPreventOptingOut() {
        val dir = temp.newFolder()
        val source = Source()
        val spool = QualitySpool(dir, source)
        spool.configure(on)
        assertTrue(File(dir, "writing").mkdir())
        spool.configure(off)
        assertFalse(source.enabled)
        assertFalse(File(dir, "options").exists())
        assertNull(spool.read())
    }

    @Test
    fun writeFailureKeepsTheBatchInCore() {
        val dir = temp.newFolder()
        val source = Source()
        val spool = QualitySpool(dir, source)
        spool.configure(on)
        File(dir, "writing").mkdir()
        assertThrows(java.io.IOException::class.java) { spool.collect() }
        assertEquals(10L, source.pending)
    }
}
