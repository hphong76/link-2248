#!/data/data/com.termux/files/usr/bin/bash
set -e
cd ~/link2248

mkdir -p .github/workflows
mkdir -p app/src/main/java/com/thp/link2248
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/values

# 1. GitHub Actions workflow tự build và xuất file Link2248-v1.0.apk
cat << 'EOF' > .github/workflows/build.yml
name: Build Link2248 v1.0 APK

on:
  push:
    branches: [ "main", "master" ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v5
        with:
          java-version: '17'
          distribution: 'temurin'

      - name: Setup Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.7'

      - name: Build Debug APK
        run: gradle assembleDebug --no-daemon

      - name: Rename APK with version
        run: cp app/build/outputs/apk/debug/app-debug.apk app/build/outputs/apk/debug/Link2248-v1.0.apk

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: Link2248-v1.0-APK
          path: app/build/outputs/apk/debug/Link2248-v1.0.apk
EOF

# 2. Cấu hình Gradle dự án
cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
EOF

cat << 'EOF' > settings.gradle.kts
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "Link2248"
include(":app")
EOF

cat << 'EOF' > build.gradle.kts
plugins {
    id("com.android.application") version "8.5.2" apply false
    id("org.jetbrains.kotlin.android") version "1.9.24" apply false
}
EOF

cat << 'EOF' > app/build.gradle.kts
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.thp.link2248"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.thp.link2248"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
}
EOF

# 3. Manifest, Icon & Strings
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.VIBRATE" />

    <application
        android:allowBackup="true"
        android:icon="@drawable/ic_launcher"
        android:label="@string/app_name"
        android:theme="@android:style/Theme.DeviceDefault.NoActionBar">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="portrait">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

cat << 'EOF' > app/src/main/res/values/strings.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Link 2248</string>
</resources>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_launcher.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:fillColor="#0D0F18" android:pathData="M0,0h108v108h-108z"/>
    <path android:fillColor="#9B72CF" android:pathData="M18,18h32a6,6 0 0,1 6,6v32a6,6 0 0,1 -6,6h-32a6,6 0 0,1 -6,-6v-32a6,6 0 0,1 6,-6z"/>
    <path android:fillColor="#84B6E8" android:pathData="M58,18h32a6,6 0 0,1 6,6v32a6,6 0 0,1 -6,6h-32a6,6 0 0,1 -6,-6v-32a6,6 0 0,1 6,-6z"/>
    <path android:fillColor="#E8BE4A" android:pathData="M18,58h32a6,6 0 0,1 6,6v32a6,6 0 0,1 -6,6h-32a6,6 0 0,1 -6,-6v-32a6,6 0 0,1 6,-6z"/>
    <path android:fillColor="#CE6A85" android:pathData="M58,58h32a6,6 0 0,1 6,6v32a6,6 0 0,1 -6,6h-32a6,6 0 0,1 -6,-6v-32a6,6 0 0,1 6,-6z"/>
</vector>
EOF

# 4. SoundEngine.kt — Tạo âm thanh nối số tăng dần nốt nhạc + âm gộp khối không cần file mp3
cat << 'EOF' > app/src/main/java/com/thp/link2248/SoundEngine.kt
package com.thp.link2248

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

class SoundEngine {
    private val exec = Executors.newSingleThreadExecutor()
    private val sampleRate = 22050
    private val scaleHz = doubleArrayOf(
        523.25, 587.33, 659.25, 783.99, 880.00,
        1046.50, 1174.66, 1318.51, 1567.98, 1760.00
    )

    @Volatile
    var enabled: Boolean = true

    fun playLinkStep(stepIndex: Int) {
        if (!enabled) return
        val freq = scaleHz[stepIndex.coerceIn(0, scaleHz.lastIndex)]
        playTone(freq, 58, 0.28)
    }

    fun playMerge(chainLen: Int) {
        if (!enabled) return
        val base = scaleHz[(chainLen - 1).coerceIn(0, scaleHz.lastIndex - 2)]
        playChord(base, base * 1.25, 130, 0.32)
    }

    fun playMagic() {
        if (!enabled) return
        playChord(659.25, 987.77, 190, 0.36)
    }

    fun playError() {
        if (!enabled) return
        playTone(210.0, 90, 0.25)
    }

