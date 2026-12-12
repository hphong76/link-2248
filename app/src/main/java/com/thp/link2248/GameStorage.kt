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
