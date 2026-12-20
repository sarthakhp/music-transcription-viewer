package com.sarthak.musictranscriber.music_transcriber

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.net.HttpURLConnection
import java.net.URL
import org.schabi.newpipe.extractor.NewPipe
import org.schabi.newpipe.extractor.downloader.Downloader
import org.schabi.newpipe.extractor.downloader.Request
import org.schabi.newpipe.extractor.downloader.Response
import org.schabi.newpipe.extractor.exceptions.ReCaptchaException
import org.schabi.newpipe.extractor.stream.StreamInfo

/** Second YouTube extractor (NewPipe), used when youtube_explode fails. */
object NewPipeChannel {
    private const val UA =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:128.0) Gecko/20100101 Firefox/128.0"

    private object Http : Downloader() {
        override fun execute(request: Request): Response {
            val conn = URL(request.url()).openConnection() as HttpURLConnection
            conn.requestMethod = request.httpMethod()
            conn.connectTimeout = 15000
            conn.readTimeout = 15000
            conn.setRequestProperty("User-Agent", UA)
            request.headers().forEach { (k, values) ->
                conn.setRequestProperty(k, values.joinToString(", "))
            }
            request.dataToSend()?.let {
                conn.doOutput = true
                conn.outputStream.use { out -> out.write(it) }
            }
            val code = conn.responseCode
            if (code == 429) throw ReCaptchaException("rate limited", request.url())
            val stream = if (code >= 400) conn.errorStream else conn.inputStream
            val body = stream?.bufferedReader()?.use { it.readText() } ?: ""
            return Response(code, conn.responseMessage ?: "", conn.headerFields.filterKeys { it != null }, body, conn.url.toString())
        }
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "music_transcriber/newpipe").setMethodCallHandler { call, result ->
            if (call.method != "resolve") return@setMethodCallHandler result.notImplemented()
            val url = call.argument<String>("url") ?: return@setMethodCallHandler result.error("args", "no url", null)
            Thread {
                val main = Handler(Looper.getMainLooper())
                try {
                    if (NewPipe.getDownloader() == null) NewPipe.init(Http)
                    val info = StreamInfo.getInfo(url)
                    val best = info.audioStreams.filter { it.content.isNotEmpty() && it.isUrl }
                        .maxByOrNull { it.averageBitrate }
                        ?: throw IllegalStateException("no audio stream")
                    val map = mapOf(
                        "url" to best.content,
                        "title" to info.name,
                        "author" to info.uploaderName,
                        "duration" to info.duration,
                        "thumbnail" to info.thumbnails.maxByOrNull { it.height }?.url,
                    )
                    main.post { result.success(map) }
                } catch (e: Throwable) {
                    main.post { result.error("newpipe", e.message ?: e.javaClass.simpleName, null) }
                }
            }.start()
        }
    }
}
