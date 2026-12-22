package cn.wesurvey.sdk.sample

import android.os.Bundle
import android.widget.Button
import android.widget.CheckBox
import android.widget.EditText
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import cn.wesurvey.sdk.WeSurvey
import cn.wesurvey.sdk.WeSurveyConfiguration
import cn.wesurvey.sdk.WeSurveyException
import cn.wesurvey.sdk.WeSurveyPresentationMode
import cn.wesurvey.sdk.WeSurveySession

class MainActivity : AppCompatActivity() {
    private var session: WeSurveySession? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        val urlField = findViewById<EditText>(R.id.url_field)
        val fullScreen = findViewById<CheckBox>(R.id.full_screen)
        val logView = findViewById<TextView>(R.id.event_log)

        findViewById<Button>(R.id.present).setOnClickListener {
            val configuration = WeSurveyConfiguration(
                presentationMode = if (fullScreen.isChecked) {
                    WeSurveyPresentationMode.FullScreen
                } else {
                    WeSurveyPresentationMode.HalfSheet
                },
            )
            try {
                session = WeSurvey.present(this, urlField.text.toString(), configuration) { event ->
                    logView.append("${event.type} ${event.payload}\n")
                }
            } catch (error: WeSurveyException) {
                logView.append("${error.code}\n")
            }
        }
        findViewById<Button>(R.id.dismiss).setOnClickListener { session?.dismiss() }
    }
}