    private fun playTone(freqHz: Double, durationMs: Int, volume: Double) {
        exec.execute {
            try {
                val count = (sampleRate * durationMs) / 1000
                val pcm = ShortArray(count)
                for (i in 0 until count) {
                    val t = i.toDouble() / sampleRate
                    val env = exp(-t * 28.0) * (1.0 - exp(-t * 420.0))
                    val s = sin(2.0 * PI * freqHz * t) * env * volume
                    pcm[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
                writePcm(pcm)
            } catch (_: Exception) {
            }
        }
    }

    private fun playChord(f1: Double, f2: Double, durationMs: Int, volume: Double) {
        exec.execute {
            try {
                val count = (sampleRate * durationMs) / 1000
                val pcm = ShortArray(count)
                for (i in 0 until count) {
                    val t = i.toDouble() / sampleRate
                    val env = exp(-t * 16.0) * (1.0 - exp(-t * 360.0))
                    val s = (sin(2.0 * PI * f1 * t) * 0.6 + sin(2.0 * PI * f2 * t) * 0.4) * env * volume
                    pcm[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
                writePcm(pcm)
            } catch (_: Exception) {
            }
        }
    }

    private fun writePcm(pcm: ShortArray) {
        val bufBytes = pcm.size * 2
        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(bufBytes.coerceAtLeast(2048))
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()
        track.write(pcm, 0, pcm.size)
        track.play()
        Thread.sleep((pcm.size * 1000L) / sampleRate + 20L)
        track.stop()
        track.release()
    }

    fun release() {
        try { exec.shutdownNow() } catch (_: Exception) {}
    }
}
EOF

# 5. GameStorage.kt — Lưu toàn bộ bàn cờ, điểm, kim cương, theme, thanh kỳ lân
cat << 'EOF' > app/src/main/java/com/thp/link2248/GameStorage.kt
package com.thp.link2248

import android.content.Context

class GameStorage(context: Context) {
    private val prefs = context.getSharedPreferences("link2248_save", Context.MODE_PRIVATE)

    var score: Long
        get() = prefs.getLong("score", 0L)
        set(v) { prefs.edit().putLong("score", v).apply() }

    var bestScore: Long
        get() = prefs.getLong("best_score", 0L)
        set(v) { prefs.edit().putLong("best_score", v).apply() }

    var diamonds: Int
        get() = prefs.getInt("diamonds", 200)
        set(v) { prefs.edit().putInt("diamonds", v.coerceAtLeast(0)).apply() }

    var unicornCharge: Int
        get() = prefs.getInt("unicorn_charge", 0)
        set(v) { prefs.edit().putInt("unicorn_charge", v.coerceIn(0, 100)).apply() }

    var minExp: Int
        get() = prefs.getInt("min_exp", 1)
        set(v) { prefs.edit().putInt("min_exp", v.coerceAtLeast(1)).apply() }

    var themeIndex: Int
        get() = prefs.getInt("theme_index", 0)
        set(v) { prefs.edit().putInt("theme_index", v).apply() }

    var soundOn: Boolean
        get() = prefs.getBoolean("sound_on", true)
        set(v) { prefs.edit().putBoolean("sound_on", v).apply() }

    var vibrateOn: Boolean
        get() = prefs.getBoolean("vibrate_on", true)
        set(v) { prefs.edit().putBoolean("vibrate_on", v).apply() }

    fun getUnlockedThemes(): MutableSet<Int> {
        val raw = prefs.getString("unlocked_themes", "0") ?: "0"
        return raw.split(",").mapNotNull { it.toIntOrNull() }.toMutableSet().apply { add(0) }
    }

    fun unlockTheme(idx: Int) {
        val s = getUnlockedThemes()
        s.add(idx)
        prefs.edit().putString("unlocked_themes", s.joinToString(",")).apply()
    }

    fun saveBoard(board: Array<LongArray>, diamondRow: Int, diamondCol: Int) {
        val sb = StringBuilder()
        for (r in board.indices) {
            for (c in board[r].indices) {
                if (sb.isNotEmpty()) sb.append(',')
                sb.append(board[r][c])
            }
        }
        prefs.edit()
            .putString("board_csv", sb.toString())
            .putInt("diamond_r", diamondRow)
            .putInt("diamond_c", diamondCol)
            .apply()
    }

    fun loadBoard(rows: Int, cols: Int): Triple<Array<LongArray>, Int, Int>? {
        val csv = prefs.getString("board_csv", null) ?: return null
        val parts = csv.split(",")
        if (parts.size != rows * cols) return null
        val arr = Array(rows) { LongArray(cols) }
        var idx = 0
        for (r in 0 until rows) {
            for (c in 0 until cols) {
                val v = parts[idx++].toLongOrNull() ?: return null
                if (v < 2L) return null
                arr[r][c] = v
            }
        }
        val dr = prefs.getInt("diamond_r", -1)
        val dc = prefs.getInt("diamond_c", -1)
        return Triple(arr, dr, dc)
    }

    fun clearBoard() {
        prefs.edit().remove("board_csv").apply()
    }
}
EOF

# 6. GameView.kt — Toàn bộ lõi game 2248 (5x8), giao diện giống ảnh mẫu, animation mượt + 6 nút công cụ
cat << 'EOF' > app/src/main/java/com/thp/link2248/GameView.kt
package com.thp.link2248

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.view.MotionEvent
import android.view.View
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

data class Particle(
    var x: Float,
    var y: Float,
    var vx: Float,
    var vy: Float,
    var radius: Float,
    var color: Int,
    var alpha: Float = 1f
)

data class FloatingText(
    var x: Float,
    var y: Float,
    val text: String,
    val color: Int,
    var alpha: Float = 1f,
    var size: Float = 44f
)

data class FlyingTile(
    var x: Float,
    var y: Float,
    val tx: Float,
    val ty: Float,
    val value: Long,
    var progress: Float = 0f
)

class GameView(
    context: Context,
    private val storage: GameStorage,
    private val sound: SoundEngine
) : View(context) {

    companion object {
        const val COLS = 5
        const val ROWS = 8
        const val MODE_NORMAL = 0
        const val MODE_HAMMER = 1
        const val MODE_SWAP = 2
        const val COST_HAMMER = 100
        const val COST_SWAP = 100
        const val REWARD_COOLDOWN_MS = 12_000L
    }

    var onOpenShop: (() -> Unit)? = null
    var onOpenPause: (() -> Unit)? = null

    private val board = Array(ROWS) { LongArray(COLS) }
    private val offsetY = Array(ROWS) { FloatArray(COLS) }
    private val scaleAnim = Array(ROWS) { FloatArray(COLS) { 1f } }

    private var diamondRow = -1
    private var diamondCol = -1

    private var score = 0L
    private var bestScore = 0L
    private var diamonds = 200
    private var unicornCharge = 0
    private var minExp = 1
    private var activeMode = MODE_NORMAL
    private var swapFirst: Pair<Int, Int>? = null
    private var isGameOver = false
    private var rewardReadyAt = 0L

    private val chain = ArrayList<Pair<Int, Int>>(32)
    private var dragging = false
    private var fingerX = 0f
    private var fingerY = 0f

    private val particles = ArrayList<Particle>(64)
    private val floatTexts = ArrayList<FloatingText>(16)
    private val flyingTiles = ArrayList<FlyingTile>(24)

    private var lastFrameMs = 0L
    private var pulseTime = 0f

    // Layout rects
    private var gridLeft = 0f
    private var gridTop = 0f
    private var cellSize = 100f
    private var cellGap = 12f

    private val topDiamondRect = RectF()
    private val topBestRect = RectF()
    private val btnRewardRect = RectF()
    private val btnHammerRect = RectF()
    private val btnSwapRect = RectF()
    private val btnShopRect = RectF()
    private val btnPauseRect = RectF()
    private val btnUnicornRect = RectF()
    private val gameOverRestartRect = RectF()
    private val gameOverRescueRect = RectF()

    // Paints
    private val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val tilePaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val shadowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(65, 0, 0, 0)
    }
    private val tileBorderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 6f
    }
    private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = Typeface.DEFAULT_BOLD
        textAlign = Paint.Align.CENTER
        color = Color.WHITE
    }
    private val pillBgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.rgb(18, 20, 28)
    }
    private val pillStrokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 3f
        color = Color.rgb(185, 195, 215)
    }
    private val linePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    private val iconPaint = Paint(Paint.ANTI_ALIAS_FLAG)

    // 4 bộ nền màu có thể mở khóa trong Shop
    private val themeBgColors = intArrayOf(
        Color.rgb(0, 0, 0),       // 0: Đen Cổ Điển (giống ảnh)
        Color.rgb(12, 10, 28),    // 1: Neon Đêm
        Color.rgb(7, 24, 38),     // 2: Đại Dương
        Color.rgb(28, 12, 24)     // 3: Hoàng Hôn
    )

    init {
        sound.enabled = storage.soundOn
        loadOrStartGame()
    }

    private fun loadOrStartGame() {
        score = storage.score
        bestScore = storage.bestScore
        diamonds = storage.diamonds
        unicornCharge = storage.unicornCharge
        minExp = storage.minExp

        val saved = storage.loadBoard(ROWS, COLS)
        if (saved != null) {
            val (arr, dr, dc) = saved
            for (r in 0 until ROWS) {
                for (c in 0 until COLS) {
                    board[r][c] = arr[r][c]
                    offsetY[r][c] = 0f
                    scaleAnim[r][c] = 1f
                }
            }
            diamondRow = dr
            diamondCol = dc
            if (diamondRow !in 0 until ROWS || diamondCol !in 0 until COLS) spawnDiamondMarker()
            isGameOver = !hasAnyValidMove()
        } else {
            resetGame(keepDiamonds = true)
        }
    }

    fun resetGame(keepDiamonds: Boolean = true) {
        score = 0L
        minExp = 1
        unicornCharge = 0
        activeMode = MODE_NORMAL
        swapFirst = null
        isGameOver = false
        chain.clear()
        dragging = false
        if (!keepDiamonds) diamonds = 200

        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                board[r][c] = randomSpawnValue()
                offsetY[r][c] = -(ROWS - r) * 90f
                scaleAnim[r][c] = 1f
            }
        }
        // Đảm bảo chắc chắn có nước đi ngay đầu ván
        if (!hasAnyValidMove()) {
            board[3][2] = board[3][1]
        }
        spawnDiamondMarker()
        persistAll()
        invalidate()
    }

    fun getDiamonds(): Int = diamonds

    fun spendDiamonds(amount: Int): Boolean {
        if (diamonds < amount) return false
        diamonds -= amount
        storage.diamonds = diamonds
        invalidate()
        return true
    }

    fun applyTheme(index: Int) {
        storage.themeIndex = index.coerceIn(0, themeBgColors.lastIndex)
        invalidate()
    }

    fun triggerClearMinBooster(): Boolean {
        var minVal = Long.MAX_VALUE
        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                if (board[r][c] < minVal) minVal = board[r][c]
            }
        }
        if (minVal == Long.MAX_VALUE) return false
        var removed = 0
        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                if (board[r][c] == minVal) {
                    spawnBurst(cellCenterX(c), cellCenterY(r), tileColorFor(minVal), 10)
                    board[r][c] = 0L
                    removed++
                }
            }
        }
        if (removed > 0) {
            collapseAndRefill()
            addFloatingText(width / 2f, gridTop + cellSize * 2f, "✨ Xóa $removed ô ${formatNumber(minVal)}!", Color.rgb(110, 245, 255), 48f)
            sound.playMagic()
            vibrate(30L)
            persistAll()
            invalidate()
        }
        return removed > 0
    }

    private fun persistAll() {
        storage.score = score
        if (score > bestScore) bestScore = score
        storage.bestScore = bestScore
        storage.diamonds = diamonds
        storage.unicornCharge = unicornCharge
        storage.minExp = minExp
        storage.saveBoard(board, diamondRow, diamondCol)
    }

    private fun randomSpawnValue(): Long {
        // Khi lên mốc cao, tự dịch dải số sinh mới theo minExp
        val maxOffset = 4 // sinh trong khoảng 5 mốc lũy thừa liên tiếp (2,4,8,16,32 hoặc cao hơn)
        val roll = Random.nextInt(100)
        val add = when {
            roll < 30 -> 0
            roll < 56 -> 1
            roll < 77 -> 2
            roll < 92 -> 3
            else -> maxOffset
        }
        val exp = (minExp + add).coerceAtMost(50)
        return 1L shl exp
    }

    private fun spawnDiamondMarker() {
        diamondRow = Random.nextInt(ROWS)
        diamondCol = Random.nextInt(COLS)
    }

    private fun nextPowerOf2(sum: Long): Long {
        if (sum <= 2L) return 2L
        var p = 2L
        while (p < sum && p < (1L shl 60)) {
            p = p shl 1
        }
        return p
    }

    private fun exponentOf(v: Long): Int {
        var x = v
        var e = 0
        while (x > 1L) {
            x = x ushr 1
            e++
        }
        return e
    }

    private fun formatNumber(v: Long): String {
        return when {
            v < 10_000L -> v.toString()
            v < 1_000_000L -> "${v / 1_000L}K"
            v < 1_000_000_000L -> "${v / 1_000_000L}M"
            v < 1_000_000_000_000L -> "${v / 1_000_000_000L}B"
            else -> "${v / 1_000_000_000_000L}T"
        }
    }

    // Bảng màu khớp chính xác ảnh mẫu: 2 tím, 4 xanh dương, 8 xanh ngọc, 16 cam nâu, 32 hồng, 64 vàng...
    private fun tileColorFor(v: Long): Int {
        val exp = (exponentOf(v) - 1).coerceAtLeast(0)
        val palette = intArrayOf(
            Color.rgb(155, 114, 207), // 2 - Tím
            Color.rgb(132, 182, 232), // 4 - Xanh dương nhạt
            Color.rgb(98, 168, 142),  // 8 - Xanh ngọc
            Color.rgb(212, 125, 68),  // 16 - Cam nâu
            Color.rgb(206, 106, 133), // 32 - Hồng
            Color.rgb(232, 190, 74),  // 64 - Vàng
            Color.rgb(230, 92, 82),   // 128 - Đỏ san hô
            Color.rgb(82, 142, 240),  // 256 - Xanh lam đậm
            Color.rgb(66, 194, 122),  // 512 - Xanh lá ngọc
            Color.rgb(136, 86, 235),  // 1024 - Tím đậm
            Color.rgb(245, 166, 35),  // 2048 - Vàng cam rực
            Color.rgb(48, 196, 212)   // 4096 - Cyan sáng
        )
        return palette[exp % palette.size]
    }

    private fun textColorFor(v: Long): Int {
        val exp = (exponentOf(v) - 1).coerceAtLeast(0)
        // Ô màu vàng (64) dùng chữ đen đậm giống ảnh mẫu
        return if (exp % 12 == 5) Color.rgb(22, 22, 26) else Color.WHITE
    }

    private fun vibrate(ms: Long) {
        if (!storage.vibrateOn) return
        try {
            @Suppress("DEPRECATION")
            val vib = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
            vib.vibrate(VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE))
        } catch (_: Exception) {
        }
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        computeLayout(w.toFloat(), h.toFloat())
    }

    private fun computeLayout(w: Float, h: Float) {
        if (w <= 0f || h <= 0f) return
        val topHudH = h * 0.125f
        val bottomBarH = h * 0.145f
        val sidePad = w * 0.036f
        val availW = w - sidePad * 2f
        val availH = h - topHudH - bottomBarH - h * 0.02f

        cellSize = min(availW / COLS, availH / ROWS)
        cellGap = cellSize * 0.135f
        val gridW = cellSize * COLS
        val gridH = cellSize * ROWS
        gridLeft = (w - gridW) / 2f
        gridTop = topHudH + (availH - gridH) / 2f

        // Top pills
        val pillW = w * 0.29f
        val pillH = topHudH * 0.36f
        val pillY = topHudH * 0.18f
        topDiamondRect.set(sidePad + 10f, pillY, sidePad + 10f + pillW, pillY + pillH)
        topBestRect.set(w - sidePad - 10f - pillW, pillY, w - sidePad - 10f, pillY + pillH)

        // 6 nút thanh công cụ dưới đáy
        val barTop = gridTop + gridH + (h - (gridTop + gridH)) * 0.14f
        val slotW = (w - sidePad * 2f) / 6f
        val btnSize = min(slotW * 0.84f, bottomBarH * 0.56f)
        val rects = arrayOf(btnRewardRect, btnHammerRect, btnSwapRect, btnShopRect, btnPauseRect, btnUnicornRect)
        for (i in rects.indices) {
            val cx = sidePad + slotW * (i + 0.5f)
            rects[i].set(cx - btnSize / 2f, barTop, cx + btnSize / 2f, barTop + btnSize)
        }

        // Nút trên bảng Game Over
        val cardW = w * 0.78f
        val cardCx = w / 2f
        val cardCy = h / 2f
        gameOverRescueRect.set(cardCx - cardW * 0.42f, cardCy + 35f, cardCx + cardW * 0.42f, cardCy + 125f)
        gameOverRestartRect.set(cardCx - cardW * 0.42f, cardCy + 145f, cardCx + cardW * 0.42f, cardCy + 235f)
    }

    private fun cellCenterX(c: Int): Float = gridLeft + (c + 0.5f) * cellSize
    private fun cellCenterY(r: Int): Float = gridTop + (r + 0.5f) * cellSize

    private fun findCellAt(x: Float, y: Float, circularForgiveness: Boolean): Pair<Int, Int>? {
        val col = ((x - gridLeft) / cellSize).toInt()
        val row = ((y - gridTop) / cellSize).toInt()
        if (row !in 0 until ROWS || col !in 0 until COLS) return null
        if (circularForgiveness) {
            val cx = cellCenterX(col)
            val cy = cellCenterY(row)
            // Vùng chạm hình tròn giúp vuốt đường chéo cực nhạy, không dính ô cạnh ngang/dọc
            if (hypot(x - cx, y - cy) > cellSize * 0.45f) return null
        }
        return Pair(row, col)
    }

    private fun isAdjacent(a: Pair<Int, Int>, b: Pair<Int, Int>): Boolean {
        val dr = abs(a.first - b.first)
        val dc = abs(a.second - b.second)
        return (dr <= 1 && dc <= 1) && (dr + dc > 0)
    }

    private fun canAppendToChain(next: Pair<Int, Int>): Boolean {
        if (chain.isEmpty()) return true
        if (chain.contains(next)) return false
        val last = chain.last()
        if (!isAdjacent(last, next)) return false
        val lastVal = board[last.first][last.second]
        val nextVal = board[next.first][next.second]
        return if (chain.size == 1) {
            nextVal == lastVal
        } else {
            nextVal == lastVal || nextVal == lastVal * 2L
        }
    }

    private fun currentChainSum(): Long {
        var s = 0L
        for ((r, c) in chain) s += board[r][c]
        return s
    }

    private fun hasAnyValidMove(): Boolean {
        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                val v = board[r][c]
                for (dr in -1..1) {
                    for (dc in -1..1) {
                        if (dr == 0 && dc == 0) continue
                        val nr = r + dr
                        val nc = c + dc
                        if (nr in 0 until ROWS && nc in 0 until COLS && board[nr][nc] == v) {
                            return true
                        }
                    }
                }
            }
        }
        return false
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val x = event.x
        val y = event.y

        if (isGameOver) {
            if (event.action == MotionEvent.ACTION_UP) {
                if (diamonds >= COST_HAMMER && gameOverRescueRect.contains(x, y)) {
                    isGameOver = false
                    activeMode = MODE_HAMMER
                    sound.playLinkStep(3)
                    invalidate()
                } else if (gameOverRestartRect.contains(x, y)) {
                    sound.playLinkStep(1)
                    resetGame(keepDiamonds = true)
                }
            }
            return true
        }

        when (event.action) {
            MotionEvent.ACTION_DOWN -> {
                if (handleToolbarTap(x, y)) return true

                val hit = findCellAt(x, y, circularForgiveness = false)
                if (hit != null) {
                    if (activeMode == MODE_HAMMER) {
                        executeHammerAt(hit.first, hit.second)
                        return true
                    }
                    if (activeMode == MODE_SWAP) {
                        executeSwapSelect(hit.first, hit.second)
                        return true
                    }
                    chain.clear()
                    chain.add(hit)
                    dragging = true
                    fingerX = x
                    fingerY = y
                    scaleAnim[hit.first][hit.second] = 1.12f
                    sound.playLinkStep(0)
                    vibrate(12L)
                    invalidate()
                    return true
                }
            }

            MotionEvent.ACTION_MOVE -> {
                if (dragging && activeMode == MODE_NORMAL) {
                    fingerX = x
                    fingerY = y
                    val hit = findCellAt(x, y, circularForgiveness = true)
                    if (hit != null) {
                        // Kéo lùi về ô áp chót -> hủy bước vừa nối
                        if (chain.size >= 2 && chain[chain.size - 2] == hit) {
                            chain.removeAt(chain.lastIndex)
                            sound.playLinkStep((chain.size - 1).coerceAtLeast(0))
                            vibrate(10L)
                        } else if (canAppendToChain(hit)) {
                            chain.add(hit)
                            scaleAnim[hit.first][hit.second] = 1.12f
                            sound.playLinkStep(chain.size - 1)
                            vibrate(14L)
                        }
                    }
                    invalidate()
                    return true
                }
            }

            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (dragging) {
                    dragging = false
                    if (chain.size >= 2) {
                        commitChainMerge()
                    } else {
                        chain.clear()
                    }
                    invalidate()
                    return true
                }
            }
        }
        return true
    }

    private fun handleToolbarTap(x: Float, y: Float): Boolean {
        val now = SystemClock.uptimeMillis()

        if (btnRewardRect.contains(x, y) || topDiamondRect.contains(x, y)) {
            if (now >= rewardReadyAt) {
                diamonds += 100
                rewardReadyAt = now + REWARD_COOLDOWN_MS
                storage.diamonds = diamonds
                sound.playMagic()
                vibrate(25L)
                addFloatingText(btnRewardRect.centerX(), btnRewardRect.top - 24f, "+100 💎", Color.rgb(70, 235, 255), 42f)
                spawnBurst(btnRewardRect.centerX(), btnRewardRect.centerY(), Color.rgb(70, 235, 255), 14)
            } else {
                val sec = ((rewardReadyAt - now) / 1000L + 1L)
                addFloatingText(width / 2f, btnRewardRect.top - 30f, "Đợi ${sec}s nhận tiếp +100 💎", Color.rgb(255, 215, 110), 34f)
                sound.playError()
            }
            invalidate()
            return true
        }

        if (btnHammerRect.contains(x, y)) {
            if (activeMode == MODE_HAMMER) {
                activeMode = MODE_NORMAL
            } else if (diamonds >= COST_HAMMER) {
                activeMode = MODE_HAMMER
                swapFirst = null
                sound.playLinkStep(2)
            } else {
                sound.playError()
                addFloatingText(width / 2f, btnHammerRect.top - 30f, "Cần $COST_HAMMER 💎 để dùng Búa!", Color.rgb(255, 110, 110), 34f)
            }
            invalidate()
            return true
        }

        if (btnSwapRect.contains(x, y)) {
            if (activeMode == MODE_SWAP) {
                activeMode = MODE_NORMAL
                swapFirst = null
            } else if (diamonds >= COST_SWAP) {
                activeMode = MODE_SWAP
                swapFirst = null
                sound.playLinkStep(3)
            } else {
                sound.playError()
                addFloatingText(width / 2f, btnSwapRect.top - 30f, "Cần $COST_SWAP 💎 để Đổi chỗ!", Color.rgb(255, 110, 110), 34f)
            }
            invalidate()
            return true
        }

        if (btnShopRect.contains(x, y)) {
            activeMode = MODE_NORMAL
            swapFirst = null
            sound.playLinkStep(4)
            onOpenShop?.invoke()
            return true
        }

        if (btnPauseRect.contains(x, y)) {
            activeMode = MODE_NORMAL
            swapFirst = null
            sound.playLinkStep(1)
            onOpenPause?.invoke()
            return true
        }

        if (btnUnicornRect.contains(x, y)) {
            if (unicornCharge >= 100) {
                triggerUnicornMagic()
            } else {
                addFloatingText(width / 2f, btnUnicornRect.top - 30f, "Kỳ lân: $unicornCharge% (ghép tiếp để đầy!)", Color.rgb(185, 155, 255), 32f)
                sound.playLinkStep(0)
            }
            invalidate()
            return true
        }

        return false
    }

    private fun executeHammerAt(r: Int, c: Int) {
        if (diamonds < COST_HAMMER) {
            activeMode = MODE_NORMAL
            return
        }
        diamonds -= COST_HAMMER
        activeMode = MODE_NORMAL
        val oldVal = board[r][c]
        spawnBurst(cellCenterX(c), cellCenterY(r), tileColorFor(oldVal), 18)
        board[r][c] = 0L
        if (r == diamondRow && c == diamondCol) spawnDiamondMarker()
        collapseAndRefill()
        sound.playMagic()
        vibrate(35L)
        addFloatingText(cellCenterX(c), cellCenterY(r), "💥 Đập ${formatNumber(oldVal)}", Color.rgb(255, 175, 85), 40f)
        persistAll()
        invalidate()
    }

    private fun executeSwapSelect(r: Int, c: Int) {
        val first = swapFirst
        if (first == null) {
            swapFirst = Pair(r, c)
            scaleAnim[r][c] = 1.15f
            sound.playLinkStep(2)
            vibrate(15L)
            invalidate()
            return
        }
        if (first.first == r && first.second == c) {
            swapFirst = null
            invalidate()
            return
        }
        if (diamonds < COST_SWAP) {
            activeMode = MODE_NORMAL
            swapFirst = null
            return
        }
        diamonds -= COST_SWAP
        val tmp = board[first.first][first.second]
        board[first.first][first.second] = board[r][c]
        board[r][c] = tmp
        scaleAnim[first.first][first.second] = 1.18f
        scaleAnim[r][c] = 1.18f
        spawnBurst(cellCenterX(first.second), cellCenterY(first.first), Color.rgb(90, 235, 255), 10)
        spawnBurst(cellCenterX(c), cellCenterY(r), Color.rgb(90, 235, 255), 10)
        swapFirst = null
        activeMode = MODE_NORMAL
        isGameOver = !hasAnyValidMove()
        sound.playMerge(3)
        vibrate(30L)
        persistAll()
        invalidate()
    }

    private fun triggerUnicornMagic() {
        unicornCharge = 0
        diamonds += 50
        // Tìm tối đa 4 ô nhỏ nhất trên bàn cờ để quét dọn bằng phép Kỳ Lân
        val allCells = ArrayList<Triple<Long, Int, Int>>(ROWS * COLS)
        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                allCells.add(Triple(board[r][c], r, c))
            }
        }
        allCells.sortBy { it.first }
        val toClear = allCells.take(4)
        for ((v, r, c) in toClear) {
            spawnBurst(cellCenterX(c), cellCenterY(r), tileColorFor(v), 14)
            board[r][c] = 0L
        }
        collapseAndRefill()
        sound.playMagic()
        vibrate(45L)
        addFloatingText(width / 2f, gridTop + cellSize * 2.5f, "🦄 KỲ LÂN BÙNG NỔ! +50 💎", Color.rgb(255, 195, 255), 44f)
        persistAll()
    }

    private fun commitChainMerge() {
        val target = chain.last()
        val sum = currentChainSum()
        val resultVal = nextPowerOf2(sum)
        val tx = cellCenterX(target.second)
        val ty = cellCenterY(target.first)

        var collectedDiamond = false
        for (i in 0 until chain.lastIndex) {
            val (r, c) = chain[i]
            if (r == diamondRow && c == diamondCol) collectedDiamond = true
            flyingTiles.add(FlyingTile(cellCenterX(c), cellCenterY(r), tx, ty, board[r][c], 0f))
            board[r][c] = 0L
        }
        if (target.first == diamondRow && target.second == diamondCol) collectedDiamond = true

        board[target.first][target.second] = resultVal
        scaleAnim[target.first][target.second] = 1.28f

        score += resultVal
        if (score > bestScore) bestScore = score

        // Tích nộ Kỳ Lân theo độ dài chuỗi nối
        unicornCharge = (unicornCharge + chain.size * 5).coerceAtMost(100)

        spawnBurst(tx, ty, tileColorFor(resultVal), (10 + chain.size * 2).coerceAtMost(28))
        addFloatingText(tx, ty - cellSize * 0.3f, "+${formatNumber(resultVal)}", Color.WHITE, 44f)

        if (collectedDiamond) {
            diamonds += 15
            addFloatingText(tx, ty - cellSize * 0.85f, "+15 💎", Color.rgb(75, 235, 255), 40f)
            spawnDiamondMarker()
        }

        // Tự nâng mốc tối thiểu & quét sạch số quá nhỏ khi đạt mốc lớn (1024, 2048, 4096...)
        val resExp = exponentOf(resultVal)
        val desiredMinExp = (resExp - 8).coerceAtLeast(1)
        if (desiredMinExp > minExp) {
            val oldMinVal = 1L shl minExp
            minExp = desiredMinExp
            for (r in 0 until ROWS) {
                for (c in 0 until COLS) {
                    if (board[r][c] > 0L && board[r][c] <= oldMinVal) {
                        spawnBurst(cellCenterX(c), cellCenterY(r), tileColorFor(board[r][c]), 8)
                        board[r][c] = 0L
                    }
                }
            }
            addFloatingText(width / 2f, gridTop + cellSize * 1.2f, "🔥 Nâng cấp bàn! Loại bỏ số ${formatNumber(oldMinVal)}", Color.rgb(255, 225, 95), 38f)
        }

        sound.playMerge(chain.size)
        vibrate(22L)
        chain.clear()
        collapseAndRefill()
        persistAll()
    }

    private fun collapseAndRefill() {
        for (c in 0 until COLS) {
            var writeRow = ROWS - 1
            for (r in ROWS - 1 downTo 0) {
                val v = board[r][c]
                if (v != 0L) {
                    if (writeRow != r) {
                        board[writeRow][c] = v
                        board[r][c] = 0L
                        val fallDist = (writeRow - r) * cellSize
                        offsetY[writeRow][c] = offsetY[r][c] - fallDist
                        scaleAnim[writeRow][c] = scaleAnim[r][c]
                        if (diamondRow == r && diamondCol == c) {
                            diamondRow = writeRow
                        }
                    }
                    writeRow--
                }
            }
            var spawnDepth = 1
            for (r in writeRow downTo 0) {
                board[r][c] = randomSpawnValue()
                offsetY[r][c] = -(spawnDepth * cellSize + cellSize * 0.5f)
                scaleAnim[r][c] = 1f
                spawnDepth++
            }
        }
        if (diamondRow !in 0 until ROWS || diamondCol !in 0 until COLS) {
            spawnDiamondMarker()
        }
        isGameOver = !hasAnyValidMove()
    }

    private fun spawnBurst(cx: Float, cy: Float, color: Int, count: Int) {
        for (i in 0 until count) {
            val angle = Random.nextDouble(0.0, 2.0 * PI)
            val speed = Random.nextDouble(160.0, 560.0)
            particles.add(
                Particle(
                    x = cx,
                    y = cy,
                    vx = (cos(angle) * speed).toFloat(),
                    vy = (sin(angle) * speed).toFloat(),
                    radius = Random.nextDouble(6.0, 14.0).toFloat(),
                    color = color,
                    alpha = 1f
                )
            )
        }
    }

    private fun addFloatingText(x: Float, y: Float, txt: String, color: Int, size: Float) {
        floatTexts.add(FloatingText(x, y, txt, color, 1f, size))
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val now = SystemClock.uptimeMillis()
        val dt = if (lastFrameMs == 0L) 0.016f else ((now - lastFrameMs) / 1000f).coerceIn(0.004f, 0.05f)
        lastFrameMs = now
        pulseTime += dt

        val bgCol = themeBgColors[storage.themeIndex.coerceIn(0, themeBgColors.lastIndex)]
        bgPaint.color = bgCol
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), bgPaint)

        var needsNextFrame = false

        // Cập nhật mượt rơi gạch & độ nảy
        val dropDecay = min(1f, dt * 15f)
        val scaleDecay = min(1f, dt * 13f)
        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                if (abs(offsetY[r][c]) > 0.8f) {
                    offsetY[r][c] += (0f - offsetY[r][c]) * dropDecay
                    needsNextFrame = true
                } else {
                    offsetY[r][c] = 0f
                }
                if (abs(scaleAnim[r][c] - 1f) > 0.005f) {
                    scaleAnim[r][c] += (1f - scaleAnim[r][c]) * scaleDecay
                    needsNextFrame = true
                } else {
                    scaleAnim[r][c] = 1f
                }
            }
        }

        // Cập nhật gạch bay hút về ô gộp
        val flyIter = flyingTiles.iterator()
        while (flyIter.hasNext()) {
            val f = flyIter.next()
            f.progress += dt * 8.5f
            if (f.progress >= 1f) flyIter.remove() else needsNextFrame = true
        }

        // Cập nhật hạt hiệu ứng & chữ nổi
        val pIter = particles.iterator()
        while (pIter.hasNext()) {
            val p = pIter.next()
            p.x += p.vx * dt
            p.y += p.vy * dt
            p.vy += 820f * dt
            p.alpha -= dt * 2.1f
            if (p.alpha <= 0f) pIter.remove() else needsNextFrame = true
        }
        val tIter = floatTexts.iterator()
        while (tIter.hasNext()) {
            val ft = tIter.next()
            ft.y -= 110f * dt
            ft.alpha -= dt * 1.15f
            if (ft.alpha <= 0f) tIter.remove() else needsNextFrame = true
        }

        if (unicornCharge >= 100 || activeMode != MODE_NORMAL || now < rewardReadyAt) {
            needsNextFrame = true
        }

        drawTopHud(canvas)
        drawBoard(canvas)
        drawFlyingTiles(canvas)
        drawActiveChainLine(canvas)
        drawToolbar(canvas, now)
        drawParticlesAndTexts(canvas)

        if (isGameOver) {
            drawGameOverOverlay(canvas)
        }

        if (needsNextFrame) {
            postInvalidateOnAnimation()
        }
    }

    private fun drawTopHud(canvas: Canvas) {
        // 1. Pill kim cương bên trái
        canvas.drawRoundRect(topDiamondRect, 14f, 14f, pillBgPaint)
        canvas.drawRoundRect(topDiamondRect, 14f, 14f, pillStrokePaint)
        drawDiamondIcon(canvas, topDiamondRect.left + 12f, topDiamondRect.centerY(), topDiamondRect.height() * 0.62f)
        // Dấu + xanh lá nhỏ
        iconPaint.color = Color.rgb(45, 200, 95)
        val plusCx = topDiamondRect.left + 32f
        val plusCy = topDiamondRect.bottom - 4f
        canvas.drawCircle(plusCx, plusCy, 14f, iconPaint)
        textPaint.color = Color.WHITE
        textPaint.textSize = 24f
        canvas.drawText("+", plusCx, plusCy + 8f, textPaint)

        textPaint.color = Color.WHITE
        textPaint.textSize = topDiamondRect.height() * 0.52f
        canvas.drawText(diamonds.toString(), topDiamondRect.centerX() + 14f, topDiamondRect.centerY() + textPaint.textSize * 0.35f, textPaint)

        // 2. Pill kỷ lục điểm bên phải
        canvas.drawRoundRect(topBestRect, 14f, 14f, pillBgPaint)
        canvas.drawRoundRect(topBestRect, 14f, 14f, pillStrokePaint)
        drawCrownIcon(canvas, topBestRect.left + 16f, topBestRect.centerY(), topBestRect.height() * 0.56f)
        textPaint.color = Color.WHITE
        textPaint.textSize = topBestRect.height() * 0.52f
        canvas.drawText(formatNumber(bestScore), topBestRect.centerX() + 18f, topBestRect.centerY() + textPaint.textSize * 0.35f, textPaint)

        // 3. Điểm hiện tại hoặc ô xem trước kết quả gộp chuỗi
        val centerY = topDiamondRect.bottom + (gridTop - topDiamondRect.bottom) * 0.48f
        if (dragging && chain.size >= 2) {
            val previewVal = nextPowerOf2(currentChainSum())
            val pw = cellSize * 0.92f
            val ph = cellSize * 0.56f
            val pRect = RectF(width / 2f - pw / 2f, centerY - ph / 2f, width / 2f + pw / 2f, centerY + ph / 2f)
            tilePaint.color = tileColorFor(previewVal)
            canvas.drawRoundRect(pRect, 16f, 16f, tilePaint)
            tileBorderPaint.color = Color.WHITE
            tileBorderPaint.strokeWidth = 3.5f
            canvas.drawRoundRect(pRect, 16f, 16f, tileBorderPaint)
            textPaint.color = textColorFor(previewVal)
            textPaint.textSize = ph * 0.58f
            canvas.drawText(formatNumber(previewVal), pRect.centerX(), pRect.centerY() + textPaint.textSize * 0.35f, textPaint)
        } else if (activeMode != MODE_NORMAL) {
            val hint = if (activeMode == MODE_HAMMER) "🔨 CHỌN 1 Ô ĐỂ ĐẬP XÓA" else if (swapFirst == null) "🔄 CHỌN Ô THỨ 1 ĐỂ ĐỔI" else "🔄 CHỌN Ô THỨ 2 ĐỂ HOÁN ĐỔI"
            textPaint.color = Color.rgb(255, 220, 95)
            textPaint.textSize = 36f
            canvas.drawText(hint, width / 2f, centerY + 12f, textPaint)
        } else {
            textPaint.color = Color.WHITE
            textPaint.textSize = topDiamondRect.height() * 0.85f
            canvas.drawText(formatNumber(score), width / 2f, centerY + textPaint.textSize * 0.32f, textPaint)
        }
    }

    private fun drawBoard(canvas: Canvas) {
        val halfBox = (cellSize - cellGap) / 2f
        val corner = cellSize * 0.13f

        for (r in 0 until ROWS) {
            for (c in 0 until COLS) {
                val v = board[r][c]
                if (v <= 0L) continue
                val cx = cellCenterX(c)
                val cy = cellCenterY(r) + offsetY[r][c]
                val inChain = chain.any { it.first == r && it.second == c }
                val isSwapSel = swapFirst?.let { it.first == r && it.second == c } ?: false
                val sc = scaleAnim[r][c] * (if (inChain) 1.05f else 1f)
                val hSide = halfBox * sc

                val rect = RectF(cx - hSide, cy - hSide, cx + hSide, cy + hSide)

                // Đổ bóng đáy nhẹ cho khối có chiều sâu
                val shadowRect = RectF(rect.left, rect.top + 5f, rect.right, rect.bottom + 5f)
                canvas.drawRoundRect(shadowRect, corner, corner, shadowPaint)

                tilePaint.color = tileColorFor(v)
                canvas.drawRoundRect(rect, corner, corner, tilePaint)

                if (inChain || isSwapSel) {
                    tileBorderPaint.color = if (isSwapSel) Color.rgb(255, 225, 70) else Color.WHITE
                    tileBorderPaint.strokeWidth = 6f
                    canvas.drawRoundRect(rect, corner, corner, tileBorderPaint)
                }

                // Số ở giữa ô
                val label = formatNumber(v)
                val sizeFactor = when (label.length) {
                    1 -> 0.48f
                    2 -> 0.44f
                    3 -> 0.38f
                    else -> 0.33f
                }
                textPaint.color = textColorFor(v)
                textPaint.textSize = (hSide * 2f) * sizeFactor
                canvas.drawText(label, cx, cy + textPaint.textSize * 0.36f, textPaint)

                // Biểu tượng kim cương thưởng trên ô
                if (r == diamondRow && c == diamondCol) {
                    drawDiamondIcon(canvas, rect.right - hSide * 0.32f, rect.top + hSide * 0.32f, hSide * 0.46f)
                }
            }
        }
    }

    private fun drawFlyingTiles(canvas: Canvas) {
        val halfBox = (cellSize - cellGap) / 2f
        val corner = cellSize * 0.13f
        for (f in flyingTiles) {
            val t = f.progress.coerceIn(0f, 1f)
            val cx = f.x + (f.tx - f.x) * t
            val cy = f.y + (f.ty - f.y) * t
            val hSide = halfBox * (1f - t * 0.35f)
            val rect = RectF(cx - hSide, cy - hSide, cx + hSide, cy + hSide)
            tilePaint.color = tileColorFor(f.value)
            tilePaint.alpha = ((1f - t) * 240).toInt().coerceIn(0, 255)
            canvas.drawRoundRect(rect, corner, corner, tilePaint)
            tilePaint.alpha = 255
        }
    }

    private fun drawActiveChainLine(canvas: Canvas) {
        if (!dragging || chain.isEmpty()) return
        val lineCol = if (chain.size >= 2) tileColorFor(nextPowerOf2(currentChainSum())) else tileColorFor(board[chain[0].first][chain[0].second])
        linePaint.color = lineCol
        linePaint.strokeWidth = cellSize * 0.15f
        linePaint.alpha = 215

        val path = Path()
        for (i in chain.indices) {
            val (r, c) = chain[i]
            val px = cellCenterX(c)
            val py = cellCenterY(r)
            if (i == 0) path.moveTo(px, py) else path.lineTo(px, py)
        }
        path.lineTo(fingerX, fingerY)
        canvas.drawPath(path, linePaint)

        // Vẽ nút tròn nhẹ tại tâm các ô đã nối
        iconPaint.color = Color.WHITE
        iconPaint.alpha = 180
        for ((r, c) in chain) {
            canvas.drawCircle(cellCenterX(c), cellCenterY(r), cellSize * 0.08f, iconPaint)
        }
        iconPaint.alpha = 255
    }

    private fun drawToolbar(canvas: Canvas, now: Long) {
        fun drawBoxBtn(rect: RectF, active: Boolean, activeColor: Int) {
            pillBgPaint.color = if (active) activeColor else Color.rgb(18, 22, 32)
            canvas.drawRoundRect(rect, 18f, 18f, pillBgPaint)
            pillStrokePaint.color = if (active) Color.WHITE else Color.rgb(215, 220, 235)
            pillStrokePaint.strokeWidth = if (active) 5f else 3f
            canvas.drawRoundRect(rect, 18f, 18f, pillStrokePaint)
        }

        // 1. Nút nhận +100 Kim cương
        val onCooldown = now < rewardReadyAt
        drawBoxBtn(btnRewardRect, !onCooldown, Color.rgb(36, 26, 44))
        textPaint.color = Color.WHITE
        textPaint.textSize = btnRewardRect.height() * 0.44f
        canvas.drawText("🎬", btnRewardRect.centerX(), btnRewardRect.centerY() + 14f, textPaint)
        val badgeRect = RectF(btnRewardRect.left - 4f, btnRewardRect.bottom + 8f, btnRewardRect.right + 4f, btnRewardRect.bottom + 46f)
        pillBgPaint.color = Color.rgb(22, 30, 48)
        canvas.drawRoundRect(badgeRect, 10f, 10f, pillBgPaint)
        textPaint.color = if (onCooldown) Color.rgb(180, 185, 200) else Color.rgb(95, 240, 255)
        textPaint.textSize = 24f
        val rewardLabel = if (onCooldown) "${(rewardReadyAt - now) / 1000L + 1}s" else "+100💎"
        canvas.drawText(rewardLabel, badgeRect.centerX(), badgeRect.centerY() + 8f, textPaint)

        // 2. Nút Búa (100 💎)
        drawBoxBtn(btnHammerRect, activeMode == MODE_HAMMER, Color.rgb(185, 82, 38))
        textPaint.color = Color.WHITE
        textPaint.textSize = btnHammerRect.height() * 0.46f
        canvas.drawText("🔨", btnHammerRect.centerX(), btnHammerRect.centerY() + 15f, textPaint)
        drawCostTag(canvas, btnHammerRect.centerX(), btnHammerRect.bottom + 34f, COST_HAMMER)

        // 3. Nút Đổi chỗ (100 💎)
        drawBoxBtn(btnSwapRect, activeMode == MODE_SWAP, Color.rgb(32, 138, 175))
        textPaint.color = Color.WHITE
        textPaint.textSize = btnSwapRect.height() * 0.46f
        canvas.drawText("🔄", btnSwapRect.centerX(), btnSwapRect.centerY() + 15f, textPaint)
        drawCostTag(canvas, btnSwapRect.centerX(), btnSwapRect.bottom + 34f, COST_SWAP)

        // 4. Nút Shop
        drawBoxBtn(btnShopRect, false, Color.BLACK)
        textPaint.color = Color.WHITE
        textPaint.textSize = btnShopRect.height() * 0.46f
        canvas.drawText("🛒", btnShopRect.centerX(), btnShopRect.centerY() + 15f, textPaint)

        // 5. Nút Tạm dừng ||
        drawBoxBtn(btnPauseRect, false, Color.BLACK)
        iconPaint.color = Color.WHITE
        val barW = btnPauseRect.width() * 0.14f
        val barH = btnPauseRect.height() * 0.46f
        val bTop = btnPauseRect.centerY() - barH / 2f
        canvas.drawRoundRect(
            RectF(btnPauseRect.centerX() - barW * 1.45f, bTop, btnPauseRect.centerX() - barW * 0.45f, bTop + barH),
            6f, 6f, iconPaint
        )
        canvas.drawRoundRect(
            RectF(btnPauseRect.centerX() + barW * 0.45f, bTop, btnPauseRect.centerX() + barW * 1.45f, bTop + barH),
            6f, 6f, iconPaint
        )

        // 6. Kỳ lân + Thanh tiến trình
        val ready = unicornCharge >= 100
        val pulse = if (ready) (1f + 0.08f * sin(pulseTime * 7f)) else 1f
        val uRect = RectF(
            btnUnicornRect.centerX() - btnUnicornRect.width() * 0.5f * pulse,
            btnUnicornRect.centerY() - btnUnicornRect.height() * 0.5f * pulse,
            btnUnicornRect.centerX() + btnUnicornRect.width() * 0.5f * pulse,
            btnUnicornRect.centerY() + btnUnicornRect.height() * 0.5f * pulse
        )
        drawBoxBtn(uRect, ready, Color.rgb(125, 58, 195))
        textPaint.color = Color.WHITE
        textPaint.textSize = uRect.height() * 0.50f
        canvas.drawText("🦄", uRect.centerX(), uRect.centerY() + 16f, textPaint)

        // Thanh tiến trình dưới con Kỳ Lân
        val progRect = RectF(btnUnicornRect.left, btnUnicornRect.bottom + 14f, btnUnicornRect.right, btnUnicornRect.bottom + 36f)
        pillBgPaint.color = Color.rgb(28, 32, 46)
        canvas.drawRoundRect(progRect, 10f, 10f, pillBgPaint)
        val fillW = progRect.width() * (unicornCharge / 100f)
        if (fillW > 2f) {
            iconPaint.color = if (ready) Color.rgb(255, 215, 70) else Color.rgb(95, 225, 255)
            canvas.drawRoundRect(RectF(progRect.left, progRect.top, progRect.left + fillW, progRect.bottom), 10f, 10f, iconPaint)
        }
        pillStrokePaint.color = Color.rgb(190, 200, 220)
        pillStrokePaint.strokeWidth = 2.5f
        canvas.drawRoundRect(progRect, 10f, 10f, pillStrokePaint)
    }

    private fun drawCostTag(canvas: Canvas, cx: Float, baselineY: Float, cost: Int) {
        drawDiamondIcon(canvas, cx - 34f, baselineY - 9f, 22f)
        textPaint.color = if (diamonds >= cost) Color.WHITE else Color.rgb(255, 115, 115)
        textPaint.textSize = 27f
        canvas.drawText(cost.toString(), cx + 10f, baselineY, textPaint)
    }

    private fun drawDiamondIcon(canvas: Canvas, cx: Float, cy: Float, size: Float) {
        val r = size * 0.5f
        val path = Path().apply {
            moveTo(cx - r * 0.65f, cy - r * 0.65f)
            lineTo(cx + r * 0.65f, cy - r * 0.65f)
            lineTo(cx + r, cy - r * 0.1f)
            lineTo(cx, cy + r * 0.9f)
            lineTo(cx - r, cy - r * 0.1f)
            close()
        }
        iconPaint.color = Color.rgb(55, 225, 255)
        canvas.drawPath(path, iconPaint)

        val shine = Path().apply {
            moveTo(cx - r * 0.45f, cy - r * 0.55f)
            lineTo(cx + r * 0.45f, cy - r * 0.55f)
            lineTo(cx, cy - r * 0.05f)
            close()
        }
        iconPaint.color = Color.rgb(175, 248, 255)
        canvas.drawPath(shine, iconPaint)
    }

    private fun drawCrownIcon(canvas: Canvas, cx: Float, cy: Float, size: Float) {
        val r = size * 0.55f
        val path = Path().apply {
            moveTo(cx - r, cy + r * 0.55f)
            lineTo(cx - r * 1.05f, cy - r * 0.45f)
            lineTo(cx - r * 0.42f, cy + r * 0.05f)
            lineTo(cx, cy - r * 0.72f)
            lineTo(cx + r * 0.42f, cy + r * 0.05f)
            lineTo(cx + r * 1.05f, cy - r * 0.45f)
            lineTo(cx + r, cy + r * 0.55f)
            close()
        }
        iconPaint.color = Color.rgb(255, 192, 42)
        canvas.drawPath(path, iconPaint)
        iconPaint.color = Color.rgb(230, 58, 128)
        canvas.drawCircle(cx, cy + r * 0.08f, r * 0.22f, iconPaint)
    }

    private fun drawParticlesAndTexts(canvas: Canvas) {
        for (p in particles) {
            iconPaint.color = p.color
            iconPaint.alpha = (p.alpha * 255).toInt().coerceIn(0, 255)
            canvas.drawCircle(p.x, p.y, p.radius, iconPaint)
        }
        iconPaint.alpha = 255

        for (ft in floatTexts) {
            textPaint.color = ft.color
            textPaint.alpha = (ft.alpha * 255).toInt().coerceIn(0, 255)
            textPaint.textSize = ft.size
            canvas.drawText(ft.text, ft.x, ft.y, textPaint)
        }
        textPaint.alpha = 255
    }

    private fun drawGameOverOverlay(canvas: Canvas) {
        iconPaint.color = Color.argb(195, 0, 0, 0)
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), iconPaint)

        val cardW = width * 0.82f
        val cardH = 490f
        val card = RectF(width / 2f - cardW / 2f, height / 2f - 210f, width / 2f + cardW / 2f, height / 2f + 280f)
        pillBgPaint.color = Color.rgb(22, 26, 38)
        canvas.drawRoundRect(card, 32f, 32f, pillBgPaint)
        pillStrokePaint.color = Color.rgb(255, 190, 65)
        pillStrokePaint.strokeWidth = 4f
        canvas.drawRoundRect(card, 32f, 32f, pillStrokePaint)

        textPaint.color = Color.rgb(255, 110, 110)
        textPaint.textSize = 54f
        canvas.drawText("HẾT NƯỚC ĐI!", width / 2f, card.top + 88f, textPaint)

        textPaint.color = Color.WHITE
        textPaint.textSize = 38f
        canvas.drawText("Điểm: ${formatNumber(score)}  •  Kỷ lục: ${formatNumber(bestScore)}", width / 2f, card.top + 165f, textPaint)

        if (diamonds >= COST_HAMMER) {
            tilePaint.color = Color.rgb(212, 125, 68)
            canvas.drawRoundRect(gameOverRescueRect, 20f, 20f, tilePaint)
            textPaint.color = Color.WHITE
            textPaint.textSize = 34f
            canvas.drawText("🔨 CỨU VÁN BẰNG BÚA (100💎)", gameOverRescueRect.centerX(), gameOverRescueRect.centerY() + 12f, textPaint)
        }

        tilePaint.color = Color.rgb(42, 165, 110)
        canvas.drawRoundRect(gameOverRestartRect, 20f, 20f, tilePaint)
        textPaint.color = Color.WHITE
        textPaint.textSize = 36f
        canvas.drawText("🔄 CHƠI LẠI VÁN MỚI", gameOverRestartRect.centerX(), gameOverRestartRect.centerY() + 12f, textPaint)
    }
}
EOF

