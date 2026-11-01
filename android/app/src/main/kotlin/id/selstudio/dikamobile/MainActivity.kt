package id.selstudio.dikamobile

import android.bluetooth.BluetoothAdapter
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/// Saluran "dika/bluetooth": tindakan pemulihan saat printer tidak bisa dipakai, yaitu meminta Bluetooth
/// dinyalakan (dialog resmi Android) dan membuka Pengaturan Bluetooth.
/// Saluran "dika/bluetooth/status": siaran resmi perubahan status Bluetooth (true = sudah menyala penuh),
/// baik dari dialog maupun dari panel cepat, agar daftar printer dimuat ulang tepat waktu.
class MainActivity : FlutterActivity() {
    private var hasilNyalakan: MethodChannel.Result? = null
    private var penerimaStatus: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val pesan = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(pesan, "dika/bluetooth").setMethodCallHandler { call, result ->
            when (call.method) {
                "mintaNyalakan" -> {
                    if (hasilNyalakan != null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        hasilNyalakan = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE), KODE_NYALAKAN)
                    } catch (e: Exception) {
                        // tanpa izin BLUETOOTH_CONNECT (Android 12+) atau tanpa Bluetooth: jatuh ke Pengaturan
                        hasilNyalakan = null
                        result.success(bukaPengaturanBluetooth())
                    }
                }
                "bukaPengaturan" -> result.success(bukaPengaturanBluetooth())
                else -> result.notImplemented()
            }
        }
        EventChannel(pesan, "dika/bluetooth/status").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val penerima = object : BroadcastReceiver() {
                    override fun onReceive(context: Context, intent: Intent) {
                        when (intent.getIntExtra(BluetoothAdapter.EXTRA_STATE, BluetoothAdapter.ERROR)) {
                            BluetoothAdapter.STATE_ON -> events.success(true)
                            BluetoothAdapter.STATE_OFF -> events.success(false)
                        }
                    }
                }
                val saring = IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    registerReceiver(penerima, saring, Context.RECEIVER_EXPORTED)
                } else {
                    registerReceiver(penerima, saring)
                }
                penerimaStatus = penerima
            }

            override fun onCancel(arguments: Any?) {
                lepasPenerima()
            }
        })
    }

    private fun lepasPenerima() {
        penerimaStatus?.let {
            try {
                unregisterReceiver(it)
            } catch (_: IllegalArgumentException) {
            }
        }
        penerimaStatus = null
    }

    override fun onDestroy() {
        lepasPenerima()
        super.onDestroy()
    }

    private fun bukaPengaturanBluetooth(): Boolean = try {
        startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    @Deprecated("Dipakai untuk ACTION_REQUEST_ENABLE")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == KODE_NYALAKAN) {
            hasilNyalakan?.success(resultCode == RESULT_OK)
            hasilNyalakan = null
        }
    }

    companion object {
        private const val KODE_NYALAKAN = 7101
    }
}
