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
