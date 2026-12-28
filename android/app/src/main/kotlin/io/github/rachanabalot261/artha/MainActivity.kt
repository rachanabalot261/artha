package io.github.rachanabalot261.artha

import android.os.Build
import android.os.Bundle
import android.provider.Telephony.Sms
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

// The fingerprint prompt (local_auth) needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // No picture of the amounts in the list of recent apps (Android 13 and newer).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "artha/sms")
            .setMethodCallHandler { call, result ->
                if (call.method == "readInbox") {
                    val since = call.argument<Number>("since")?.toLong() ?: 0L
                    readInboxInBackground(since, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    // A full inbox takes a moment to read, so this must not block the screen.
    private fun readInboxInBackground(since: Long, result: MethodChannel.Result) {
        thread {
            try {
                val messages = readInbox(since)
                runOnUiThread { result.success(messages) }
            } catch (e: SecurityException) {
                runOnUiThread { result.error("no_permission", "Android did not allow reading SMS", null) }
            } catch (e: Exception) {
                runOnUiThread { result.error("read_failed", e.message, null) }
            }
        }
    }

    private fun readInbox(since: Long): List<Map<String, Any>> {
        val messages = mutableListOf<Map<String, Any>>()
        contentResolver.query(
            Sms.Inbox.CONTENT_URI,
            arrayOf(Sms.ADDRESS, Sms.BODY, Sms.DATE),
            "${Sms.DATE} >= ?",
            arrayOf(since.toString()),
            "${Sms.DATE} ASC",
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val sender = cursor.getString(0) ?: continue
                val body = cursor.getString(1) ?: continue
                // Banks write under a name such as "VM-HDFCBK-S". A message from a
                // phone number is private and is not passed on to the app.
                if (sender.none { it.isLetter() }) continue
                messages += mapOf("sender" to sender, "body" to body, "date" to cursor.getLong(2))
            }
        }
        return messages
    }
}
