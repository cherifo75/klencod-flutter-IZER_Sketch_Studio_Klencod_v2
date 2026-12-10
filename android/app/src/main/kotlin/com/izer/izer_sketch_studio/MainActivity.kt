package com.izer.izer_sketch_studio

import android.content.ContentValues
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.izer.sketch/gallery"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "savePngToGallery" -> {
                        val filePath = call.argument<String>("filePath")
                        val displayName = call.argument<String>("displayName") ?: "izer_sketch.png"
                        if (filePath.isNullOrBlank()) {
                            result.error("INVALID_PATH", "مسار الصورة غير صالح.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val savedUri = saveImageToPictures(File(filePath), displayName)
                            result.success(savedUri)
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message ?: "تعذر حفظ الصورة في المعرض.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveImageToPictures(sourceFile: File, displayName: String): String? {
        if (!sourceFile.exists()) {
            throw IllegalArgumentException("ملف الصورة غير موجود.")
        }
        val resolver = applicationContext.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, displayName)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/IZER Sketch Studio")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }

        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
            ?: throw IllegalStateException("تعذر إنشاء سجل الصورة في المعرض.")

        resolver.openOutputStream(uri)?.use { out ->
            sourceFile.inputStream().use { input ->
                input.copyTo(out)
            }
        } ?: throw IllegalStateException("تعذر فتح مجرى الكتابة للمعرض.")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val doneValues = ContentValues().apply {
                put(MediaStore.Images.Media.IS_PENDING, 0)
            }
            resolver.update(uri, doneValues, null, null)
        }
        return uri.toString()
    }
}
