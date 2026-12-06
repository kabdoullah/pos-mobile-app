package ci.pos.macaisse

import android.os.SystemClock
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // TextureView avoids BLASTBufferQueue overflow on Huawei/some Android devices
    // where SurfaceView saturates the buffer queue (max frames 4 max:2+2 error).
    override fun getRenderMode(): RenderMode = RenderMode.texture

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Horloge monotone (barème du PIN, limite de 12 h) : temps écoulé depuis
        // le démarrage du téléphone, veille comprise, insensible à l'heure réglée.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ci.pos.macaisse/monotonic")
            .setMethodCallHandler { call, result ->
                if (call.method == "elapsedMillis") {
                    result.success(SystemClock.elapsedRealtime())
                } else {
                    result.notImplemented()
                }
            }
    }
}
