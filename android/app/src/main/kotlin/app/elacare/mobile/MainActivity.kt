package app.elacare.mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity

// FragmentActivity: needed by local_auth for the fingerprint / screen-lock prompt.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    /**
     * Push channels used by the send-push function:
     * "elacare_alerts" pops up on top of the screen with sound (new lots,
     * quotes, support, price and weather warnings); "elacare_general" rings
     * and shows in the notification shade.
     */
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val audio = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        fun channel(id: String, name: String, importance: Int) =
            NotificationChannel(id, name, importance).apply {
                enableVibration(true)
                setSound(sound, audio)
            }
        manager.createNotificationChannel(
            channel("elacare_alerts", "Important alerts", NotificationManager.IMPORTANCE_HIGH)
        )
        manager.createNotificationChannel(
            channel("elacare_general", "Other notifications", NotificationManager.IMPORTANCE_DEFAULT)
        )
    }
}
