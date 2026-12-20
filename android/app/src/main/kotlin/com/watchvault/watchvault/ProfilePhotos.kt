package com.watchvault.watchvault

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.media.ExifInterface
import android.graphics.Matrix
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.AtomicFile
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import kotlin.math.max

internal class ProfilePhotos(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "watchvault/profile_photo")
    private val executor = Executors.newSingleThreadExecutor()
    private var pendingPick: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> pick(result)
                "read", "save", "remove" -> {
                    val uid = call.argument<String>("uid")
                    if (uid.isNullOrBlank() || uid.length > 128) {
                        result.error("invalid_account", "Profile photo needs an account.", null)
                    } else {
                        runIo(result) {
                            val photo = photoFile(uid)
                            when (call.method) {
                                "read" -> if (photo.baseFile.exists()) {
                                    photo.openRead().use { input ->
                                        input.readNBytesCompat(maxSavedBytes + 1)
                                            .takeIf { it.size <= maxSavedBytes }
                                    }
                                } else null
                                "save" -> {
                                    save(photo, requireNotNull(call.argument<ByteArray>("bytes")))
                                    null
                                }
                                else -> {
                                    photo.delete()
                                    check(!photo.baseFile.exists())
                                    null
                                }
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A photo picker is already open.", null)
            return
        }
        pendingPick = result
        val document = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .putExtra(Intent.EXTRA_LOCAL_ONLY, true)
            .setType("image/*")
        try {
            if (Build.VERSION.SDK_INT >= 33) {
                try {
                    activity.startActivityForResult(Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*"), requestCode)
                    return
                } catch (_: ActivityNotFoundException) {
                    // A document picker also works on devices without a gallery picker.
                }
            }
            activity.startActivityForResult(document, requestCode)
        } catch (_: ActivityNotFoundException) {
            pendingPick = null
            result.error("unavailable", "No photo picker is available.", null)
        }
    }

    fun onActivityResult(code: Int, status: Int, data: Intent?) {
        if (code != requestCode) return
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (status != Activity.RESULT_OK || uri?.scheme != "content") {
            result.success(null)
        } else {
            runIo(result) {
                val image = readSelection(uri)
                try {
                    encode(image, 94)
                } finally {
                    image.recycle()
                }
            }
        }
    }

    private fun readSelection(uri: Uri): Bitmap {
        val resolver = activity.contentResolver
        if (Build.VERSION.SDK_INT >= 28) {
            return ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver, uri)) { decoder, info, _ ->
                val width = info.size.width
                val height = info.size.height
                require(width > 0 && height > 0)
                val scale = max(width, height).toDouble() / previewEdge
                if (scale > 1) decoder.setTargetSize(max(1, (width / scale).toInt()), max(1, (height / scale).toInt()))
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        }
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(uri).use { BitmapFactory.decodeStream(it, null, options) }
        require(options.outWidth > 0 && options.outHeight > 0)
        options.inSampleSize = 1
        while (max(options.outWidth, options.outHeight) / options.inSampleSize > previewEdge) {
            options.inSampleSize *= 2
        }
        options.inJustDecodeBounds = false
        val bitmap = requireNotNull(resolver.openInputStream(uri).use { BitmapFactory.decodeStream(it, null, options) })
        val orientation = try {
            resolver.openInputStream(uri)?.use {
                ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
            }
        } catch (_: java.io.IOException) {
            null
        }
        val transform = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> transform.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> transform.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> transform.setScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { transform.setRotate(90f); transform.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_90 -> transform.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> { transform.setRotate(-90f); transform.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_270 -> transform.setRotate(-90f)
        }
        if (transform.isIdentity) return bitmap
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, transform, true).also {
            if (it !== bitmap) bitmap.recycle()
        }
    }

    private fun photoFile(uid: String): AtomicFile {
        val key = MessageDigest.getInstance("SHA-256").digest(uid.toByteArray())
            .joinToString("") { "%02x".format(it) }
        val directory = File(activity.noBackupFilesDir, "profile_photos")
        check(directory.isDirectory || directory.mkdirs())
        return AtomicFile(File(directory, "$key.jpg"))
    }

    private fun save(file: AtomicFile, bytes: ByteArray) {
        require(bytes.size <= 768 * 1024)
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        require(options.outWidth in 1..384 && options.outWidth == options.outHeight)
        val image = requireNotNull(BitmapFactory.decodeByteArray(bytes, 0, bytes.size))
        val compressed = try {
            encode(image, 90)
        } finally {
            image.recycle()
        }
        require(compressed.size <= maxSavedBytes)
        val output = file.startWrite()
        try {
            output.write(compressed)
            file.finishWrite(output)
        } catch (error: Exception) {
            file.failWrite(output)
            throw error
        }
    }

    private fun encode(bitmap: Bitmap, quality: Int): ByteArray =
        ByteArrayOutputStream().use {
            check(bitmap.compress(Bitmap.CompressFormat.JPEG, quality, it))
            it.toByteArray()
        }

    private fun java.io.InputStream.readNBytesCompat(limit: Int): ByteArray {
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        while (output.size() < limit) {
            val count = read(buffer, 0, minOf(buffer.size, limit - output.size()))
            if (count < 0) break
            output.write(buffer, 0, count)
        }
        return output.toByteArray()
    }

    private fun runIo(result: MethodChannel.Result, action: () -> Any?) {
        executor.execute {
            try {
                val value = action()
                activity.runOnUiThread { result.success(value) }
            } catch (_: Exception) {
                activity.runOnUiThread { result.error("photo_failed", "The photo could not be processed.", null) }
            }
        }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        pendingPick?.success(null)
        pendingPick = null
        executor.shutdown()
    }

    private companion object {
        const val requestCode = 4215
        const val previewEdge = 1280
        const val maxSavedBytes = 256 * 1024
    }
}
