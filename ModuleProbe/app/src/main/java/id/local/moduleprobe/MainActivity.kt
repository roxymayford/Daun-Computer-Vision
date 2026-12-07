package id.local.moduleprobe

import android.app.ActivityManager
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Looper
import android.os.StatFs
import android.util.Log
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.pm.PackageInfoCompat
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.common.api.OptionalModuleApi
import com.google.android.gms.common.moduleinstall.InstallStatusListener
import com.google.android.gms.common.moduleinstall.ModuleAvailabilityResponse.AvailabilityStatus
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallClient
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
import com.google.android.gms.common.moduleinstall.ModuleInstallStatusCodes
import com.google.android.gms.common.moduleinstall.ModuleInstallStatusUpdate
import com.google.android.gms.common.moduleinstall.ModuleInstallStatusUpdate.InstallState
import com.google.mlkit.vision.barcode.BarcodeScanner
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.codescanner.GmsBarcodeScanner
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MainActivity : ComponentActivity() {

    private val logLines = mutableStateListOf<String>()
    private var isInstalling by mutableStateOf(false)

    private var moduleInstallInitialized = false
    private val moduleInstall: ModuleInstallClient by lazy {
        moduleInstallInitialized = true
        ModuleInstall.getClient(this)
    }

    private var scannerInitialized = false
    private val scanner: BarcodeScanner by lazy {
        scannerInitialized = true
        BarcodeScanning.getClient()
    }

    private val codeScanner: GmsBarcodeScanner by lazy {
        GmsBarcodeScanning.getClient(this)
    }

    private val terminalStates = setOf(
        InstallState.STATE_CANCELED,
        InstallState.STATE_COMPLETED,
        InstallState.STATE_FAILED
    )

    private val statusListener = object : InstallStatusListener {
        override fun onInstallStatusUpdated(update: ModuleInstallStatusUpdate) {
            runOnMain {
                val p = update.progressInfo
                val prog = if (p != null && p.totalBytesToDownload > 0) {
                    " ${p.bytesDownloaded}/${p.totalBytesToDownload} B"
                } else ""
                log(
                    "status=${stateName(update.installState)} " +
                        "errorCode=${formatErrorCode(update.errorCode)}$prog"
                )
                logMemory()
                if (update.installState in terminalStates) {
                    isInstalling = false
                    runCatching { moduleInstall.unregisterListener(this) }
                }
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        logDeviceInfo()
        setContent {
            MaterialTheme {
                val listState = rememberLazyListState()
                LaunchedEffect(logLines.size) {
                    if (logLines.isNotEmpty()) {
                        listState.animateScrollToItem(logLines.lastIndex)
                    }
                }
                Surface(Modifier.fillMaxSize()) {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .statusBarsPadding()
                            .navigationBarsPadding()
                            .padding(16.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text("Module Probe", style = MaterialTheme.typography.titleLarge)
                        Button(
                            onClick = { checkStatus() },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("1. Cek status modul")
                        }
                        Button(
                            onClick = { installModules() },
                            enabled = !isInstalling,
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                if (isInstalling) {
                                    "2. Pasang modul barcode (berjalan...)"
                                } else {
                                    "2. Pasang modul barcode"
                                }
                            )
                        }
                        Button(
                            onClick = { testCodeScanner() },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("3. Tes Code Scanner Google")
                        }
                        Button(
                            onClick = { copyLog() },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("4. Salin log")
                        }
                        Spacer(Modifier.height(4.dp))
                        LazyColumn(
                            state = listState,
                            modifier = Modifier
                                .weight(1f)
                                .fillMaxWidth(),
                            verticalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            items(logLines) { line ->
                                Text(
                                    text = line,
                                    fontSize = 12.sp,
                                    lineHeight = 16.sp,
                                    fontFamily = FontFamily.Monospace
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    override fun onDestroy() {
        if (moduleInstallInitialized) {
            runCatching { moduleInstall.unregisterListener(statusListener) }
        }
        if (scannerInitialized) {
            runCatching { scanner.close() }
        }
        super.onDestroy()
    }

    private fun checkStatus() {
        log("Cek status modul...")
        checkSingleAvailability("barcode", scanner)
        checkSingleAvailability("barcode_ui", codeScanner)
        checkSingleAvailability("gabungan", scanner, codeScanner)
    }

    private fun checkSingleAvailability(label: String, vararg apis: OptionalModuleApi) {
        moduleInstall.areModulesAvailable(*apis)
            .addOnSuccessListener { r ->
                log(
                    "areModulesAvailable[$label] = ${r.areModulesAvailable()} " +
                        "(${availabilityStatusName(r.availabilityStatus)})"
                )
            }
            .addOnFailureListener { e ->
                logError("areModulesAvailable[$label] gagal", e)
            }
    }

    private fun installModules() {
        if (isInstalling) {
            log("Permintaan pemasangan masih berjalan...")
            return
        }
        isInstalling = true
        log("Minta pasang modul barcode + barcode UI...")
        logMemory()
        val request = ModuleInstallRequest.newBuilder()
            .addApi(scanner)
            .addApi(codeScanner)
            .setListener(statusListener)
            .build()
        moduleInstall.installModules(request)
            .addOnSuccessListener { r ->
                val alreadyInstalled = r.areModulesAlreadyInstalled()
                log("installModules diterima. alreadyInstalled=$alreadyInstalled, sessionId=${r.sessionId}")
                if (alreadyInstalled) {
                    isInstalling = false
                    runCatching { moduleInstall.unregisterListener(statusListener) }
                }
            }
            .addOnFailureListener { e ->
                isInstalling = false
                runCatching { moduleInstall.unregisterListener(statusListener) }
                logError("installModules gagal", e)
            }
    }

    private fun testCodeScanner() {
        log("Buka Google Code Scanner...")
        codeScanner.startScan()
            .addOnSuccessListener { b ->
                log("Scan berhasil (panjang data=${b.rawValue?.length ?: 0})")
            }
            .addOnCanceledListener { log("Scan dibatalkan") }
            .addOnFailureListener { e -> logError("Scan gagal", e) }
    }

    private fun copyLog() {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        cm.setPrimaryClip(ClipData.newPlainText("moduleprobe", logLines.joinToString("\n")))
        log("Log disalin ke clipboard")
    }

    private fun logDeviceInfo() {
        val gms = readPackageSummary("com.google.android.gms")
        val playStore = readPackageSummary("com.android.vending")
        log(
            "Perangkat: ${Build.MANUFACTURER} ${Build.MODEL} (${Build.DEVICE}), " +
                "Android ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})"
        )
        log("GMS=$gms | PlayStore=$playStore")
        logStorage()
        logMemory()
    }

    private fun readPackageSummary(pkg: String): String {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0L))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(pkg, 0)
            }
            val code = PackageInfoCompat.getLongVersionCode(info)
            "${info.versionName ?: "?"} ($code)"
        } catch (_: Exception) {
            "tidak terbaca"
        }
    }

    private fun logStorage() {
        try {
            val stat = StatFs(Environment.getDataDirectory().path)
            val availMb = stat.availableBytes / 1048576L
            val totalMb = stat.totalBytes / 1048576L
            val usedPct = if (totalMb > 0L) ((totalMb - availMb) * 100L / totalMb) else 0L
            log("Storage /data: bebas $availMb MB dari $totalMb MB (${usedPct}% terpakai)")
        } catch (e: Exception) {
            log("Storage /data: gagal baca (${e.javaClass.simpleName})")
        }
    }

    private fun logMemory() {
        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val mi = ActivityManager.MemoryInfo().also { am.getMemoryInfo(it) }
        log("RAM bebas ${mi.availMem / 1048576L} MB dari ${mi.totalMem / 1048576L} MB, lowMemory=${mi.lowMemory}")
    }

    private fun availabilityStatusName(status: Int) = when (status) {
        AvailabilityStatus.STATUS_ALREADY_AVAILABLE -> "ALREADY_AVAILABLE(0)"
        AvailabilityStatus.STATUS_READY_TO_DOWNLOAD -> "READY_TO_DOWNLOAD(1)"
        AvailabilityStatus.STATUS_UNKNOWN_MODULE -> "UNKNOWN_MODULE(2)"
        else -> "UNKNOWN($status)"
    }

    private fun stateName(s: Int) = when (s) {
        InstallState.STATE_UNKNOWN -> "UNKNOWN"
        InstallState.STATE_PENDING -> "PENDING"
        InstallState.STATE_DOWNLOADING -> "DOWNLOADING"
        InstallState.STATE_DOWNLOAD_PAUSED -> "DOWNLOAD_PAUSED"
        InstallState.STATE_INSTALLING -> "INSTALLING"
        InstallState.STATE_COMPLETED -> "COMPLETED"
        InstallState.STATE_CANCELED -> "CANCELED"
        InstallState.STATE_FAILED -> "FAILED"
        else -> "UNKNOWN($s)"
    }

    private fun formatErrorCode(code: Int): String {
        if (code == 0) return "0(SUCCESS)"
        return "$code(${ModuleInstallStatusCodes.getStatusCodeString(code)})"
    }

    private fun logError(prefix: String, e: Exception) {
        val code = (e as? ApiException)?.statusCode
        val extra = code?.let {
            " status=$it(${ModuleInstallStatusCodes.getStatusCodeString(it)})"
        } ?: ""
        log("$prefix: ${e.javaClass.simpleName} msg=${e.message}$extra")
    }

    private fun runOnMain(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            runOnUiThread(block)
        }
    }

    private fun log(msg: String) {
        val t = SimpleDateFormat("HH:mm:ss", Locale.US).format(Date())
        runOnMain {
            logLines.add("$t  $msg")
        }
        Log.d("ModuleProbe", msg)
    }
}
