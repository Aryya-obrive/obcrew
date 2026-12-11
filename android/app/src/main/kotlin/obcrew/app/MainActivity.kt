package obcrew.app

import android.content.ContentValues
import android.content.Intent
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private var activeRingtone: Ringtone? = null
    private val alertHandler = Handler(Looper.getMainLooper())
    private val autoStopRunnable = Runnable { stopAlertSound() }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "obcrew.app/job_alert"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "playJobAlert" -> {
                    playAlertSound()
                    result.success(true)
                }
                "stopJobAlert" -> {
                    stopAlertSound()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "obcrew.app/receipt"
        ).setMethodCallHandler { call, result ->
            @Suppress("UNCHECKED_CAST")
            val args = call.arguments as? Map<String, Any?> ?: emptyMap()
            when (call.method) {
                "downloadReceiptPdf" -> {
                    try {
                        val savedPath = saveReceiptPdfToDownloads(args)
                        result.success(savedPath)
                    } catch (e: Exception) {
                        result.error("RECEIPT_SAVE_ERROR", e.message, null)
                    }
                }
                "shareReceiptPdf" -> {
                    try {
                        shareReceiptPdfFile(args)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("RECEIPT_SHARE_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun buildReceiptPdfBytes(data: Map<String, Any?>): ByteArray {
        val doc = PdfDocument()
        val pageInfo = PdfDocument.PageInfo.Builder(595, 842, 1).create()
        val page = doc.startPage(pageInfo)
        val canvas = page.canvas

        val brandColor = Color.rgb(26, 129, 127)
        val darkText = Color.rgb(31, 41, 55)
        val mutedText = Color.rgb(100, 116, 139)
        val dividerColor = Color.rgb(226, 232, 240)

        val headerBg = Paint().apply { color = brandColor }
        canvas.drawRect(0f, 0f, 595f, 110f, headerBg)

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = 22f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val subHeaderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(220, 255, 255, 255)
            textSize = 12f
        }
        canvas.drawText("OBCREW", 40f, 48f, titlePaint)
        val docTitle = (data["title"]?.toString() ?: "PARTNER TRIP RECEIPT")
        canvas.drawText(docTitle, 40f, 74f, subHeaderPaint)
        val referenceId = data["referenceId"]?.toString() ?: ""
        if (referenceId.isNotEmpty()) {
            canvas.drawText("Ref: $referenceId", 40f, 94f, subHeaderPaint)
        }

        val sectionPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = brandColor
            textSize = 13f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = mutedText
            textSize = 12f
        }
        val valuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = darkText
            textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val linePaint = Paint().apply {
            color = dividerColor
            strokeWidth = 1f
        }

        var y = 150f

        fun drawRow(label: String, value: String) {
            if (value.isBlank() || y > 780f) return
            canvas.drawText(label, 40f, y, labelPaint)
            val maxChars = 48
            val lines = if (value.length > maxChars) {
                value.chunked(maxChars)
            } else {
                listOf(value)
            }
            for ((idx, line) in lines.withIndex()) {
                val textWidth = valuePaint.measureText(line)
                canvas.drawText(line, 555f - textWidth, y + (idx * 16f), valuePaint)
            }
            y += 22f + ((lines.size - 1) * 16f)
            canvas.drawLine(40f, y - 8f, 555f, y - 8f, linePaint)
            y += 10f
        }

        @Suppress("UNCHECKED_CAST")
        val rows = data["rows"] as? List<Map<String, Any?>> ?: emptyList()
        canvas.drawText("SUMMARY & BREAKDOWN", 40f, y, sectionPaint)
        y += 24f

        for (row in rows) {
            val label = row["label"]?.toString() ?: ""
            val value = row["value"]?.toString() ?: ""
            drawRow(label, value)
        }

        val totalLabel = data["totalLabel"]?.toString() ?: "Total"
        val totalValue = data["totalValue"]?.toString() ?: ""
        if (totalValue.isNotEmpty()) {
            y += 8f
            val totalLabelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = darkText
                textSize = 15f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            }
            val totalValuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = brandColor
                textSize = 18f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            }
            canvas.drawText(totalLabel, 40f, y, totalLabelPaint)
            val w = totalValuePaint.measureText(totalValue)
            canvas.drawText(totalValue, 555f - w, y, totalValuePaint)
        }

        val footerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = mutedText
            textSize = 10f
        }
        canvas.drawText(
            "Generated by OBCREW Partner App • Obrive Industries",
            40f,
            810f,
            footerPaint
        )

        doc.finishPage(page)
        val out = ByteArrayOutputStream()
        doc.writeTo(out)
        doc.close()
        return out.toByteArray()
    }

    private fun sanitizeFileName(raw: String): String {
        val cleaned = raw.replace(Regex("[^A-Za-z0-9_-]"), "_")
        return if (cleaned.isNotEmpty()) cleaned else "receipt"
    }

    private fun saveReceiptPdfToDownloads(data: Map<String, Any?>): String {
        val bytes = buildReceiptPdfBytes(data)
        val refId = sanitizeFileName(data["referenceId"]?.toString() ?: "receipt")
        val fileName = "OBCREW_Receipt_${refId}_${System.currentTimeMillis()}.pdf"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = applicationContext.contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create Downloads entry.")
            resolver.openOutputStream(uri)?.use { it.write(bytes) }
                ?: throw IllegalStateException("Could not open Downloads output stream.")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return "Downloads/$fileName"
        } else {
            @Suppress("DEPRECATION")
            val dir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, fileName)
            FileOutputStream(file).use { it.write(bytes) }
            return file.absolutePath
        }
    }

    private fun shareReceiptPdfFile(data: Map<String, Any?>) {
        val bytes = buildReceiptPdfBytes(data)
        val refId = sanitizeFileName(data["referenceId"]?.toString() ?: "receipt")
        val cacheDir = File(applicationContext.cacheDir, "receipts")
        if (!cacheDir.exists()) cacheDir.mkdirs()
        val file = File(cacheDir, "OBCREW_Receipt_$refId.pdf")
        FileOutputStream(file).use { it.write(bytes) }

        val uri = FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.fileprovider",
            file
        )
        val summaryText = data["shareText"]?.toString() ?: "OBCREW Receipt ($refId)"
        val shareIntent = Intent(Intent.ACTION_SEND).apply {
            type = "application/pdf"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, "OBCREW Receipt - $refId")
            putExtra(Intent.EXTRA_TEXT, summaryText)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(shareIntent, "Share Receipt via"))
    }

    private fun playAlertSound() {
        try {
            stopAlertSound()
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            if (uri != null) {
                val ringtone = RingtoneManager.getRingtone(applicationContext, uri)
                if (ringtone != null) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        ringtone.audioAttributes = AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        ringtone.isLooping = true
                    }
                    activeRingtone = ringtone
                    ringtone.play()
                    alertHandler.postDelayed(autoStopRunnable, 15000L)
                }
            }
        } catch (_: Exception) {}
    }

    private fun stopAlertSound() {
        try {
            alertHandler.removeCallbacks(autoStopRunnable)
            if (activeRingtone?.isPlaying == true) {
                activeRingtone?.stop()
            }
            activeRingtone = null
        } catch (_: Exception) {}
    }
}
