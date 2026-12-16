package com.plpcg.app

import android.Manifest
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
  private val channelName = "com.plpcg/voice_recorder"
  private val permissionRequestCode = 9412

  private var recorder: MediaRecorder? = null
  private var outputFile: File? = null
  private var startedAtMs: Long = 0L
  private var pendingStartResult: MethodChannel.Result? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
      when (call.method) {
        "start" -> handleStart(result)
        "stop" -> handleStop(result)
        "cancel" -> {
          stopAndRelease(deleteFile = true)
          result.success(null)
        }
        "amplitude" -> {
          val amp = try {
            (recorder?.maxAmplitude ?: 0) / 32767.0
          } catch (_: Throwable) {
            0.0
          }
          result.success(amp.coerceIn(0.0, 1.0))
        }
        else -> result.notImplemented()
      }
    }
  }

  private fun handleStart(result: MethodChannel.Result) {
    val granted = ContextCompat.checkSelfPermission(
      this,
      Manifest.permission.RECORD_AUDIO
    ) == PackageManager.PERMISSION_GRANTED

    if (!granted) {
      pendingStartResult = result
      ActivityCompat.requestPermissions(
        this,
        arrayOf(Manifest.permission.RECORD_AUDIO),
        permissionRequestCode
      )
      return
    }
    startRecorder(result)
  }

  private fun startRecorder(result: MethodChannel.Result) {
    stopAndRelease(deleteFile = true)
    try {
      val file = File(cacheDir, "voice_${System.currentTimeMillis()}.m4a")
      val mr = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        MediaRecorder(this)
      } else {
        @Suppress("DEPRECATION")
        MediaRecorder()
      }
      mr.setAudioSource(MediaRecorder.AudioSource.MIC)
      mr.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
      mr.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
      mr.setAudioEncodingBitRate(64_000)
      mr.setAudioSamplingRate(44_100)
      mr.setAudioChannels(1)
      mr.setOutputFile(file.absolutePath)
      mr.prepare()
      mr.start()

      recorder = mr
      outputFile = file
      startedAtMs = System.currentTimeMillis()
      result.success(null)
    } catch (e: Throwable) {
      stopAndRelease(deleteFile = true)
      result.error("record_failed", e.message, null)
    }
  }

  private fun handleStop(result: MethodChannel.Result) {
    val file = outputFile
    val elapsed = if (startedAtMs > 0L) System.currentTimeMillis() - startedAtMs else 0L
    stopAndRelease(deleteFile = false)
    if (file == null || !file.exists()) {
      result.success(null)
      return
    }
    result.success(mapOf("path" to file.absolutePath, "durationMs" to elapsed))
  }

  private fun stopAndRelease(deleteFile: Boolean) {
    try {
      recorder?.stop()
    } catch (_: Throwable) {
    }
    try {
      recorder?.release()
    } catch (_: Throwable) {
    }
    recorder = null
    startedAtMs = 0L
    if (deleteFile) {
      outputFile?.delete()
      outputFile = null
    }
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<out String>,
    grantResults: IntArray
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode == permissionRequestCode) {
      val res = pendingStartResult
      pendingStartResult = null
      if (res != null) {
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (granted) {
          startRecorder(res)
        } else {
          res.error("permission_denied", "Permissão de microfone negada.", null)
        }
      }
    }
  }

  override fun onDestroy() {
    stopAndRelease(deleteFile = true)
    super.onDestroy()
  }
}
