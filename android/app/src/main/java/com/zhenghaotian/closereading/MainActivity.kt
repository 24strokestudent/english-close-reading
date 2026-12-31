package com.zhenghaotian.closereading

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.material3.MaterialTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        NativeBridge.init(filesDir.absolutePath)
        val store = SettingsStore(this)
        setContent {
            MaterialTheme(colorScheme = CloseReadingColorScheme) {
                CloseReadingApp(store)
            }
        }
    }
}
