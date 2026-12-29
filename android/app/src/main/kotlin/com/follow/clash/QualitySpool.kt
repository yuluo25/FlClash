package com.follow.clash

import com.follow.clash.common.GlobalState
import com.follow.clash.core.Core
import com.google.gson.JsonArray
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.io.File
import java.io.FileOutputStream

internal interface QualitySource {
    fun configure(params: JsonObject)
    fun take(): JsonObject
    fun ack(id: Long)
}

internal class QualitySpool(
    private val dir: File,
    private val source: QualitySource,
    private val clock: () -> Long = System::currentTimeMillis,
) {
    private val options = File(dir, "options")
    private var initialized = false
    private var enabled = false
    private var lastRead: Long? = null
    private var queued: ArrayDeque<File>? = null

    private fun nodeOptions(text: String) = JsonParser.parseString(text).asJsonObject.apply {
        remove("app")
        remove("service")
    }

    @Synchronized
    fun configure(text: String) {
        val request = nodeOptions(text)
        if (request.get("enabled").asBoolean) {
            check(request.get("key").asString.matches(Regex("[a-f0-9]{64}")))
            val stored = request.toString()
            val changed = !options.exists() || options.readText() != stored
            if (enabled && changed) keepPending(ending = true)
            source.configure(request)
            try {
                if (changed) save(options, stored)
            } catch (e: Exception) {
                source.configure(off())
                throw e
            }
            enabled = true
        } else {
            // The UI may still be draining older files. Never let a failed
            // final write keep the recorder on after the user opts out.
            if (enabled) runCatching { keepPending(ending = true) }
            turnOff()
        }
        initialized = true
    }

    private fun turnOff() {
        if (options.exists()) check(options.delete())
        enabled = false
        source.configure(off())
    }

    @Synchronized
    fun collect(ending: Boolean = false) {
        if (!initialized) {
            enabled = options.isFile
            initialized = true
        }
        if (!enabled) return
        val now = clock()
        if (!ending && lastRead?.let { now - it in 0 until 30_000L } == true) return
        val text = options.readText()
        val request = nodeOptions(text)
        val stored = request.toString()
        if (text != stored) save(options, stored)
        source.configure(request)
        keepPending(ending)
    }

    private fun keepPending(ending: Boolean) {
        val files = files()
        var bytes = files.sumOf { it.length() }
        var count = files.size
        repeat(8) {
            if (count >= MAX_FILES || bytes >= MAX_SIZE) return
            val batch = source.take()
            val id = batch.get("id").asLong
            if (id == 0L) return
            val file = batchFile(id)
            if (!file.exists()) {
                save(file, batch.toString())
                queued = null
                bytes += file.length()
                count++
            }
            source.ack(id)
            if (!ending && !batch.get("more").asBoolean) return
        }
    }

    // The UI commits a live batch before acking it. A background step can
    // keep the same batch while that commit is pending.
    @Synchronized
    fun read(storedOnly: Boolean = false): String? {
        lastRead = clock()
        val queue = queued ?: ArrayDeque(files()).also { queued = it }
        while (queue.isNotEmpty()) {
            val file = queue.first()
            if (file.isFile && file.lastModified() >= clock() - RETENTION) return readFile(file)
            if (file.exists()) check(file.delete())
            queue.removeFirst()
        }
        if (!enabled || storedOnly) return null
        val live = source.take()
        if (!live.get("enabled").asBoolean && options.isFile) {
            source.configure(JsonParser.parseString(options.readText()).asJsonObject)
        }
        return live.toString()
    }

    private fun readFile(file: File): String {
        val id = file.nameWithoutExtension.toLong()
        val text = file.readText()
        val valid = runCatching {
            val batch = JsonParser.parseString(text).asJsonObject
            batch.get("id").asLong == id && batch.get("entries").isJsonArray &&
                batch.has("epoch") && batch.has("dropped") && batch.has("networkChanged") &&
                batch.has("enabled") && batch.has("more")
        }.getOrDefault(false)
        if (valid) return text
        return JsonObject().apply {
            addProperty("enabled", enabled)
            addProperty("id", id)
            addProperty("epoch", "spool")
            addProperty("networkChanged", false)
            addProperty("dropped", 1)
            addProperty("more", true)
            add("entries", JsonArray())
        }.toString()
    }

    @Synchronized
    fun acknowledge(id: Long) {
        val file = batchFile(id)
        if (file.exists()) {
            check(file.delete())
            if (queued?.firstOrNull() == file) queued?.removeFirst() else queued = null
        } else {
            source.ack(id)
        }
    }

    @Synchronized
    fun clear() {
        turnOff()
        files().forEach { check(it.delete()) }
        lastRead = null
        queued = null
    }

    private fun off() = JsonObject().apply { addProperty("enabled", false) }

    private fun batchFile(id: Long): File {
        require(id > 0)
        return File(dir, "$id.json")
    }

    private fun files(): List<File> {
        val cutoff = clock() - RETENTION
        return dir.listFiles().orEmpty()
            .filter { it.extension == "json" && (it.nameWithoutExtension.toLongOrNull() ?: 0) > 0 }
            .filter { it.lastModified() >= cutoff || !it.delete() }
            .sortedBy { it.lastModified() }
    }

    private fun save(file: File, text: String) {
        check(dir.isDirectory || dir.mkdirs())
        val pending = File(dir, "writing")
        try {
            FileOutputStream(pending).use {
                it.write(text.toByteArray())
                it.fd.sync()
            }
            check(pending.renameTo(file))
        } finally {
            pending.delete()
        }
    }

    companion object {
        private const val RETENTION = 7 * 24 * 60 * 60 * 1000L
        private const val MAX_SIZE = 24 * 1024 * 1024L
        private const val MAX_FILES = 2048

        val instance by lazy {
            QualitySpool(
                File(GlobalState.application.noBackupFilesDir, "quality-spool"),
                object : QualitySource {
                    override fun configure(params: JsonObject) = Core.configureQuality(params)
                    override fun take() = Core.takeQuality()
                    override fun ack(id: Long) = Core.ackQuality(id)
                },
            )
        }
    }
}