# 7. MainActivity.kt — Gắn GameView + hộp thoại Shop & Tạm dừng
cat << 'EOF' > app/src/main/java/com/thp/link2248/MainActivity.kt
package com.thp.link2248

import android.app.Activity
import android.app.AlertDialog
import android.graphics.Color
import android.os.Bundle
import android.widget.Toast

class MainActivity : Activity() {

    private lateinit var storage: GameStorage
    private lateinit var sound: SoundEngine
    private lateinit var gameView: GameView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.BLACK
        window.navigationBarColor = Color.BLACK

        storage = GameStorage(this)
        sound = SoundEngine()
        gameView = GameView(this, storage, sound).apply {
            onOpenShop = { showShopDialog() }
            onOpenPause = { showPauseDialog() }
        }
        setContentView(gameView)
    }

    private fun showShopDialog() {
        val unlocked = storage.getUnlockedThemes()
        val curTheme = storage.themeIndex
        val items = arrayOf(
            "✨ Quét sạch toàn bộ số nhỏ nhất — 150 💎",
            "🎨 Nền Đen Cổ Điển " + if (curTheme == 0) "(Đang dùng)" else "(Đã mở)",
            "🎨 Nền Neon Đêm " + when {
                curTheme == 1 -> "(Đang dùng)"
                unlocked.contains(1) -> "(Đã mở)"
                else -> "— 150 💎"
            },
            "🎨 Nền Đại Dương " + when {
                curTheme == 2 -> "(Đang dùng)"
                unlocked.contains(2) -> "(Đã mở)"
                else -> "— 200 💎"
            },
            "🎨 Nền Hoàng Hôn " + when {
                curTheme == 3 -> "(Đang dùng)"
                unlocked.contains(3) -> "(Đã mở)"
                else -> "— 250 💎"
            }
        )
        val themeCosts = intArrayOf(0, 150, 200, 250)

        AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("🛒 Cửa Hàng (💎 ${gameView.getDiamonds()})")
            .setItems(items) { _, which ->
                if (which == 0) {
                    if (gameView.spendDiamonds(150)) {
                        gameView.triggerClearMinBooster()
                    } else {
                        Toast.makeText(this, "Không đủ 150 kim cương!", Toast.LENGTH_SHORT).show()
                    }
                } else {
                    val tIdx = which - 1
                    if (unlocked.contains(tIdx)) {
                        gameView.applyTheme(tIdx)
                    } else {
                        val cost = themeCosts[tIdx]
                        if (gameView.spendDiamonds(cost)) {
                            storage.unlockTheme(tIdx)
                            gameView.applyTheme(tIdx)
                            Toast.makeText(this, "Đã mở khóa giao diện mới!", Toast.LENGTH_SHORT).show()
                        } else {
                            Toast.makeText(this, "Cần $cost kim cương để mở nền này!", Toast.LENGTH_SHORT).show()
                        }
                    }
                }
            }
            .setNegativeButton("Đóng", null)
            .show()
    }

    private fun showPauseDialog() {
        val items = arrayOf(
            "▶ Tiếp tục chơi",
            "🔊 Âm thanh: " + if (storage.soundOn) "ĐANG BẬT" else "ĐANG TẮT",
            "📳 Rung phản hồi: " + if (storage.vibrateOn) "ĐANG BẬT" else "ĐANG TẮT",
            "🔄 Chơi lại ván mới (giữ kim cương)"
        )

        AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
            .setTitle("⏸ Tạm Dừng • Link 2248")
            .setItems(items) { _, which ->
                when (which) {
                    1 -> {
                        val next = !storage.soundOn
                        storage.soundOn = next
                        sound.enabled = next
                        Toast.makeText(this, if (next) "Đã bật âm thanh" else "Đã tắt âm thanh", Toast.LENGTH_SHORT).show()
                    }
                    2 -> {
                        val next = !storage.vibrateOn
                        storage.vibrateOn = next
                        Toast.makeText(this, if (next) "Đã bật rung" else "Đã tắt rung", Toast.LENGTH_SHORT).show()
                    }
                    3 -> {
                        gameView.resetGame(keepDiamonds = true)
                    }
                }
            }
            .show()
    }

    override fun onDestroy() {
        super.onDestroy()
        sound.release()
    }
}
EOF

echo "✅ Đã khởi tạo xong toàn bộ mã nguồn Link 2248 v1.0!"

