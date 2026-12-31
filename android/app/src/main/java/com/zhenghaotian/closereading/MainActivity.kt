package com.zhenghaotian.closereading

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        NativeBridge.init(filesDir.absolutePath)
        val store = SettingsStore(this)
        setContent {
            MaterialTheme(
                colorScheme = lightColorScheme(
                    primary = Color(0xFF1D4A3C),
                    onPrimary = Color(0xFFF6F1E7),
                    background = Color(0xFFE7E0D4),
                    surface = Color(0xFFFBF7F0),
                    onBackground = Color(0xFF1D1A16),
                    onSurface = Color(0xFF1D1A16),
                )
            ) {
                CloseReadingApp(store)
            }
        }
    }
}
