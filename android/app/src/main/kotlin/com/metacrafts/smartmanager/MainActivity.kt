package com.metacrafts.smartmanager

import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.metacrafts.smartmanager/email")
            .setMethodCallHandler { call, result ->
                if (call.method != "compose") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val recipient = call.argument<String>("recipient") ?: ""
                    val subject = call.argument<String>("subject") ?: ""
                    val message = call.argument<String>("message") ?: ""
                    val file = File(call.argument<String>("filePath") ?: "")
                    val fileName = call.argument<String>("fileName") ?: file.name
                    if (!file.exists()) throw IllegalArgumentException("Report PDF was not created")
                    val attachment: Uri = FileProvider.getUriForFile(
                        this, "${applicationContext.packageName}.fileprovider", file
                    )
                    val intent = Intent(Intent.ACTION_SEND).apply {
                        type = "application/pdf"
                        putExtra(Intent.EXTRA_EMAIL, arrayOf(recipient))
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                        putExtra(Intent.EXTRA_TEXT, message)
                        putExtra(Intent.EXTRA_STREAM, attachment)
                        clipData = android.content.ClipData.newUri(contentResolver, fileName, attachment)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    val gmail = packageManager.getLaunchIntentForPackage("com.google.android.gm")
                    if (gmail != null) {
                        intent.setPackage("com.google.android.gm")
                        startActivity(intent)
                    } else {
                        startActivity(Intent.createChooser(intent, "Send report by email"))
                    }
                    result.success(null)
                } catch (error: Exception) {
                    result.error("email-compose-failed", error.message, null)
                }
            }
    }
}
